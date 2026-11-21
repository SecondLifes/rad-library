@echo off
REM rad.db TRadEventHandler - derle + calistir. Kullanim: build_and_run.bat [Win32|Win64] [norun]
REM Canli testler PostgreSQL parolasini RAD_TEST_PGPWD ya da %LOCALAPPDATA%\rad\test-db.env (RAD_PG_*) icinden alir.
setlocal
pushd "%~dp0"
set PLAT=%~1
if "%PLAT%"=="" set PLAT=Win32
set RSVARS=C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat
if not exist "%RSVARS%" ( echo [HATA] rsvars yok & exit /b 2 )
call "%RSVARS%" >nul
if exist "%LOCALAPPDATA%\rad\test-db.env" for /f "usebackq eol=# tokens=1,* delims==" %%A in ("%LOCALAPPDATA%\rad\test-db.env") do set "%%A=%%B"
if "%DUNITX%"=="" set DUNITX=E:\system\dev\Delphi\src\git\VSoftTechnologies\DUnitX\Source
if "%MORMOT%"=="" set MORMOT=E:\system\dev\Delphi\src\git\synopse\mORMot2\src
if "%UNIDACROOT%"=="" set UNIDACROOT=C:\01\UniDAC\13\Lib
if "%DXROOT%"=="" set DXROOT=C:\01\DevExpress\Library\RS37
if "%DXRES%"=="" set DXRES=C:\01\DevExpress\Library\Sources\Resources
set DCC=dcc32
if /i "%PLAT%"=="Win64" set DCC=dcc64
set PROJ=RunEventHandlerTests
set LOG=%~dp0%PROJ%_%PLAT%_log.txt
if exist "%LOG%" del "%LOG%"
if not exist bin\%PLAT% mkdir bin\%PLAT%
if not exist dcu\%PLAT% mkdir dcu\%PLAT%
%DCC% -B -Q -$Q+ -$R+ -NSSystem;System.Win;Winapi;Vcl;Data;Xml;Web;Soap ^
  -U"%DUNITX%;..\..\..\core;..\..\..\share;..\..\..\component;..\..\unit;%UNIDACROOT%\%PLAT%;%DXROOT%\%PLAT%;%MORMOT%\core;%MORMOT%\crypt;%MORMOT%\db;%MORMOT%\lib;%MORMOT%\net;%MORMOT%" ^
  -I"%MORMOT%;%MORMOT%\core" -R"%DXRES%" -E"%~dp0bin\%PLAT%" -N0"%~dp0dcu\%PLAT%" "%PROJ%.dpr" >> "%LOG%" 2>&1
if errorlevel 1 ( echo === DERLEME BASARISIZ === >> "%LOG%" & type "%LOG%" & exit /b 1 )
if /i "%~2"=="norun" ( type "%LOG%" & exit /b 0 )
"%~dp0bin\%PLAT%\%PROJ%.exe" --exitbehavior:Continue >> "%LOG%" 2>&1
set RC=%ERRORLEVEL%
type "%LOG%"
exit /b %RC%
