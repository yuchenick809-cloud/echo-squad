@echo off
chcp 65001 >nul
setlocal
set "ROOT=%~dp0"
set "GODOT=%ROOT%.tools\godot\Godot_v4.7.2-stable_win64.exe"

if exist "%GODOT%" (
    echo [Echo Squad] Starting Godot 4.7.2 Forward+ Client...
    start "" "%GODOT%" --path "%ROOT%"
    exit /b 0
)

where godot >nul 2>nul
if %errorlevel%==0 (
    echo [Echo Squad] Starting system Godot...
    start "" godot --path "%ROOT%"
    exit /b 0
)

echo [ERROR] Godot 4 executable not found at %GODOT% or in PATH.
echo Please download Godot 4.7+ from https://godotengine.org/download/windows/
pause
exit /b 1
