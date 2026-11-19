@echo off
REM rad.db TRadUnitOfWork - Win32 derle + calistir. "norun" verilirse yalniz derler. RAD_TEST_PGPWD ortamda olmali.
setlocal
pushd "%~dp0"
set RSVARS=C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat
if not exist "%RSVARS%" ( echo [HATA] rsvars yok & exit /b 2 )
call "%RSVARS%" >nul
if "%DUNITX%"=="" set DUNITX=E:\system\dev\Delphi\src\git\VSoftTechnologies\DUnitX\Source
if "%MORMOT%"=="" set MORMOT=E:\system\dev\Delphi\src\git\synopse\mORMot2\src
if "%UNIDAC%"=="" set UNIDAC=C:\01\UniDAC\13\Lib\Win32
if "%DXLIB%"=="" set DXLIB=C:\01\DevExpress\Library\RS37\Win32
if "%DXRES%"=="" set DXRES=C:\01\DevExpress\Library\Sources\Resources
set PROJ=RunUnitOfWorkTests
set LOG=%~dp0%PROJ%_log.txt
if exist "%LOG%" del "%LOG%"
if not exist bin mkdir bin
if not exist dcu mkdir dcu
dcc32 -B -Q -$Q+ -$R+ -NSSystem;System.Win;Winapi;Vcl;Data;Xml;Web;Soap ^
  -U"%DUNITX%;..\..\..\core;..\..\..\share;..\..\..\component;..\..\unit;%UNIDAC%;%DXLIB%;%MORMOT%\core;%MORMOT%\crypt;%MORMOT%\db;%MORMOT%\lib;%MORMOT%\net;%MORMOT%" ^
  -I"%MORMOT%;%MORMOT%\core" -R"%DXRES%" -E"%~dp0bin" -N0"%~dp0dcu" "%PROJ%.dpr" >> "%LOG%" 2>&1
if errorlevel 1 ( echo === DERLEME BASARISIZ === >> "%LOG%" & type "%LOG%" & exit /b 1 )
if /i "%~1"=="norun" ( type "%LOG%" & exit /b 0 )
"%~dp0bin\%PROJ%.exe" --exitbehavior:Continue >> "%LOG%" 2>&1
set RC=%ERRORLEVEL%
type "%LOG%"
exit /b %RC%
