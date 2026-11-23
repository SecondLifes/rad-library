@echo off
REM EDM TEST ortamina canli istek: yalniz elle calistirilir (faz4-provider.md 13.2).
REM Hesap: src\Bilgiler\test.json (git disi), efatura.edm.username/password/vkn/url. Degerler repoya yazilmaz.
REM 1. arguman "norun" verilirse yalniz derler.
setlocal
pushd "%~dp0"
call "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat" >nul
if "%DUNITX%"=="" set DUNITX=E:\system\dev\Delphi\src\git\VSoftTechnologies\DUnitX\Source
if "%MORMOT%"=="" set MORMOT=E:\system\dev\Delphi\src\git\synopse\mORMot2\src
if not exist "%~dp0bin" mkdir "%~dp0bin"
if not exist "%~dp0dcu" mkdir "%~dp0dcu"
dcc32 -B -Q -$Q+ -$R+ -NSSystem;System.Win;Winapi;Vcl;Data;Xml -U"%DUNITX%;..\..\..\core;..\..\..\component;..\..\..\vendor\restrequest4d;..\..\unit;%MORMOT%\core;%MORMOT%" ^
  -I"%MORMOT%;%MORMOT%\core" -E"%~dp0bin" -N0"%~dp0dcu" RunEBelgeEdmLive.dpr | findstr /i "error warning lines"
if errorlevel 1 if not exist "%~dp0bin\RunEBelgeEdmLive.exe" ( popd & exit /b 1 )
if /i "%~1"=="norun" ( popd & exit /b 0 )
"%~dp0bin\RunEBelgeEdmLive.exe"
set RC=%ERRORLEVEL%
popd
exit /b %RC%
