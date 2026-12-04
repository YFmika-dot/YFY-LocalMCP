@echo off
setlocal EnableExtensions
set "BASE=%~dp0"
set "PROXY_URL=http://127.0.0.1:7897"

if not exist "%BASE%01_START_TUNNEL.cmd" (
  echo [ERROR] Place this file next to 01_START_TUNNEL.cmd.
  pause
  exit /b 2
)

rem Explicit tunnel-client proxy settings, confirmed in official documentation.
set "TUNNEL_CLIENT_HTTP_PROXY=%PROXY_URL%"
set "CONTROL_PLANE_HTTP_PROXY=%PROXY_URL%"
set "HARPOON_HTTP_PROXY=%PROXY_URL%"
rem Standard proxy fallback for subprocesses.
set "HTTP_PROXY=%PROXY_URL%"
set "HTTPS_PROXY=%PROXY_URL%"
set "http_proxy=%PROXY_URL%"
set "https_proxy=%PROXY_URL%"
set "NO_PROXY=localhost,127.0.0.1,::1"
set "no_proxy=localhost,127.0.0.1,::1"

echo [INFO] Clash Verge mixed port: 127.0.0.1:7897
echo [INFO] tunnel-client outbound proxy: %TUNNEL_CLIENT_HTTP_PROXY%
echo [INFO] Testing HTTPS through Clash Verge (HTTP 401, 403, etc. can be valid API responses) ...
where curl.exe >nul 2>&1
if %ERRORLEVEL% EQU 0 (
  curl.exe --silent --show-error --connect-timeout 5 --max-time 12 --proxy "%PROXY_URL%" -o NUL -w "[CHECK] API HTTP status: %%{http_code}\n" "https://api.openai.com/v1/models"
  echo [INFO] Curl check complete. Starting original tunnel launcher regardless of status.
) else (
  echo [INFO] curl.exe unavailable; continuing with original launcher.
)

echo.
echo [INFO] Starting existing launcher; tunnel ID and stored key stay in place.
echo.
call "%BASE%01_START_TUNNEL.cmd"
set "STATUS=%ERRORLEVEL%"
echo.
echo [INFO] Original launcher exit code: %STATUS%
pause
exit /b %STATUS%
