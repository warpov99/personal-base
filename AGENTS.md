# AGENTS.md

Точка входа для ИИ-агента. Если пользователь дал только ссылку на репозиторий —
не угадывай, работай по этому файлу.

## 1. Порядок

1. Прочитай [`prompts/00-start-here.txt`](prompts/00-start-here.txt) — стартовый протокол.
2. Спроси сценарий:

   | № | Сценарий | Файл |
   |---|----------|------|
   | `01` | математика Skyeng | `prompts/work/01-math-trainer-skyeng.txt` |
   | `02` | английский Skyeng | `prompts/work/02-english-trainings-skyeng.txt` |

3. Открой выбранный файл и работай по нему.
4. Для `01`/`02` нужен вход в Skyeng — см. ниже.

> Компьютер и апгрейд — **не сценарий**. Это справка
> [`docs/pc-hardware.md`](docs/pc-hardware.md): просто прочитай её и ответь,
> когда пользователь спрашивает про железо, температуры или замену деталей.

Если структура папок не совпадает с описанной (репозиторий мог измениться во
время сессии) — найди файлы через glob (`prompts/**`, `docs/**`, `tools/**`) и
работай по фактическим путям, а не по устаревшему списку.

## 2. Секреты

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

## 3. Вход в Skyeng

Только по паролю: нажать ссылку «Войти с помощью пароля» под кнопкой
«Получить код», затем ввести логин и пароль. Кнопку «Получить код» не нажимать.

## 4. Правила

- Не повторять фразу и пароль в ответах, не коммитить `secrets.env`.
- Капча/2FA — пользователь входит вручную.
- В конце работы — `wipe`.
- Итог давать по шаблону из `prompts/00-start-here.txt` (раздел «Итоговый отчёт»).
- Репозиторий публичный: секреты защищены шифрованием, фраза — только у владельца.
