@echo off
setlocal
chcp 65001 >nul
set "HERE=%~dp0"
title YFY Secure MCP Tunnel
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%HERE%start_tunnel.ps1"
set "RC=%ERRORLEVEL%"
echo.
echo Tunnel process finished. Exit code: %RC%
echo Keep this window open while testing; review the messages above.
pause
exit /b %RC%
