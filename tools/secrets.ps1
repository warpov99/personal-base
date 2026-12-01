# secrets.ps1 — хранилище паролей под парольной фразой. Без внешних утилит.
#
# Что лежит в репозитории (коммитить можно):
#   secrets.enc          зашифрованный контейнер (PBKDF2-HMAC-SHA256 + AES-256-CBC + HMAC-SHA256)
#   secrets.env.example  шаблон: список имён переменных, без значений
#
# Что лежит вне репозитория (коммитить НЕЛЬЗЯ):
#   %USERPROFILE%\.secrets\secrets.env   расшифрованный файл, существует только пока открыт
#
# Команды (запускать из корня репозитория):
#   .\tools\secrets.ps1 status            что есть/чего нет (секреты не печатает)
#   .\tools\secrets.ps1 init              создать ~\.secrets\secrets.env из шаблона
#   .\tools\secrets.ps1 lock              спросить фразу в окне, зашифровать, стереть открытый файл
#   .\tools\secrets.ps1 unlock            спросить фразу в окне, расшифровать
#   .\tools\secrets.ps1 unlock -PassphraseFromStdin   взять фразу из stdin (для агента в чате)
#   .\tools\secrets.ps1 list              напечатать только ИМЕНА переменных
#   .\tools\secrets.ps1 get NAME          напечатать одно значение (при необходимости сам вызывает unlock)
#   .\tools\secrets.ps1 wipe              удалить расшифрованный файл (с затиранием)
#
# Парольная фраза вводится человеком в отдельном консольном окне. Она не передаётся
# аргументом, не пишется на диск и не попадает в чат/логи агента.
#
# Переменные окружения PB_SECRETS_DIR / PB_ENC_FILE — только для автотестов.

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('status', 'init', 'lock', 'unlock', 'list', 'get', 'wipe', 'worker')]
    [string]$Action = 'status',

    [Parameter(Position = 1)]
    [string]$Name,

    # Фразу можно передать через stdin вместо отдельного окна:
    #   "фраза" | powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 unlock -PassphraseFromStdin
    # Внимание: в этом случае фраза остаётся в истории команд/логе чата.
    [switch]$PassphraseFromStdin
)

$ErrorActionPreference = 'Stop'

$ScriptDir = $PSScriptRoot
if (-not $ScriptDir) { $ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path }
if (-not $ScriptDir) { $ScriptDir = (Get-Location).Path }

# Скрипт лежит в tools\, контейнер secrets.enc — в корне репозитория.
$RepoRoot = Split-Path -Parent $ScriptDir
if (-not (Test-Path (Join-Path $RepoRoot '.git'))) { $RepoRoot = $ScriptDir }

$SecretDir    = if ($env:PB_SECRETS_DIR) { $env:PB_SECRETS_DIR } else { Join-Path $HOME '.secrets' }
$PlainFile    = Join-Path $SecretDir 'secrets.env'
$EncFile      = if ($env:PB_ENC_FILE) { $env:PB_ENC_FILE } else { Join-Path $RepoRoot 'secrets.enc' }
$TemplateFile = Join-Path $ScriptDir 'secrets.env.example'

$Magic      = 'PBSE1'    # 5 байт, версия формата контейнера
$Iterations = 600000     # PBKDF2-SHA256 (уже созданные файлы несут своё значение в заголовке)
$KeyBytes   = 64         # 32 байта AES + 32 байта HMAC

# ---------------------------------------------------------------- утилиты

function ConvertTo-PlainText {
    param([Security.SecureString]$Secure)
    if (-not $Secure) { return '' }
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($Secure)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}

function Get-DerivedKeys {
    param([string]$Passphrase, [byte[]]$Salt, [int]$Iter)
    try {
        $kdf = New-Object System.Security.Cryptography.Rfc2898DeriveBytes(
            $Passphrase, $Salt, $Iter, [System.Security.Cryptography.HashAlgorithmName]::SHA256)
    }
    catch {
        throw 'PBKDF2-HMAC-SHA256 недоступен. Требуется .NET Framework 4.7.2+ или PowerShell 7.'
    }
    try { return $kdf.GetBytes($KeyBytes) } finally { $kdf.Dispose() }
}

function Protect-SecretBytes {
    param([byte[]]$Plain, [string]$Passphrase)

    $salt = New-Object byte[] 16
    $iv   = New-Object byte[] 16
    $rng  = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($salt); $rng.GetBytes($iv) } finally { $rng.Dispose() }

    $keys = Get-DerivedKeys $Passphrase $salt $Iterations
    [byte[]]$encKey = $keys[0..31]
    [byte[]]$macKey = $keys[32..63]

    $aes = [System.Security.Cryptography.Aes]::Create()
    try {
        $aes.Mode    = 'CBC'
        $aes.Padding = 'PKCS7'
        $aes.Key     = $encKey
        $aes.IV      = $iv
        $enc = $aes.CreateEncryptor()
        try { $ct = $enc.TransformFinalBlock($Plain, 0, $Plain.Length) }
        finally { $enc.Dispose() }
    }
    finally { $aes.Dispose() }

    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    try {
        $bw.Write([Text.Encoding]::ASCII.GetBytes($Magic))
        $bw.Write($salt)
        $bw.Write($iv)
        $bw.Write([int]$Iterations)
        $bw.Write($ct)
        $bw.Flush()
        [byte[]]$body = $ms.ToArray()
    }
    finally { $bw.Dispose(); $ms.Dispose() }

    $hmac = New-Object System.Security.Cryptography.HMACSHA256 -ArgumentList (,$macKey)
    try { [byte[]]$mac = $hmac.ComputeHash($body) } finally { $hmac.Dispose() }

    [byte[]]$result = $body + $mac
    return $result
}

function Unprotect-SecretBytes {
    param([byte[]]$Data, [string]$Passphrase)

    $headerLen = $Magic.Length + 16 + 16 + 4
    if ($Data.Length -lt $headerLen + 32) { throw 'Файл повреждён: слишком короткий.' }

    $br = New-Object System.IO.BinaryReader((New-Object System.IO.MemoryStream(, $Data)))
    try {
        $magic = [Text.Encoding]::ASCII.GetString($br.ReadBytes($Magic.Length))
        if ($magic -ne $Magic) { throw 'Неизвестный формат файла (ожидался PBSE1).' }
        [byte[]]$salt = $br.ReadBytes(16)
        [byte[]]$iv   = $br.ReadBytes(16)
        $iter         = $br.ReadInt32()
        if ($iter -lt 10000 -or $iter -gt 5000000) { throw 'Некорректный параметр KDF.' }
        [byte[]]$ct   = $br.ReadBytes($Data.Length - $headerLen - 32)
        [byte[]]$mac  = $br.ReadBytes(32)
    }
    finally { $br.Dispose() }

    [byte[]]$body = $Data[0..($Data.Length - 33)]

    $keys = Get-DerivedKeys $Passphrase $salt $iter
    [byte[]]$encKey = $keys[0..31]
    [byte[]]$macKey = $keys[32..63]

    $hmac = New-Object System.Security.Cryptography.HMACSHA256 -ArgumentList (,$macKey)
    try { [byte[]]$calc = $hmac.ComputeHash($body) } finally { $hmac.Dispose() }

    $diff = 0
    for ($i = 0; $i -lt 32; $i++) { $diff = $diff -bor ($mac[$i] -bxor $calc[$i]) }
    if ($diff -ne 0) { throw 'Неверная парольная фраза или файл повреждён.' }

    $aes = [System.Security.Cryptography.Aes]::Create()
    try {
        $aes.Mode    = 'CBC'
        $aes.Padding = 'PKCS7'
        $aes.Key     = $encKey
        $aes.IV      = $iv
        $dec = $aes.CreateDecryptor()
        try { return $dec.TransformFinalBlock($ct, 0, $ct.Length) }
        finally { $dec.Dispose() }
    }
    finally { $aes.Dispose() }
}

function Remove-PlaintextFile {
    if (-not (Test-Path $PlainFile)) { return $false }
    $len = (Get-Item $PlainFile).Length
    try {
        if ($len -gt 0) {
            $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
            $buf = New-Object byte[] $len
            $rng.GetBytes($buf)
            $rng.Dispose()
            [IO.File]::WriteAllBytes($PlainFile, $buf)
        }
    }
    catch { }
    Remove-Item $PlainFile -Force
    return $true
}

function Write-Utf8NoBom {
    param([string]$Path, [string]$Text)
    [IO.File]::WriteAllText($Path, $Text, (New-Object System.Text.UTF8Encoding($false)))
}

function Read-VarValue {
    param([string]$VarName)
    if ($VarName -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') { throw "Недопустимое имя переменной: $VarName" }
    $line = Get-Content -LiteralPath $PlainFile -Encoding UTF8 |
        Where-Object { $_ -match "^\s*$([regex]::Escape($VarName))\s*=" } |
        Select-Object -First 1
    if (-not $line) { throw "Переменная не найдена: $VarName" }
    return (($line -split '=', 2)[1]).Trim()
}

# ---------------------------------------------------------------- worker:
# Запускается в отдельном окне, чтобы человек сам ввёл фразу.

function Read-NewPassphrase {
    while ($true) {
        $p1 = Read-Host -AsSecureString 'Парольная фраза'
        $p2 = Read-Host -AsSecureString 'Повторите фразу'
        if ((ConvertTo-PlainText $p1) -cne (ConvertTo-PlainText $p2)) {
            Write-Host 'Фразы не совпали, попробуйте снова.' -ForegroundColor Yellow
            continue
        }
        if ((ConvertTo-PlainText $p1).Length -lt 8) {
            Write-Host 'Минимум 8 символов.' -ForegroundColor Yellow
            continue
        }
        return $p1
    }
}

function Invoke-Crypto {
    param([string]$Mode, [string]$Passphrase)

    switch ($Mode) {
        'lock' {
            if (-not (Test-Path $PlainFile)) { throw "Нет открытого файла: $PlainFile" }
            if ($Passphrase.Length -lt 8) { throw 'Минимальная длина парольной фразы — 8 символов.' }
            $plainText = [IO.File]::ReadAllText($PlainFile, [Text.Encoding]::UTF8)
            if (-not $plainText.Trim()) { throw 'Файл секретов пуст.' }
            [byte[]]$blob = Protect-SecretBytes ([Text.Encoding]::UTF8.GetBytes($plainText)) $Passphrase
            $tmp = "$EncFile.tmp"
            [IO.File]::WriteAllBytes($tmp, $blob)
            Move-Item -LiteralPath $tmp -Destination $EncFile -Force
            Remove-PlaintextFile | Out-Null
        }
        'unlock' {
            if (-not (Test-Path $EncFile)) { throw "Нет зашифрованного файла: $EncFile" }
            [byte[]]$data  = [IO.File]::ReadAllBytes($EncFile)
            [byte[]]$plain = Unprotect-SecretBytes $data $Passphrase
            New-Item -ItemType Directory -Force -Path $SecretDir | Out-Null
            Write-Utf8NoBom $PlainFile ([Text.Encoding]::UTF8.GetString($plain))
        }
        default { throw "Неизвестный режим: $Mode" }
    }
}

function Read-StdinPassphrase {
    if (-not [Console]::IsInputRedirected) {
        throw 'Фраза не передана. Либо запустите без -PassphraseFromStdin (откроется окно), либо передайте фразу через stdin.'
    }
    $line = [Console]::In.ReadLine()
    if (-not $line) { throw 'Пустая парольная фраза.' }
    return $line
}

function Assert-MinimumPassphraseLength {
    param([string]$Passphrase)
    if ($Passphrase.Length -lt 8) { throw 'Минимальная длина парольной фразы — 8 символов.' }
}

if ($Action -eq 'worker') {
    try {
        $pass = if ($Name -eq 'lock') { Read-NewPassphrase } else { Read-Host -AsSecureString 'Парольная фраза' }
        Invoke-Crypto $Name (ConvertTo-PlainText $pass)
        Write-Host ''
        if ($Name -eq 'lock') {
            Write-Host "Готово: $EncFile" -ForegroundColor Green
            Write-Host 'Открытый файл стёрт.' -ForegroundColor Green
        }
        else {
            Write-Host "Расшифровано: $PlainFile" -ForegroundColor Green
            Write-Host 'После работы выполните: .\tools\secrets.ps1 wipe' -ForegroundColor Yellow
        }
        Start-Sleep -Milliseconds 1200
        exit 0
    }
    catch {
        Write-Host ''
        Write-Host "ОШИБКА: $($_.Exception.Message)" -ForegroundColor Red
        Read-Host 'Enter — закрыть окно' | Out-Null
        exit 1
    }
}

# ---------------------------------------------------------------- CLI

function Invoke-Worker {
    param([string]$Mode)
    $exe = Join-Path $PSHOME 'powershell.exe'
    if (-not (Test-Path $exe)) { $exe = 'powershell.exe' }
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $PSCommandPath + '"'), 'worker', $Mode)
    $p = Start-Process -FilePath $exe -ArgumentList $argList -Wait -PassThru
    if ($p.ExitCode -ne 0) { throw "Окно с парольной фразой завершилось с ошибкой (код $($p.ExitCode))." }
}

switch ($Action) {

    'status' {
        "репозиторий : $RepoRoot"
        "открытый    : " + $(if (Test-Path $PlainFile) { "ЕСТЬ (сотрите: .\tools\secrets.ps1 wipe)  $PlainFile" } else { "нет  $PlainFile" })
        "зашифровано : " + $(if (Test-Path $EncFile) { "есть  ($((Get-Item $EncFile).Length) байт)" } else { 'НЕТ' }) + "  $EncFile"
        "шаблон      : " + $(if (Test-Path $TemplateFile) { 'есть' } else { 'НЕТ' }) + "  $TemplateFile"
    }

    'init' {
        if (Test-Path $PlainFile) {
            "Открытый файл уже существует: $PlainFile"
            "Откройте и отредактируйте его, затем выполните: .\tools\secrets.ps1 lock"
            break
        }
        New-Item -ItemType Directory -Force -Path $SecretDir | Out-Null
        if (Test-Path $TemplateFile) {
            Copy-Item -LiteralPath $TemplateFile -Destination $PlainFile -Force
        }
        else {
            Write-Utf8NoBom $PlainFile "# login/password pairs`nSKYENG_LOGIN=`nSKYENG_PASSWORD=`n"
        }
        "Создан: $PlainFile"
        'Заполните значения, сохраните, затем выполните: .\tools\secrets.ps1 lock'
        "Открыть: notepad `"$PlainFile`""
    }

    'lock' {
        if (-not (Test-Path $PlainFile)) {
            throw "Нет открытого файла: $PlainFile. Сначала .\tools\secrets.ps1 init"
        }
        if ($PassphraseFromStdin) {
            $pass = Read-StdinPassphrase
            Assert-MinimumPassphraseLength $pass
            Invoke-Crypto 'lock' $pass
        }
        else { Invoke-Worker 'lock' }
        "Зашифровано: $EncFile"
    }

    'unlock' {
        if (-not (Test-Path $EncFile)) {
            throw "Нет зашифрованного файла: $EncFile. Сначала .\tools\secrets.ps1 lock"
        }
        if ($PassphraseFromStdin) { Invoke-Crypto 'unlock' (Read-StdinPassphrase) }
        else { Invoke-Worker 'unlock' }
        "Открыто: $PlainFile"
    }

    'list' {
        if (-not (Test-Path $PlainFile)) {
            if ($PassphraseFromStdin) { Invoke-Crypto 'unlock' (Read-StdinPassphrase) }
            else { Invoke-Worker 'unlock' }
        }
        if (-not (Test-Path $PlainFile)) { throw "Не удалось открыть $PlainFile" }
        Get-Content -LiteralPath $PlainFile -Encoding UTF8 |
            Where-Object { $_ -match '^\s*[A-Za-z_][A-Za-z0-9_]*\s*=' } |
            ForEach-Object { ($_ -split '=', 2)[0].Trim() }
    }

    'get' {
        if (-not $Name) { throw 'Использование: .\tools\secrets.ps1 get NAME' }
        if (-not (Test-Path $PlainFile)) {
            if ($PassphraseFromStdin) { Invoke-Crypto 'unlock' (Read-StdinPassphrase) }
            else { Invoke-Worker 'unlock' }
        }
        if (-not (Test-Path $PlainFile)) { throw "Не удалось открыть $PlainFile" }
        Read-VarValue $Name
    }

    'wipe' {
        if (Remove-PlaintextFile) { "Стёрт: $PlainFile" }
        else { "Нечего стирать: $PlainFile" }
    }
}
