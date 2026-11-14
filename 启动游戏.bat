@echo off
rem 双击运行：启动本地游戏服务器并打开浏览器；关闭本窗口即停止
chcp 65001 >nul
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0server.ps1"
