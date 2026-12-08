@echo off
setlocal
cd /d "%~dp0"

where py >nul 2>nul
if errorlevel 1 (
    echo Python Launcher was not found.
    echo Install Python 3.11 or newer and enable Add Python to PATH.
    pause
    exit /b 1
)

if not exist ".venv\Scripts\python.exe" (
    echo Creating virtual environment...
    py -3 -m venv .venv
    if errorlevel 1 (
        echo Failed to create virtual environment.
        pause
        exit /b 1
    )
)

echo Installing required packages...
".venv\Scripts\python.exe" -m pip install --upgrade pip
if errorlevel 1 (
    echo Could not update pip.
    pause
    exit /b 1
)
".venv\Scripts\python.exe" -m pip install -r requirements.txt
if errorlevel 1 (
    echo Package installation failed.
    pause
    exit /b 1
)

set /p ADMIN_PASSWORD=Choose an admin password:
if "%ADMIN_PASSWORD%"=="" (
    echo Admin password cannot be empty.
    pause
    exit /b 1
)

set SECRET_KEY=%RANDOM%-%RANDOM%-%RANDOM%-%RANDOM%-DroidInfo-Local-Secret
echo.
echo Starting DroidInfo Portal at http://127.0.0.1:5000
".venv\Scripts\python.exe" -m flask --app app run --host 127.0.0.1 --port 5000
pause
