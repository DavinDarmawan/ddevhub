@echo off
title Build APK UTB Task Tracker
echo ====================================================
echo      Membuat File APK Installer untuk HP
echo ====================================================
cd /d "%~dp0"
call flutter build apk --release
echo.
echo ====================================================
echo Selesai! File APK Anda berada di:
echo build\app\outputs\flutter-apk\app-release.apk
echo ====================================================
pause
