@echo off
setlocal enabledelayedexpansion
cd /d "%~dp0"

echo ============================================
echo  ФИКС: убираем вложенный репозиторий из Build
echo  Файлы игры не удаляются - только служебный .git
echo ============================================
echo.

echo [1/6] Убираю ссылки на субмодуль из индекса...
git rm --cached --ignore-unmatch "Rival Knight Might and Shield/Build" "Rival Knight Might and Shield/1"
echo.

echo [2/6] Удаляю внутренний .git из папок (файлы остаются на месте)...
if exist "Rival Knight Might and Shield\Build\.git" (
    rmdir /s /q "Rival Knight Might and Shield\Build\.git"
    echo   Внутренний .git в Build удалён.
) else (
    echo   Внутреннего .git в Build нет - возможно, уже удалён.
)
if exist "Rival Knight Might and Shield\1\.git" (
    rmdir /s /q "Rival Knight Might and Shield\1\.git"
    echo   Внутренний .git в 1 удалён.
) else (
    echo   Внутреннего .git в 1 нет.
)
echo.

echo [3/6] Удаляю случайно созданный файл отчёта диагностики...
del /q "*git_check_report.txt" 2>nul
if exist "*git_check_report.txt" (echo   Не удалось удалить - удалите файл вручную.) else (echo   Отчёт удалён или не найден.)
git rm --cached --ignore-unmatch "*git_check_report.txt"
echo.

echo [4/6] Добавляю все файлы заново и показываю статус...
git add -A
git status
echo.

echo [5/6] Коммичу...
git commit -m "Build 1-2"
if errorlevel 1 echo   Коммит не создан: возможно, нечего коммитить или ошибка выше.
echo.

echo [6/6] Отправляю на GitHub...
git push origin main
if errorlevel 1 echo   Пуш не прошёл - смотрите ошибку выше.
echo.

echo ============================================
echo Готово. Если ошибок не было - всё уже на сервере.
echo Проверьте в GitHub Desktop: Push origin должен
echo показывать 0, а Changes - быть пустым.
echo ============================================
pause
