@echo off
echo === Running Claude Code Log Viewer from source (Windows) ===

where python >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Python is not installed!
    pause
    exit /b 1
)

python --version

echo Extracting conversation logs...
python src\backend\extract_logs.py

echo Starting server on http://localhost:8001
python src\backend\server-daemon.py
