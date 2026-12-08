@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo 正在合并 2 个分卷...
copy /b WW-Web-Backend-code.zip.001 + WW-Web-Backend-code.zip.002 WW-Web-Backend-code.zip
if exist WW-Web-Backend-code.zip (
  echo.
  echo 合并完成: WW-Web-Backend-code.zip
  echo MD5 应为: 2310d61a7a49d5dfb7f1d68da95d08c2
) else (
  echo.
  echo 合并失败，请确认两个分卷都在本目录。
)
pause
