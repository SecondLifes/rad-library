@echo off
REM rad.reports DUnitX testleri - derle + calistir. 1. arguman: Win32 / Win64 / bos (ikisi).
REM Veritabani testleri RAPOR_TEST_PG* ister; yoksa %LOCALAPPDATA%\rad\test-db.env'deki RAD_PG_* degerleri kullanilir.
REM Testler sunucuda gecici bir veritabani acar ve siler; sema spec-kits\Rad-DB\sql\schema.sql'den gelir.
setlocal
pushd "%~dp0"
set RSVARS=C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat
if not exist "%RSVARS%" ( echo [HATA] rsvars yok & exit /b 2 )
call "%RSVARS%" >nul

if "%MORMOT%"=="" set MORMOT=E:\system\dev\Delphi\src\git\synopse\mORMot2\src
if "%DUNITX%"=="" set DUNITX=E:\system\dev\Delphi\src\git\VSoftTechnologies\DUnitX\Source
if "%FRL%"=="" set FRL=C:\01\Fast Reports\VCL\2027.1\Sources
if "%DEXT%"=="" set DEXT=C:\01\tms\Products\dotpas.dext\src\Sources
set ENVFILE=%LOCALAPPDATA%\rad\test-db.env
if exist "%ENVFILE%" for /f "usebackq tokens=1,* delims==" %%a in ("%ENVFILE%") do (
  if "%%a"=="RAD_PG_HOST" if "%RAPOR_TEST_PGHOST%"=="" set RAPOR_TEST_PGHOST=%%b
  if "%%a"=="RAD_PG_PORT" if "%RAPOR_TEST_PGPORT%"=="" set RAPOR_TEST_PGPORT=%%b
  if "%%a"=="RAD_PG_USER" if "%RAPOR_TEST_PGUSER%"=="" set RAPOR_TEST_PGUSER=%%b
  if "%%a"=="RAD_PG_PASS" if "%RAPOR_TEST_PGPWD%"=="" set RAPOR_TEST_PGPWD=%%b
)
set PROJ=RunReportTests
set LOG=%~dp0%PROJ%_log.txt
if exist "%LOG%" del "%LOG%"
set RC=0
if "%~1"=="" (
  call :run Win32 dcc32 "%~dp0bin" "%~dp0dcu"
  call :run Win64 dcc64 "%~dp0bin64" "%~dp0dcu64"
) else if /i "%~1"=="Win64" (
  call :run Win64 dcc64 "%~dp0bin64" "%~dp0dcu64"
) else (
  call :run Win32 dcc32 "%~dp0bin" "%~dp0dcu"
)
type "%LOG%"
exit /b %RC%

:run
echo ===== %~1 %PROJ% ===== >> "%LOG%"
if not exist "%~3" mkdir "%~3"
if not exist "%~4" mkdir "%~4"
set UNI=C:\01\UniDAC\13\Lib\%~1
set DX=C:\01\DevExpress\Library\RS37\%~1
set DXRES=C:\01\DevExpress\Library\Sources\Resources
set FRLIB=%FRL%\LibRS37\VCL\%~1
REM -$Q+ -$R+: hosts such as ERPPlus build with overflow and range checks on.
%~2 -B -Q -$Q+ -$R+ %DCCX% -NSSystem;System.Win;Winapi;Vcl;Vcl.Imaging;Data;Xml ^
  -U"%DUNITX%;..\..\..\core;..\..\..\component;..\..\..\share;..\..\unit;%UNI%;%DX%;%FRLIB%;%DEXT%\Core;%MORMOT%\core;%MORMOT%\crypt;%MORMOT%\lib;%MORMOT%\net;%MORMOT%\db;%MORMOT%" ^
  -I"%MORMOT%;%MORMOT%\core" -R"%DXRES%;%FRLIB%" ^
  -E"%~3" -N0"%~4" "%PROJ%.dpr" >> "%LOG%" 2>&1
if errorlevel 1 (
  echo === DERLEME BASARISIZ %~1 === >> "%LOG%"
  set RC=1
  goto :eof
)
"%~3\%PROJ%.exe" --exitbehavior:Continue >> "%LOG%" 2>&1
if errorlevel 1 set RC=1
goto :eof
