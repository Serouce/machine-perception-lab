@echo off
setlocal
title Machine Perception Lab
cd /d "%~dp0" || exit /b 1
set "JULIA=%LOCALAPPDATA%\Programs\Julia-1.13.5\bin\julia.exe"
set "JULIA_NUM_PRECOMPILE_TASKS=2"
if not exist "%JULIA%" (
    echo Julia 1.13.5 was not found at "%JULIA%".
    pause
    exit /b 1
)
set "MODE="
if /i "%~1"=="--check" set "MODE=--check"
echo Starting Pluto. Keep this window open. To stop, press Ctrl+C.
"%JULIA%" --project=. --startup-file=no --threads=2 .setup\start.jl %MODE%
if errorlevel 1 (
    if not defined MODE pause
    exit /b 1
)
