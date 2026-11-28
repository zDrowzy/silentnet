@echo off
cd /d "%~dp0"
pip install pyinstaller websocket-client
pyinstaller --clean --noconfirm silentnet.spec
echo Listo: dist\silentnet.exe
pause
