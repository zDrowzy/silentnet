@echo off
cd /d "%~dp0"
python -m pip install --upgrade pip
python -m pip install pyinstaller pycryptodome requests pillow mss websocket-client
python -m PyInstaller --clean --noconfirm silentnet.spec
if exist dist\silentnet.exe (echo Listo: dist\silentnet.exe) else (echo FALLO la compilacion)
pause
