@echo off
title Jarvis
rem Lanceur de l'assistant vocal. Se place dans le dossier du projet puis
rem demarre jarvis14.py. Utilise d'abord le Python du .venv (ne depend pas du
rem PATH, fiable au demarrage de Windows), sinon uv ou qu'il soit installe.
cd /d "%~dp0"
git pull --ff-only 2>nul
if exist ".venv\Scripts\python.exe" (
    ".venv\Scripts\python.exe" jarvis14.py
) else if exist "%USERPROFILE%\.local\bin\uv.exe" (
    "%USERPROFILE%\.local\bin\uv.exe" run python jarvis14.py
) else (
    uv run python jarvis14.py
)
echo.
echo Jarvis s'est arrete. Vous pouvez fermer cette fenetre.
pause
