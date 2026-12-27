@echo off
REM Open Cube Armada and start the game. Requires Godot 4.6 on PATH.
cd /d "%~dp0"
where godot >nul 2>nul
if %ERRORLEVEL%==0 (
  godot --path "%~dp0" %*
  exit /b %ERRORLEVEL%
)
where godot4 >nul 2>nul
if %ERRORLEVEL%==0 (
  godot4 --path "%~dp0" %*
  exit /b %ERRORLEVEL%
)
echo Godot 4.6 was not found on PATH.
echo Install Godot 4.6, then open this folder's project.godot and click Play.
pause
exit /b 1
