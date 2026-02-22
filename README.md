# Quiz constructor for Windows 7 (PowerShell + WinForms)

## Как скачать и запустить

### Вариант 1 (проще всего): скачать ZIP
1. Открой страницу репозитория в браузере.
2. Нажми **Code → Download ZIP**.
3. Распакуй архив, например в `C:\QuizApp`.
4. Убедись, что в папке есть файл `quiz_w7.ps1`.
5. Запусти через PowerShell:

```powershell
cd C:\QuizApp
powershell -ExecutionPolicy Bypass -File .\quiz_w7.ps1
```

### Вариант 2: через git (если git уже установлен)

```powershell
git clone <URL_репозитория> C:\QuizApp
cd C:\QuizApp
powershell -ExecutionPolicy Bypass -File .\quiz_w7.ps1
```

### Если Windows блокирует запуск `.ps1`

Запусти PowerShell **от имени администратора** и выполни:

```powershell
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
```

Потом снова:

```powershell
cd C:\QuizApp
.\quiz_w7.ps1
```

## Что это

Скрипт без компиляции, только на встроенных средствах Windows:
- PowerShell
- .NET Framework / WinForms

## Ассеты (в той же папке)

Для каждого этапа можно положить отдельные файлы:

- `bg_editor.jpg`, `bg_start.jpg`, `bg_quiz.jpg`, `bg_end.jpg`
- `music_editor.wav`, `music_start.wav`, `music_quiz.wav`, `music_end.wav`
- `float1_editor.gif`, `float2_editor.gif`
- `float1_start.gif`, `float2_start.gif`
- `float1_quiz.gif`, `float2_quiz.gif`
- `float1_end.gif`, `float2_end.gif`

Если какого-то файла нет, этап просто работает без него.

> Важно: музыка через `System.Media.SoundPlayer`, поэтому используй `.wav`.
