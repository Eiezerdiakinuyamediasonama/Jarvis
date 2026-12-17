@echo off
cd /d "%~dp0.."
chcp 65001 >nul
set UV_PYTHON_INSTALL_DIR=%USERPROFILE%\.uv\python
set UV_CACHE_DIR=%USERPROFILE%\.uv\cache
python -m uv run scripts\test_micro.py
pause
