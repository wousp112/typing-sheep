@echo off
cd /d "%~dp0"
if not exist art xcopy /e /i /q ..\art art >nul
set CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe
if not exist "%CSC%" set CSC=%WINDIR%\Microsoft.NET\Framework\v4.0.30319\csc.exe
"%CSC%" /nologo /codepage:65001 /target:winexe /optimize+ /unsafe /win32icon:sheep.ico /out:Sheep.exe /r:System.dll,System.Drawing.dll,System.Windows.Forms.dll Sheep.cs
if errorlevel 1 (pause & exit /b 1)
start "" Sheep.exe
