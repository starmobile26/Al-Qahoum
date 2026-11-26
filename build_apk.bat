@echo off
chcp 65001 > nul
setlocal
title Export AlQahoum APK

set "JAVA_HOME=C:\Program Files\Android\Android Studio\jbr"
set "PATH=%JAVA_HOME%\bin;C:\Users\USER\develop\flutter\bin;%PATH%"

echo Building APK (split-per-abi)...
call flutter build apk --release --split-per-abi

if %ERRORLEVEL% NEQ 0 (
    echo Build failed with error code %ERRORLEVEL%
    pause
    exit /b %ERRORLEVEL%
)

if not exist "%~dp0تطبيقات_جاهزة" mkdir "%~dp0تطبيقات_جاهزة"

copy /y "%~dp0build\app\outputs\flutter-apk\app-arm64-v8a-release.apk" "%~dp0تطبيقات_جاهزة\القحوم_للهواتف_الحديثة_arm64.apk" > nul
copy /y "%~dp0build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk" "%~dp0تطبيقات_جاهزة\القحوم_للهواتف_القديمة_armv7.apk" > nul
copy /y "%~dp0build\app\outputs\flutter-apk\app-x86_64-release.apk" "%~dp0تطبيقات_جاهزة\القحوم_للمحاكيات_x86_64.apk" > nul

echo Success! APK files generated in تطبيقات_جاهزة
pause
