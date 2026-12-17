@echo off
title Diagnostic du micro
cd /d "%~dp0.."
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0diagnostic_micro.ps1"
echo.
".venv\Scripts\python.exe" scripts\test_micro.py
echo.
echo Si tout est OK, relance Jarvis (double-clic sur lancer_jarvis.bat) pour qu'il reprenne le micro.
pause
