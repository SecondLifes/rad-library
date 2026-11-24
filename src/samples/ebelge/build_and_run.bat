@echo off
REM EdmFaturaGonder: derler ve calistirir. EDM TEST ortamina gercek istek gonderir.
REM Kullanim: build_and_run.bat [hesap.json]   ya da   build_and_run.bat norun (yalniz derler).
setlocal
pushd "%~dp0"
call "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat" >nul
if "%MORMOT%"=="" set MORMOT=E:\system\dev\Delphi\src\git\synopse\mORMot2\src
if not exist "%~dp0bin" mkdir "%~dp0bin"
if not exist "%~dp0dcu" mkdir "%~dp0dcu"
dcc32 -B -Q -$Q+ -$R+ -NSSystem;System.Win;Winapi;Vcl;Data;Xml -U"..\..\core;..\..\component;..\..\vendor\restrequest4d;%MORMOT%\core;%MORMOT%" ^
  -I"%MORMOT%;%MORMOT%\core" -E"%~dp0bin" -N0"%~dp0dcu" EdmFaturaGonder.dpr | findstr /i "error warning lines"
if not exist "%~dp0bin\EdmFaturaGonder.exe" ( popd & exit /b 1 )
if /i "%~1"=="norun" ( popd & exit /b 0 )
"%~dp0bin\EdmFaturaGonder.exe" %*
set RC=%ERRORLEVEL%
popd
exit /b %RC%
