# Personal base

Промты, заметки и скрипты для работы с ИИ.

Репозиторий: https://github.com/warpov99/personal-base

## С чего начать

Сценарии и порядок запуска — в [prompts/00-start-here.txt](prompts/00-start-here.txt).
Агент показывает меню и ждёт номер сценария.

## Каталог

### Промты

| Файл | Для чего |
|------|----------|
| [00 — как начать](prompts/00-start-here.txt) | протокол запуска для ИИ-агента |
| [01 — математика](prompts/work/01-math-trainer-skyeng.txt) | тренажёр математики Skyeng |
| [02 — английский](prompts/work/02-english-trainings-skyeng.txt) | тренировки английского Skyeng |
| [03 — расписание](prompts/work/03-schedule-skyeng.txt) | неделя в Google Таблице из расписания Skyeng |
| [04 — домашки](prompts/work/04-homework-universal.txt) | универсальный промт под домашки по любым темам |

### Заметки и справки

| Файл | О чём |
|-------|-------|
| [docs/pc-hardware.md](docs/pc-hardware.md) | характеристики ПК, температуры, апгрейд |
| [docs/case-dashboard-gs.md](docs/case-dashboard-gs.md) | разобранный кейс: дашборд в Google Sheets |
| [docs/secrets.md](docs/secrets.md) | хранилище паролей |

### Скрипты

| Файл | Что делает |
|------|------------|
| [tools/secrets.ps1](tools/secrets.ps1) | шифрование и расшифровка паролей |
| [tools/secrets.env.example](tools/secrets.env.example) | шаблон имён переменных |

## Добавить новое

- Проект → `projects/<project-name>/` (собственные README, инструкции, STATE/PLAN и HANDOFF при необходимости).
- Промт → `prompts/<тема>/`
- Заметка → `docs/`
- Скрипт → `tools/`
- Добавь строку в каталог выше.

## Секреты

| Что | Где | В git |
|-----|-----|-------|
| `secrets.enc` | корень репозитория | да, зашифровано |
| `tools/secrets.env.example` | репозиторий | да, только имена переменных |
| `secrets.env` | `%USERPROFILE%\.secrets\` | нет |

PBKDF2-HMAC-SHA256 (600 000 итераций) + AES-256-CBC + HMAC-SHA256.
`tools/secrets.ps1` работает только в Windows PowerShell 5.1 или PowerShell 7 на Windows.

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 status
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 unlock
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 get SKYENG_PASSWORD
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 wipe
```

Агент открывает хранилище и вводит пароль сам; файл `secrets.env` руками не правится.
Подробно: [docs/secrets.md](docs/secrets.md).

## Структура

```
personal-base/
├─ README.md
├─ AGENTS.md
├─ CONTRIBUTORS.md
├─ secrets.enc
├─ projects/          (отдельные проекты, если появятся)
├─ prompts/
│  ├─ 00-start-here.txt
│  └─ work/
│     ├─ 01-math-trainer-skyeng.txt
│     ├─ 02-english-trainings-skyeng.txt
│     ├─ 03-schedule-skyeng.txt
│     └─ 04-homework-universal.txt
├─ docs/
│  ├─ secrets.md
│  ├─ pc-hardware.md
│  └─ case-dashboard-gs.md
└─ tools/
   ├─ secrets.ps1
   └─ secrets.env.example
```
