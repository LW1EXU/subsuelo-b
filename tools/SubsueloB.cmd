@echo off
setlocal
set "engine=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" (
    where godot.exe >nul 2>&1
    if errorlevel 1 (
        echo Abri el proyecto en Godot 4.8 y ejecuta tools/Portada.tscn con F6.
        pause
        exit /b 1
    )
    set "engine=godot.exe"
)
pushd "%~dp0.." || exit /b 1
if not exist ".godot\imported\confirm.png-*.ctex" (
    start "" /wait "%engine%" --headless --path . --import
    if errorlevel 1 exit /b 1
)
start "" "%engine%" --path . res://tools/Portada.tscn
popd
