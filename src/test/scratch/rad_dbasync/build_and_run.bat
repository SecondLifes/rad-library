@echo off
rem Usage: build_and_run.bat [Win32|Win64]   (default Win32). TARGET, not PLATFORM: rsvars clears PLATFORM.
setlocal
pushd "%~dp0"
set TARGET=%~1
if "%TARGET%"=="" set TARGET=Win32
set RSVARS=C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat
if not exist "%RSVARS%" ( echo [ERROR] rsvars not found & exit /b 2 )
call "%RSVARS%" >nul

if "%MORMOT%"=="" set MORMOT=E:\system\dev\Delphi\src\git\synopse\mORMot2\src
if "%UNIDAC%"=="" set UNIDAC=C:\01\UniDAC\13\Lib\%TARGET%
if "%DXLIB%"=="" set DXLIB=C:\01\DevExpress\Library\RS37\%TARGET%
if "%DXRES%"=="" set DXRES=C:\01\DevExpress\Library\Sources\Resources
if not exist "%UNIDAC%\Uni.dcu" ( echo [ERROR] UniDAC not found: %UNIDAC% & exit /b 4 )

set DCC=dcc32
if /I "%TARGET%"=="Win64" set DCC=dcc64
set OUT=%~dp0bin\%TARGET%
set DCU=%~dp0dcu\%TARGET%
if not exist "%OUT%" mkdir "%OUT%"
if not exist "%DCU%" mkdir "%DCU%"

set LOG=%~dp0test_log_%TARGET%.txt
%DCC% -B -Q -$Q+ -$R+ -NSSystem;System.Win;Winapi;Vcl;Data;Xml;Web;Soap ^
  -U"..\..\..\core;..\..\..\share;..\..\..\component;%UNIDAC%;%DXLIB%;%MORMOT%\core;%MORMOT%\crypt;%MORMOT%\db;%MORMOT%\lib;%MORMOT%\net;%MORMOT%" ^
  -I"%MORMOT%;%MORMOT%\core" -R"%DXRES%" ^
  -E"%OUT%" -N0"%DCU%" "DbAsyncLiveTest.dpr" > "%LOG%" 2>&1
set ERR=%ERRORLEVEL%
if %ERR% NEQ 0 ( type "%LOG%" & echo === BUILD FAILED === & exit /b %ERR% )

"%OUT%\DbAsyncLiveTest.exe" >> "%LOG%" 2>&1
set ERR=%ERRORLEVEL%
type "%LOG%"
exit /b %ERR%
