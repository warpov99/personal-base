# secrets.ps1 — encrypt / decrypt the personal secrets file with age.
#
# Layout:
#   repo\secrets.age          encrypted file (safe to commit)
#   repo\age-recipient.txt    public key (safe to commit)
#   %USERPROFILE%\.secrets\age-key.txt   private key (NEVER commit)
#   %USERPROFILE%\.secrets\secrets.env   plaintext (NEVER commit)
#
# Usage:
#   .\secrets.ps1 status      show what exists (no secrets printed)
#   .\secrets.ps1 lock        encrypt secrets.env -> secrets.age
#   .\secrets.ps1 unlock      decrypt secrets.age -> secrets.env
#   .\secrets.ps1 get NAME    print one variable value (e.g. SKYENG_PASSWORD)

param(
    [Parameter(Position = 0)]
    [ValidateSet('status', 'lock', 'unlock', 'get')]
    [string]$Action = 'status',

    [Parameter(Position = 1)]
    [string]$Name
)

$ErrorActionPreference = 'Stop'

$RepoRoot      = $PSScriptRoot
$PlainFile     = Join-Path $HOME '.secrets\secrets.env'
$KeyFile       = Join-Path $HOME '.secrets\age-key.txt'
$EncFile       = Join-Path $RepoRoot 'secrets.age'
$RecipientFile = Join-Path $RepoRoot 'age-recipient.txt'

function Get-AgeExe {
    $cmd = Get-Command age -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $fallback = Join-Path $env:LOCALAPPDATA 'age\age\age.exe'
    if (Test-Path $fallback) { return $fallback }
    throw 'age.exe not found. Install age or add it to PATH.'
}

switch ($Action) {

    'status' {
        "private key : " + $(if (Test-Path $KeyFile)   { 'present' } else { 'MISSING' }) + "  ($KeyFile)"
        "plaintext   : " + $(if (Test-Path $PlainFile) { 'present' } else { 'absent'  }) + "  ($PlainFile)"
        "encrypted   : " + $(if (Test-Path $EncFile)   { 'present' } else { 'absent'  }) + "  ($EncFile)"
        "recipient   : " + $(if (Test-Path $RecipientFile) { (Get-Content $RecipientFile -Raw).Trim() } else { 'MISSING' })
    }

    'lock' {
        if (-not (Test-Path $PlainFile)) { throw "Plaintext not found: $PlainFile" }
        if (-not (Test-Path $RecipientFile)) { throw "Recipient not found: $RecipientFile" }
        $recipient = (Get-Content $RecipientFile -Raw).Trim()
        $age = Get-AgeExe
        if (Test-Path $EncFile) { Remove-Item $EncFile -Force }
        & $age -r $recipient -o $EncFile $PlainFile
        if ($LASTEXITCODE -ne 0) { throw "age failed with exit code $LASTEXITCODE" }
        "encrypted -> $EncFile ({0} bytes)" -f (Get-Item $EncFile).Length
    }

    'unlock' {
        if (-not (Test-Path $EncFile)) { throw "Encrypted file not found: $EncFile" }
        if (-not (Test-Path $KeyFile)) { throw "Private key not found: $KeyFile" }
        $age = Get-AgeExe
        $plain = & $age -d -i $KeyFile $EncFile
        if ($LASTEXITCODE -ne 0) { throw "age failed with exit code $LASTEXITCODE" }
        New-Item -ItemType Directory -Force -Path (Split-Path $PlainFile) | Out-Null
        [IO.File]::WriteAllText($PlainFile, (($plain -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding($false)))
        "decrypted -> $PlainFile"
    }

    'get' {
        if (-not $Name) { throw 'Usage: .\secrets.ps1 get NAME' }
        if (-not (Test-Path $PlainFile)) {
            & $PSCommandPath unlock | Out-Null
        }
        $line = Get-Content $PlainFile | Where-Object { $_ -match "^\s*$([regex]::Escape($Name))\s*=" } | Select-Object -First 1
        if (-not $line) { throw "Variable not found: $Name" }
        ($line -split '=', 2)[1].Trim()
    }
}
