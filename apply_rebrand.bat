@echo off
chcp 65001 >nul
echo ============================================
echo   تطبيق تخصيص الهوية والروابط (White-Label)
echo ============================================
node "%~dp0rebrand.mjs"
echo.
pause
