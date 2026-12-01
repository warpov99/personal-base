# AGENTS.md

Если пользователю дали только ссылку на этот репозиторий — не угадывай.

## Порядок

1. Прочитай `prompts/00-start-here.txt` — это стартовый промт.
2. Спроси сценарий:
   - `01` — математика Skyeng → `prompts/work/01-math-trainer-skyeng.txt`
   - `02` — английский Skyeng → `prompts/work/02-english-trainings-skyeng.txt`
   - `03` — отчёт по ПК → `prompts/pc/03-pc-hardware-report.txt`
3. Открой выбранный файл и работай по нему.
4. Если нужен вход на сайт — см. ниже.

Если структура папок не совпадает с описанной (репозиторий мог измениться во
время сессии) — найди файлы через glob (`prompts/**`, `tools/**`) и работай по
фактическим путям, а не по устаревшему списку.

## Секреты

Пароли хранятся только в зашифрованном `secrets.enc`. Фраза — у пользователя.
Скрипт: `tools/secrets.ps1`, запускать из корня репозитория.

```powershell
# пользователь прислал фразу в чат:
'ФРАЗА' | powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\secrets.ps1 unlock -PassphraseFromStdin

# пользователь вводит сам в отдельном окне:
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 unlock

powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 list
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 get SKYENG_LOGIN
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 get SKYENG_PASSWORD
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 wipe
```

## Вход в Skyeng

Только по паролю: нажать ссылку «Войти с помощью пароля» под кнопкой
«Получить код», затем ввести логин и пароль. Кнопку «Получить код» не нажимать.

## Правила

- Не повторять фразу и пароль в ответах, не коммитить `secrets.env`.
- Капча/2FA — пользователь входит вручную.
- В конце работы — `wipe`.
- Репозиторий публичный: секреты защищены шифрованием, фраза — только у владельца.
