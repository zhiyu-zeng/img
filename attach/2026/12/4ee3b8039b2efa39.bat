@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo 正在合并 17 个分卷...
copy /b WD-Router-Module-Materials.zip.001 + WD-Router-Module-Materials.zip.002 + WD-Router-Module-Materials.zip.003 + WD-Router-Module-Materials.zip.004 + WD-Router-Module-Materials.zip.005 + WD-Router-Module-Materials.zip.006 + WD-Router-Module-Materials.zip.007 + WD-Router-Module-Materials.zip.008 + WD-Router-Module-Materials.zip.009 + WD-Router-Module-Materials.zip.010 + WD-Router-Module-Materials.zip.011 + WD-Router-Module-Materials.zip.012 + WD-Router-Module-Materials.zip.013 + WD-Router-Module-Materials.zip.014 + WD-Router-Module-Materials.zip.015 + WD-Router-Module-Materials.zip.016 + WD-Router-Module-Materials.zip.017 WD-Router-Module-Materials.zip
if exist WD-Router-Module-Materials.zip (
  echo.
  echo 合并完成: WD-Router-Module-Materials.zip
  echo MD5 应为: 6ca08e55eab804cf11557c804870857d
) else (
  echo.
  echo 合并失败，请确认 17 个分卷都在本目录。
)
pause
