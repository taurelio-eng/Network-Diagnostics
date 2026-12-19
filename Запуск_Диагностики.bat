@echo off
chcp 65001 >nul
cd /d "%~dp0"

set "PSFILE="
for %%F in (*.ps1) do (
    if not defined PSFILE set "PSFILE=%%~fF"
)

if not defined PSFILE (
    echo Не найден файл .ps1 рядом с этим .bat
    pause
    exit /b 1
)

powershell.exe -NoExit -ExecutionPolicy Bypass -Command "Start-Process powershell.exe -Verb RunAs -ArgumentList '-NoExit','-ExecutionPolicy','Bypass','-File','\"%PSFILE%\"'"