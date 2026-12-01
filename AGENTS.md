# AGENTS.md

Если пользователю дали только ссылку на этот репозиторий — не угадывай.

## Порядок

1. Прочитай `00_START_HERE_Agent.txt` — это стартовый промт.
2. Спроси сценарий:
   `01` — математика Skyeng, `02` — английский Skyeng, `03` — отчёт по ПК.
3. Открой выбранный файл и работай по нему.
4. Если нужен вход на сайт — см. ниже.

## Секреты

Пароли хранятся только в зашифрованном `secrets.enc`. Фраза — у пользователя.

```powershell
# пользователь прислал фразу в чат:
'ФРАЗА' | powershell -NoProfile -ExecutionPolicy Bypass -File .\secrets.ps1 unlock -PassphraseFromStdin

# пользователь вводит сам в отдельном окне:
powershell -ExecutionPolicy Bypass -File .\secrets.ps1 unlock

powershell -ExecutionPolicy Bypass -File .\secrets.ps1 list
powershell -ExecutionPolicy Bypass -File .\secrets.ps1 get SKYENG_LOGIN
powershell -ExecutionPolicy Bypass -File .\secrets.ps1 wipe
```

## Правила

- Не повторять фразу и пароль в ответах, не коммитить `secrets.env`.
- Капча/2FA — пользователь входит вручную.
- В конце работы — `wipe`.
- Репозиторий публичный: секреты защищены шифрованием, фраза — только у владельца.
