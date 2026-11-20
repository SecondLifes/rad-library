program DbAsyncLiveTest;

{$APPTYPE CONSOLE}

(* Live PostgreSQL probe for rad.db async and unit-of-work contracts (SRC-01, SRC-02, SRC-14 of the
   Codex src report). Connection: the RAD_PG_ values in %LOCALAPPDATA%\rad\test-db.env, database testdb.
   Without the env file or server every check is skipped and the exit code is 3. *)

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  Data.DB,
  Uni,
  UniProvider,
  PostgreSQLUniProvider,
  rad.thread,
  rad.db;

var
  GOk, GFail: Integer;
  GEnv: TStringList;

procedure Check(AOk: Boolean; const AName: string; const ADetail: string = '');
begin
  if AOk then
  begin
    Inc(GOk);
    Writeln('  [OK]   ', AName);
  end
  else
  begin
    Inc(GFail);
    Writeln('  [FAIL] ', AName, '  ', ADetail);
  end;
  Flush(Output);
end;

function Env(const AKey: string; const ADefault: string = ''): string;
var
  I: Integer;
begin
  Result := GetEnvironmentVariable(AKey);
  if Result <> '' then
    Exit;
  for I := 0 to GEnv.Count - 1 do
    if GEnv[I].StartsWith(AKey + '=') then
      Exit(Trim(GEnv[I].Substring(Length(AKey) + 1)));
  Result := ADefault;
end;

function NewConnection: TRadConnection;
begin
  Result := TRadConnection.Create(nil);
  Result.ProviderName := 'PostgreSQL';
  Result.Server := Env('RAD_PG_HOST', '127.0.0.1');
  Result.Port := StrToIntDef(Env('RAD_PG_PORT', '5432'), 5432);
  Result.Database := Env('RAD_PG_DB', 'testdb');
  Result.Username := Env('RAD_PG_USER', 'postgres');
  Result.Password := Env('RAD_PG_PASS');
  Result.LoginPrompt := False;
end;

function Backend(AConn: TUniConnection): Integer;
var
  Q: TUniQuery;
begin
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := AConn;
    Q.SQL.Text := 'select pg_backend_pid() as p';
    Q.Open;
    Result := Q.Fields[0].AsInteger;
  finally
    Q.Free;
  end;
end;

// Runs the task to the end on this (main) thread and returns its error text, '' on success.
function RunTask(ATask: TRadTask): string;
var
  LError: string;
begin
  LError := '';
  ATask.OnError(procedure(t: TRadTask) begin LError := t.ErrorMsg; end).Wait;
  Result := LError;
end;

// TRadConnection.ExecAsync runs on a clone; it must be its own server session, not the caller's
// session shared across threads (AssignConnect shares it).
procedure CloneIsOwnSession(AConn: TRadConnection);
var
  Q: TUniQuery;
  LErr: string;
begin
  Writeln('--- TRadConnection.ExecAsync session');
  AConn.ExecSQL('drop table if exists rad_async_pid');
  AConn.ExecSQL('create table rad_async_pid (p integer)');
  LErr := RunTask(AConn.ExecAsync('insert into rad_async_pid select pg_backend_pid()'));
  Check(LErr = '', 'A1 ExecAsync runs', LErr);
  Q := TUniQuery.Create(nil);
  try
    Q.Connection := AConn;
    Q.SQL.Text := 'select p from rad_async_pid';
    Q.Open;
    Check((Q.RecordCount = 1) and (Q.Fields[0].AsInteger <> Backend(AConn)),
      'A2 the async statement ran in a separate server session (pg_backend_pid differs)',
      Format('async=%d main=%d', [Q.Fields[0].AsInteger, Backend(AConn)]));
  finally
    Q.Free;
  end;
  Check(AConn.Connected and (Backend(AConn) > 0), 'A3 the source connection stays usable');
  AConn.ExecSQL('drop table if exists rad_async_pid');
end;

procedure QueryExecAsync(AConn: TRadConnection);
var
  Q: TRadQuery;
  LErr: string;
begin
  Writeln('--- TRadQuery.ExecAsync');
  AConn.ExecSQL('drop table if exists rad_async_t');
  AConn.ExecSQL('create table rad_async_t (v integer)');
  Q := TRadQuery.Create(nil);
  try
    Q.Connection := AConn;
    Q.SQL.Text := 'insert into rad_async_tablo_yok values (1)';
    LErr := RunTask(Q.ExecAsync);
    Check(Pos('rad_async_tablo_yok', LErr) > 0, 'B1 a failing statement reaches OnError with the server''s message',
      LErr);
    Check(AConn.Connected, 'B2 the source connection is untouched after the failure');
    Q.SQL.Text := 'insert into rad_async_t (v) values (:v)';
    Q.ParamByName('v').AsInteger := 42;
    LErr := RunTask(Q.ExecAsync);
    Check(LErr = '', 'B3 parameterized statement runs', LErr);
  finally
    Q.Free;
  end;
  Q := TRadQuery.Create(nil);
  try
    Q.Connection := AConn;
    Q.SQL.Text := 'select count(*) from rad_async_t where v = 42';
    Q.Open;
    Check(Q.Fields[0].AsInteger = 1, 'B4 the parameter value was sent (row with v = 42 exists)',
      IntToStr(Q.Fields[0].AsInteger));
  finally
    Q.Free;
  end;
end;

procedure QueryOpenAsync(AConn: TRadConnection);
var
  Q: TRadQuery;
  LErr: string;
begin
  Writeln('--- TRadQuery.OpenAsync');
  Q := TRadQuery.Create(nil);
  try
    Q.Connection := AConn;
    Q.SQL.Text := 'select generate_series(1, 5) as n';
    LErr := RunTask(Q.OpenAsync);
    Check(LErr = '', 'C1 OpenAsync succeeds', LErr);
    Check(Q.Active and (Q.RecordCount = 5), 'C2 the query is open with its rows', IntToStr(Q.RecordCount));
    Check(not Q.ControlsDisabled, 'C3 controls are enabled again');
    Q.SQL.Text := 'select generate_series(1, 3) as n';
    LErr := RunTask(Q.OpenAsync);
    Check((LErr = '') and Q.Active and (Q.RecordCount = 3), 'C4 a second OpenAsync works', LErr);
    Q.SQL.Text := 'select * from rad_async_tablo_yok';
    LErr := RunTask(Q.OpenAsync);
    Check(Pos('rad_async_tablo_yok', LErr) > 0, 'C5 a failing open reaches OnError', LErr);
    Check(not Q.ControlsDisabled, 'C6 controls are enabled again after the failure');
  finally
    Q.Free;
  end;
end;

procedure UnitOfWorkConnection(AConn: TRadConnection);
var
  LOther: TRadConnection;
  LWork: TRadUnitOfWork;
  Q: TRadQuery;
  LRaised: Boolean;
begin
  Writeln('--- TRadUnitOfWork');
  LOther := NewConnection;
  LWork := TRadUnitOfWork.Create(nil);
  Q := TRadQuery.Create(nil);
  try
    LOther.Connect;
    LWork.Connection := AConn;
    Q.Connection := LOther;
    LRaised := False;
    try
      LWork.RegisterDataSet(Q, waInsert);
    except
      on Exception do LRaised := True;
    end;
    Check(LRaised, 'D1 a dataset on another connection is refused');
    Q.Connection := AConn;
    LRaised := False;
    try
      LWork.RegisterDataSet(Q, waInsert);
    except
      on Exception do LRaised := True;
    end;
    Check(not LRaised, 'D2 a dataset on the same connection is accepted');
    LWork.Clear;
  finally
    Q.Free;
    LWork.Free;
    LOther.Free;
  end;
end;

var
  LConn: TRadConnection;
  LPath: string;
begin
  ReportMemoryLeaksOnShutdown := True;
  GEnv := TStringList.Create;
  try
    LPath := TPath.Combine(TPath.Combine(GetEnvironmentVariable('LOCALAPPDATA'), 'rad'), 'test-db.env');
    if TFile.Exists(LPath) then
      GEnv.LoadFromFile(LPath, TEncoding.UTF8);
    LConn := NewConnection;
    try
      try
        LConn.Connect;
      except
        on E: Exception do
        begin
          Writeln('SKIP: no test database (', E.Message, ')');
          ExitCode := 3;
          Exit;
        end;
      end;
      try
        CloneIsOwnSession(LConn);
        QueryExecAsync(LConn);
        QueryOpenAsync(LConn);
        UnitOfWorkConnection(LConn);
      except
        on E: Exception do
          Check(False, 'unexpected ' + E.ClassName, E.Message);
      end;
      LConn.ExecSQL('drop table if exists rad_async_t');
    finally
      LConn.Free;
    end;
  finally
    GEnv.Free;
  end;
  Writeln(Format('RESULT: %d ok, %d fail', [GOk, GFail]));
  if GFail > 0 then
    ExitCode := 1;
end.
