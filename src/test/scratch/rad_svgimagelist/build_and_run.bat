@echo off
REM rad.svgimagelist - Win32 derle + calistir. "norun" verilirse yalniz derler.
setlocal
pushd "%~dp0"
set RSVARS=C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat
if not exist "%RSVARS%" ( echo [HATA] rsvars yok & exit /b 2 )
call "%RSVARS%" >nul
if "%DUNITX%"=="" set DUNITX=E:\system\dev\Delphi\src\git\VSoftTechnologies\DUnitX\Source
if "%SVGICONDIR%"=="" set SVGICONDIR=C:\01\SVGIconImageList
set PROJ=RunSvgImageListTests
set LOG=%~dp0%PROJ%_log.txt
if exist "%LOG%" del "%LOG%"
if not exist bin mkdir bin
if not exist dcu mkdir dcu
set DX=C:\01\DevExpress\Library\RS37\Win32
set DXRES=C:\01\DevExpress\Library\Sources\Resources
dcc32 -B -Q -$Q+ -$R+ -NSSystem;System.Win;Winapi;Vcl;Vcl.Imaging;Data;Xml ^
  -U"%DUNITX%;..\..\..\component;..\..\unit;%DX%;%SVGICONDIR%\Source;%SVGICONDIR%\Image32\source;%SVGICONDIR%\SVGMagic\source" ^
  -I"%SVGICONDIR%\Source" -R"%DXRES%" -E"%~dp0bin" -N0"%~dp0dcu" "%PROJ%.dpr" >> "%LOG%" 2>&1
if errorlevel 1 ( echo === DERLEME BASARISIZ === >> "%LOG%" & type "%LOG%" & exit /b 1 )
if /i "%~1"=="norun" ( type "%LOG%" & exit /b 0 )
"%~dp0bin\%PROJ%.exe" --exitbehavior:Continue >> "%LOG%" 2>&1
set RC=%ERRORLEVEL%
type "%LOG%"
exit /b %RC%
