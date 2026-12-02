@echo off
chcp 65001 >nul
setlocal
set "ROOT=%~dp0"
set "BLENDER=%ROOT%.tools\blender\blender-5.3.0-windows-x64\blender.exe"

if not exist "%BLENDER%" (
    for /f "delims=" %%i in ('where blender 2^>nul') do set "BLENDER=%%i"
)

if not exist "%BLENDER%" (
    echo [ERROR] Blender 5.x not found. Please install Blender or place it in .tools\blender\
    pause
    exit /b 1
)

echo [Echo Squad] Running Blender PBR Texture Baker + 15 GLB High-Detail Models...
"%BLENDER%" --background --factory-startup --python-exit-code 1 --python "%ROOT%tools\blender\build_all.py"
if %errorlevel% neq 0 (
    echo [ERROR] Blender asset pipeline failed!
    pause
    exit /b 1
)
echo [OK] All PBR textures and GLB models rebuilt cleanly!
pause
