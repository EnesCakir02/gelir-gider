@echo off
chcp 65001 >nul
title Ekstre gizleme
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0araclar\gizle.ps1" %*
echo.
pause
