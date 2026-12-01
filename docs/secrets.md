# Секреты

Пароли Skyeng хранятся в зашифрованном виде. Открыть их можно только парольной
фразой, которую знает владелец репозитория.

## Файлы

| Файл | Что это | В git |
|------|---------|-------|
| `secrets.enc` | контейнер с шифротекстом | да |
| `tools/secrets.env.example` | шаблон: только имена переменных | да |
| `tools/secrets.ps1` | скрипт шифрования/расшифровки | да |
| `%USERPROFILE%\.secrets\secrets.env` | расшифрованные пароли | **нет** |

`secrets.env` создаётся только на время работы и стирается командой `wipe`.
Затирание перед удалением не гарантирует стирание данных на SSD, поэтому держите `secrets.env` только пока он нужен.

## Модель угроз

Репозиторий публичный: `secrets.enc` может скачать любой и пытаться подобрать
фразу офлайн, без ограничения попыток. Поэтому:

- фраза должна быть длинной (4+ случайных слова, а не «skyeng2026»);
- файл нельзя «потерять» — при утере фразы данные не восстановить.

Шифрование: PBKDF2-HMAC-SHA256 (600 000 итераций) → AES-256-CBC + HMAC-SHA256.
HMAC защищает от подмены и порчи файла.

## Команды

Запускать из корня репозитория, всегда через `-ExecutionPolicy Bypass`
(на некоторых машинах скрипты заблокированы политикой):

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 status
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 init
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 lock
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 unlock
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 list
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 get SKYENG_LOGIN
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 get SKYENG_PASSWORD
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 wipe
```

| Команда | Что делает |
|---------|------------|
| `status` | показывает, что есть, а чего нет; секреты не печатает |
| `init` | создаёт `~\.secrets\secrets.env` из шаблона |
| `lock` | шифрует файл в `secrets.enc` и стирает открытый |
| `unlock` | расшифровывает `secrets.enc` |
| `list` | печатает только имена переменных |
| `get NAME` | печатает одно значение (при необходимости сам открывает хранилище) |
| `wipe` | затирает и удаляет открытый файл |

## Первичная настройка

1. Создать файл и заполнить его:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 init
   notepad "$env:USERPROFILE\.secrets\secrets.env"
   ```

   Формат: `ИМЯ=значение`, по одной паре на строку. Пробелы в пароле допустимы.

2. Зашифровать (фраза вводится в отдельном окне, дважды):

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 lock
   ```

3. Закоммитить `secrets.enc`:

   ```powershell
   git add secrets.enc
   git commit -m "Update encrypted secrets"
   git push
   ```

## Работа в новом чате

Агент делает это сам, но вот что происходит под капотом.

Вариант A — фраза приходит в чат:

```powershell
'ФРАЗА' | powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\secrets.ps1 unlock -PassphraseFromStdin
```

Фраза остаётся в истории чата и в логе инструмента.

Вариант B — фраза вводится в отдельном окне:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 unlock
```

Появляется окно `Парольная фраза` / `Повторите фразу`. В чат фраза не попадает.

После работы:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 wipe
```

## Сменить парольную фразу

```powershell
# 1. открыть текущей фразой
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 unlock

# 2. зашифровать новой фразой (спросит дважды), открытый файл будет стёрт
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 lock

# 3. закоммитить новый контейнер
git add secrets.enc
git commit -m "Re-encrypt secrets with a new passphrase"
git push
```

Это же действие обновляет контейнер до 600 000 итераций, если он был создан
старой версией скрипта.

## Забыли фразу

Восстановить нельзя — шифрование без бэкдора. Порядок:

1. `init` → заполнить `%USERPROFILE%\.secrets\secrets.env` заново;
2. `lock` → новая фраза;
3. закоммитить `secrets.enc`.

## Частые проблемы

| Симптом | Причина и решение |
|---------|-------------------|
| `выполнение сценариев отключено` | запускать через `-ExecutionPolicy Bypass` |
| окно с фразой не появилось | использовать вариант A (фраза через stdin) |
| `Неверная парольная фраза` | фраза не та; уточнить у владельца |
| `Файл повреждён` | `secrets.enc` изменён вручную или испорчен при копировании |
| агент не видит `secrets.enc` | запускать из корня клона, путь определяется от `tools\secrets.ps1` |

Технические детали, если понадобится разбираться: скрипты с кириллицей должны
быть в UTF-8 с BOM (иначе Windows PowerShell 5.1 читает их как ANSI),
а `secrets.env` пишется в UTF-8 без BOM.
