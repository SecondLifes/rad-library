program RunEBelgeTests;

{ rad.ebelge DUnitX runner (scratch): RTL, xmlrtl, MSXML, mORMot2, RESTRequest4D and DUnitX. Phases 2-3: reading and writing; phase 5: EDM provider; phase 6: Izibiz provider (no network). }

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DUnitX.Loggers.Console,
  rad.ebelge in '..\..\..\component\rad.ebelge.pas',
  rad.ebelge.invoice.Tests in '..\..\unit\rad.ebelge.invoice.Tests.pas',
  rad.ebelge.edm.Tests in '..\..\unit\rad.ebelge.edm.Tests.pas',
  rad.ebelge.izibiz.Tests in '..\..\unit\rad.ebelge.izibiz.Tests.pas';

var
  LRunner: ITestRunner;
  LResults: IRunResults;
begin
  ReportMemoryLeaksOnShutdown := True;
  try
    LRunner := TDUnitX.CreateRunner;
    LRunner.UseRTTI := True;
    LRunner.AddLogger(TDUnitXConsoleLogger.Create(True));
    LResults := LRunner.Execute;
    if not LResults.AllPassed then
      System.ExitCode := 1;
  except
    on E: Exception do
    begin
      System.Writeln(E.ClassName, ': ', E.Message);
      System.ExitCode := 2;
    end;
  end;
end.
