@echo off
REM rad.ebelge - Win32 ve Win64 derleme ve calistirma.
REM RunEBelgeBuild: Faz 1 cagri yolu kaniti (ToXml + LoadFromXml). RunEBelgeTests: Faz 2-3 DUnitX okuma ve
REM yazma testleri; GIB ornekleri ve XSD seti once prepare_samples.ps1 ile src\test\data\ebelge altina kopyalanir
REM (git disi). Her test kosusundan sonra ebelge_compare.py yazilan faturalari Python dokumuyle, ebelge_schematron.py
REM GIB sematronuyla karsilastirir (Saxon + SchXslt, src\test\data\ebelge\tools; faz3-ubl-yazma.md Bolum 6).
REM 1. arguman "norun" verilirse yalniz derler. -$Q+ -$R+: host (ERPPlus) ayari.
setlocal
pushd "%~dp0"
set RSVARS=C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat
if not exist "%RSVARS%" ( echo [HATA] rsvars yok & exit /b 2 )
call "%RSVARS%" >nul
if "%DUNITX%"=="" set DUNITX=E:\system\dev\Delphi\src\git\VSoftTechnologies\DUnitX\Source
set LOG=%~dp0build_log.txt
if exist "%LOG%" del "%LOG%"
set RC=0
for %%P in (RunEBelgeBuild RunEBelgeTests) do (
  call :run Win32 dcc32 "%~dp0bin" "%~dp0dcu" %%P %1
  call :run Win64 dcc64 "%~dp0bin64" "%~dp0dcu64" %%P %1
)
type "%LOG%"
popd
exit /b %RC%

:run
echo ===== %~1 %~5 ===== >> "%LOG%"
if not exist "%~3" mkdir "%~3"
if not exist "%~4" mkdir "%~4"
%~2 -B -Q -$Q+ -$R+ -NSSystem;System.Win;Winapi;Xml -U"%DUNITX%;..\..\..\core;..\..\..\component;..\..\unit" ^
  -E"%~3" -N0"%~4" %~5.dpr >> "%LOG%" 2>&1
if errorlevel 1 (
  echo === DERLEME BASARISIZ %~1 %~5 === >> "%LOG%"
  set RC=1
  goto :eof
)
if /i "%~6"=="norun" goto :eof
if /i "%~5"=="RunEBelgeBuild" (
  "%~3\%~5.exe" "%~dp0out_%~1.xml" >> "%LOG%" 2>&1
) else (
  "%~3\%~5.exe" --exitbehavior:Continue >> "%LOG%" 2>&1
)
if errorlevel 1 (
  echo === CALISMA BASARISIZ %~1 %~5 === >> "%LOG%"
  set RC=1
)
if /i "%~5"=="RunEBelgeTests" call :compare %~1
goto :eof

:compare
set DATA=%~dp0..\..\data\ebelge
python -I "%~dp0ebelge_expected.py" "%DATA%\written" >> "%LOG%" 2>&1
python -I "%~dp0ebelge_compare.py" "%DATA%\gib" "%DATA%\written" >> "%LOG%" 2>&1
if errorlevel 1 (
  echo === PYTHON KARSILASTIRMASI BASARISIZ %~1 === >> "%LOG%"
  set RC=1
)
python -I "%~dp0ebelge_schematron.py" "%DATA%" >> "%LOG%" 2>&1
if errorlevel 1 (
  echo === SEMATRON BASARISIZ %~1 === >> "%LOG%"
  set RC=1
)
goto :eof
