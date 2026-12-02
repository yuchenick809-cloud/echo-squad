@echo off
chcp 65001 >nul
setlocal
set "ROOT=%~dp0.."
set "GODOT=%ROOT%\.tools\godot\Godot_v4.7.2-stable_win64_console.exe"
set "OUT=%ROOT%\tools\blender\output_preview\godot_live_tps.png"

if not exist "%ROOT%\tools\blender\output_preview" mkdir "%ROOT%\tools\blender\output_preview"
"%GODOT%" --path "%ROOT%" -- --verify-shot "%OUT%"
pause
