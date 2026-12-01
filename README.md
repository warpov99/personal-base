# Personal base

![status](https://img.shields.io/badge/status-live-brightgreen)
![kind](https://img.shields.io/badge/kind-personal%20stash-blueviolet)
![secrets](https://img.shields.io/badge/secrets-encrypted-blue)
![platform](https://img.shields.io/badge/platform-Windows%20%7C%20PowerShell-lightgrey)

Личное хранилище полезного: промты, заметки, скрипты и всё, что я делаю с ИИ.
Не про одну тему — пополняется по мере надобности.

Достаточно дать ИИ ссылку:

```
https://github.com/warpov99/personal-base
```

Он прочитает `README.md` и `AGENTS.md`, найдёт нужное по каталогу, а если
понадобится вход — откроет зашифрованное хранилище.

---

## Каталог

### Промты

| Файл | Для чего |
|------|----------|
| [00 — как начать](prompts/00-start-here.txt) | протокол запуска для ИИ-агента |
| [01 — математика](prompts/work/01-math-trainer-skyeng.txt) | тренажёр математики Skyeng |
| [02 — английский](prompts/work/02-english-trainings-skyeng.txt) | тренировки английского Skyeng |

### Заметки и справки

| Файл | О чём |
|------|-------|
| [docs/pc-hardware.md](docs/pc-hardware.md) | характеристики ПК, температуры, апгрейд |
| [docs/secrets.md](docs/secrets.md) | как устроено хранилище паролей |

### Скрипты

| Файл | Что делает |
|------|------------|
| [tools/secrets.ps1](tools/secrets.ps1) | шифрование и расшифровка паролей |
| [tools/secrets.env.example](tools/secrets.env.example) | шаблон имён переменных |

## Как пользоваться

1. Дать ИИ ссылку на репозиторий — или открыть нужный файл самому.
2. Агент читает `README.md` и `AGENTS.md`, берёт подходящий файл из каталога.
3. Если задача требует входа на сайт — агент открывает `secrets.enc`
   по вашей парольной фразе, берёт логин и пароль, а в конце стирает
   расшифрованный файл.

## Как добавить новое

- **Промт** → `prompts/<тема>/`
- **Заметку или справку** → `docs/`
- **Скрипт** → `tools/`
- Добавить строку в «Каталог» выше, чтобы ИИ сразу видел, что где лежит.

## Секреты

Пароли в файлах и в git в открытом виде не лежат.

| Что | Где | В git |
|-----|-----|-------|
| `secrets.enc` | корень репозитория | да, зашифровано |
| `tools/secrets.env.example` | репозиторий | да, только имена переменных |
| `secrets.env` | `%USERPROFILE%\.secrets\` | нет |

Шифрование: **PBKDF2-HMAC-SHA256** (600 000 итераций) + **AES-256-CBC** +
**HMAC-SHA256**. Внешние утилиты не нужны — только PowerShell.

> ⚠️ Репозиторий публичный, поэтому `secrets.enc` может скачать кто угодно и
> подбирать фразу офлайн. Фраза должна быть длинной: лучше 4+ случайных слова.

Основные команды (из корня репозитория):

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 status
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 unlock
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 get SKYENG_PASSWORD
powershell -ExecutionPolicy Bypass -File .\tools\secrets.ps1 wipe
```

Подробно: [docs/secrets.md](docs/secrets.md).

## Требования

- Windows и PowerShell 5.1 или новее.
- Git (в Windows-сборке уже есть Git Credential Manager).
- Ничего больше: ни ключей, ни age/gpg. На новом компьютере достаточно
  склонировать репозиторий и знать парольную фразу.

## Структура

```
personal-base/
├─ README.md              каталог всего
├─ AGENTS.md              как ИИ этим пользоваться
├─ CONTRIBUTORS.md
├─ secrets.enc            зашифрованные пароли
├─ prompts/               промты под задачи
│  ├─ 00-start-here.txt   протокол запуска
│  └─ work/
│     ├─ 01-math-trainer-skyeng.txt
│     └─ 02-english-trainings-skyeng.txt
├─ docs/                  заметки и справки
│  ├─ secrets.md
│  └─ pc-hardware.md
└─ tools/                 скрипты
   ├─ secrets.ps1
   └─ secrets.env.example
```
