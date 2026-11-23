@echo off
REM rad.ebelge Faz 1 - Win32 ve Win64 derleme kaniti, sonra calistirma (ToXml + LoadFromXml cagri yolu).
REM 1. arguman "norun" verilirse yalniz derler. -$Q+ -$R+: host (ERPPlus) ayari.
setlocal
pushd "%~dp0"
set RSVARS=C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat
if not exist "%RSVARS%" ( echo [HATA] rsvars yok & exit /b 2 )
call "%RSVARS%" >nul
set LOG=%~dp0build_log.txt
if exist "%LOG%" del "%LOG%"
set RC=0
call :run Win32 dcc32 "%~dp0bin" "%~dp0dcu" %1
call :run Win64 dcc64 "%~dp0bin64" "%~dp0dcu64" %1
type "%LOG%"
popd
exit /b %RC%

:run
echo ===== %~1 ===== >> "%LOG%"
if not exist "%~3" mkdir "%~3"
if not exist "%~4" mkdir "%~4"
%~2 -B -Q -$Q+ -$R+ -NSSystem;System.Win;Winapi;Xml -U"..\..\..\core;..\..\..\component" ^
  -E"%~3" -N0"%~4" RunEBelgeBuild.dpr >> "%LOG%" 2>&1
if errorlevel 1 (
  echo === DERLEME BASARISIZ %~1 === >> "%LOG%"
  set RC=1
  goto :eof
)
if /i "%~5"=="norun" goto :eof
"%~3\RunEBelgeBuild.exe" "%~dp0out_%~1.xml" >> "%LOG%" 2>&1
if errorlevel 1 set RC=1
goto :eof
