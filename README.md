# Personal base

Личный приватный репозиторий: промты для ИИ-агента и отчёт по ПК.

## Быстрый старт в новом чате

1. Дайте агенту ссылку на этот репозиторий и номер промта (`01` / `02` / `03`).
2. Агент клонирует репозиторий и читает нужный файл:
   `git clone https://github.com/warpov99/personal-base.git`
3. Если для задачи нужен вход на сайт, агент запускает
   `secrets.ps1 unlock` — вы вводите парольную фразу в отдельном окне.
   Пароли не попадают в чат и в git.

Стартовый промт для агента: `00_START_HERE_Agent.txt`.

## Файлы

| # | Файл | Содержимое |
|---|------|------------|
| 0 | `00_START_HERE_Agent.txt` | Стартовый промт: как агенту начать работу, как открыть секреты. |
| 1 | `01_Math_Trainer_Skyeng.txt` | Тренажёр математики Skyeng: авто-прохождение через браузер/API. Универсальный каркас, «Тест. Векторы» — пример. |
| 2 | `02_English_Trainings_Skyeng.txt` | Тренировки английского Skyeng: повторение, слова по 6, грамматика. Фонетика пропускается. |
| 3 | `03_PC_Hardware_Report_RU.txt` | Характеристики ПК: железо, температуры, стресс-тесты, SMART SSD. |
| 4 | `04_Agent_Handoff_DRAFT.txt` | История задачи и заметки по реализации. |

## Секреты

Пароли в промтах и в git не лежат. Они хранятся зашифрованными в `secrets.enc`
и открываются парольной фразой, которую вводит только человек — в отдельном
консольном окне, не в чате.

| Что | Где | В git |
|-----|-----|-------|
| `secrets.enc` | репозиторий | да, зашифровано |
| `secrets.env.example` | репозиторий | да, только имена переменных |
| `secrets.env` | `%USERPROFILE%\.secrets\` | нет |

Формат: PBKDF2-HMAC-SHA256 (200 000 итераций) + AES-256-CBC + HMAC-SHA256.
Внешние утилиты не нужны — только PowerShell.

Команды:

```powershell
powershell -ExecutionPolicy Bypass -File .\secrets.ps1 status   # что есть
powershell -ExecutionPolicy Bypass -File .\secrets.ps1 init     # создать файл секретов
powershell -ExecutionPolicy Bypass -File .\secrets.ps1 lock     # зашифровать (спросит фразу)
powershell -ExecutionPolicy Bypass -File .\secrets.ps1 unlock   # расшифровать (спросит фразу)
powershell -ExecutionPolicy Bypass -File .\secrets.ps1 list     # имена переменных
powershell -ExecutionPolicy Bypass -File .\secrets.ps1 get SKYENG_PASSWORD
powershell -ExecutionPolicy Bypass -File .\secrets.ps1 wipe     # стереть открытый файл
```

`unlock` и `lock` открывают отдельное окно PowerShell: фраза вводится там,
поэтому не попадает ни в историю команд, ни в лог агента.

## Примечания

- Файлы 1 и 3 — на русском, сверху короткий English TL;DR.
- Файл 2 — на английском.
- Пароли в файлах не хранятся: вход выполняется в браузере.
- Репозиторий приватный; не менять видимость на public.
