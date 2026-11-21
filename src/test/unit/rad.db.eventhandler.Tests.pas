unit rad.db.eventhandler.Tests;

(* TRadEventHandler.Query: handler kendini sorgunun Setting.EventHandlers listesine ekler, free olunca siler;
  sorgu önce free olursa handler'da asılı referans kalmaz. Bağlantısız testler DB istemez.

  Scroll olayları ve OnEvent içinde liste değişimi açık bir dataset ister: canlı PostgreSQL. Parola
  RAD_TEST_PGPWD ya da RAD_PG_PASS ortam değişkeninden okunur (build_and_run.bat test-db.env'i yükler);
  ikisi de yoksa bu testler "atlandı" diye geçer. *)

interface

uses
  DUnitX.TestFramework,
  System.SysUtils, System.Classes, System.Rtti, Data.DB, Uni, PostgreSQLUniProvider,
  rad.db;

type
  [TestFixture]
  TRadEventHandlerTests = class
  strict private
    FCn: TRadConnection;
    FOwner: TComponent;
    FQry: TRadQuery;
    FEvh: TRadEventHandler;
    FVictim: TRadEventHandler;
    FLog: string;
    function Sayi(AQry: TRadQuery): Integer;
    function Yukle(const ADfm: string): TComponent;
    function CanliSorgu(const ASQL: string): TRadQuery;
    function Atla: Boolean;
    function NewHandler(AEvents: TRadDSEventKinds; AOnEvent: TRadDSNotifyEvent): TRadEventHandler;
    procedure OnKaydet(const AEvent: TRadDSEventKind; ADataSet: TDataSet; const AArgs: TArray<TValue>);
    procedure OnH1(const AEvent: TRadDSEventKind; ADataSet: TDataSet; const AArgs: TArray<TValue>);
    procedure OnKill(const AEvent: TRadDSEventKind; ADataSet: TDataSet; const AArgs: TArray<TValue>);
    procedure OnH2(const AEvent: TRadDSEventKind; ADataSet: TDataSet; const AArgs: TArray<TValue>);
    procedure OnH3(const AEvent: TRadDSEventKind; ADataSet: TDataSet; const AArgs: TArray<TValue>);
    procedure OnGlobal(const AEvent: TRadDSEventKind; ADataSet: TDataSet; const AArgs: TArray<TValue>);
  public
    [SetupFixture] procedure SetupFixture;
    [TearDownFixture] procedure TearDownFixture;
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;

    [Test] procedure Query_Atayinca_ListeyeEklenir;
    [Test] procedure Query_IkiKezAtayinca_TekOge;
    [Test] procedure Query_ElleEklenmisken_CiftOlmaz;
    [Test] procedure ElleIkinciAtama_EArgumentException;
    [Test] procedure Query_Degisince_EskiSorgudanCikar;
    [Test] procedure Query_Nil_ListedenCikar;
    [Test] procedure HandlerFree_QueryIleEklenen_Silinir;
    [Test] procedure HandlerFree_ElleEklenen_Silinir;
    [Test] procedure QueryOnceFree_HandlerQueryNil_SonraHandlerFree_AVYok;
    [Test] procedure SahipFree_HandlerOnceOlusturulmus_AVYok;
    [Test] procedure SahipFree_QueryOnceOlusturulmus_AVYok;
    [Test] procedure Tasarimda_Eklenmez;
    [Test] procedure Dfm_HandlerSonra_LoadedEkler;
    [Test] procedure Dfm_HandlerOnce_IleriReferans_LoadedEkler;
    [Test] procedure Dfm_OgeVeQueryBirlikte_TekOge;
    [Test] procedure Dfm_EskiCiftOge_YuklemeBozulmaz;

    [Test] procedure Canli_Scroll_Next_OnceBeforeSonraAfter;
    [Test] procedure Canli_Scroll_EventsteYoksa_Cagrilmaz;
    [Test] procedure Canli_Scroll_GlobalEventeGider;
    [Test] procedure Canli_OnEventIcindeSonrakiHandlerFree_O_Cagrilmaz;
    [Test] procedure Canli_OnEventIcindeOncekiHandlerFree_Sonraki_Atlanmaz;
    [Test] procedure Canli_EskiCiftOge_TekKezCagrilir;
  end;

implementation

type
  TComponentAccess = class(TComponent);

function Ortam(const AAdlar: array of string; const AVarsayilan: string): string;
var
  LAd: string;
begin
  for LAd in AAdlar do
  begin
    Result := GetEnvironmentVariable(LAd);
    if Result <> '' then
      Exit;
  end;
  Result := AVarsayilan;
end;

{ TRadEventHandlerTests }

procedure TRadEventHandlerTests.SetupFixture;
var
  LPwd: string;
begin
  LPwd := Ortam(['RAD_TEST_PGPWD', 'RAD_PG_PASS'], '');
  if LPwd = '' then
    Exit;
  FCn := TRadConnection.Create(nil);
  FCn.ProviderName := 'PostgreSQL';
  FCn.Server := Ortam(['RAD_TEST_PGHOST', 'RAD_PG_HOST'], '127.0.0.1');
  FCn.Port := StrToInt(Ortam(['RAD_TEST_PGPORT', 'RAD_PG_PORT'], '5432'));
  FCn.Username := Ortam(['RAD_TEST_PGUSER', 'RAD_PG_USER'], 'postgres');
  FCn.Password := LPwd;
  FCn.Database := Ortam(['RAD_TEST_PGDB', 'RAD_PG_DB'], 'postgres');
  FCn.LoginPrompt := False;
  FCn.Connect;
end;

procedure TRadEventHandlerTests.TearDownFixture;
begin
  FreeAndNil(FCn);
end;

procedure TRadEventHandlerTests.Setup;
begin
  FOwner := TComponent.Create(nil);
  FQry := TRadQuery.Create(FOwner);
  FEvh := TRadEventHandler.Create(FOwner);
  FVictim := nil;
  FLog := '';
end;

procedure TRadEventHandlerTests.TearDown;
begin
  if FCn <> nil then
    FCn.GlobalEvent := nil;
  FreeAndNil(FOwner);
  FQry := nil;
  FEvh := nil;
end;

function TRadEventHandlerTests.Sayi(AQry: TRadQuery): Integer;
begin
  Result := AQry.Setting.EventHandlers.Count;
end;

function TRadEventHandlerTests.Atla: Boolean;
begin
  Result := FCn = nil;
  if Result then
    Assert.Pass('PostgreSQL parolası yok: atlandı');
end;

function TRadEventHandlerTests.NewHandler(AEvents: TRadDSEventKinds;
  AOnEvent: TRadDSNotifyEvent): TRadEventHandler;
begin
  Result := TRadEventHandler.Create(FOwner);
  Result.Events := AEvents;
  Result.OnEvent := AOnEvent;
end;

function TRadEventHandlerTests.CanliSorgu(const ASQL: string): TRadQuery;
begin
  Result := TRadQuery.Create(FOwner);
  Result.Connection := FCn;
  Result.SQL.Text := ASQL;
end;

function TRadEventHandlerTests.Yukle(const ADfm: string): TComponent;
var
  LText: TStringStream;
  LBin: TMemoryStream;
begin
  Result := TComponent.Create(nil);
  try
    LText := TStringStream.Create(ADfm, TEncoding.UTF8);
    try
      LBin := TMemoryStream.Create;
      try
        ObjectTextToBinary(LText, LBin);
        LBin.Position := 0;
        LBin.ReadComponent(Result);
      finally
        LBin.Free;
      end;
    finally
      LText.Free;
    end;
  except
    Result.Free;
    raise;
  end;
end;

procedure TRadEventHandlerTests.OnKaydet(const AEvent: TRadDSEventKind; ADataSet: TDataSet;
  const AArgs: TArray<TValue>);
begin
  case AEvent of
    evBeforeScroll: FLog := FLog + 'B';
    evAfterScroll:  FLog := FLog + 'A';
  else
    FLog := FLog + '?';
  end;
end;

procedure TRadEventHandlerTests.OnH1(const AEvent: TRadDSEventKind; ADataSet: TDataSet;
  const AArgs: TArray<TValue>);
begin
  FLog := FLog + '1';
end;

procedure TRadEventHandlerTests.OnKill(const AEvent: TRadDSEventKind; ADataSet: TDataSet;
  const AArgs: TArray<TValue>);
begin
  FLog := FLog + 'K';
  FreeAndNil(FVictim);
end;

procedure TRadEventHandlerTests.OnH2(const AEvent: TRadDSEventKind; ADataSet: TDataSet;
  const AArgs: TArray<TValue>);
begin
  FLog := FLog + '2';
end;

procedure TRadEventHandlerTests.OnH3(const AEvent: TRadDSEventKind; ADataSet: TDataSet;
  const AArgs: TArray<TValue>);
begin
  FLog := FLog + '3';
end;

procedure TRadEventHandlerTests.OnGlobal(const AEvent: TRadDSEventKind; ADataSet: TDataSet;
  const AArgs: TArray<TValue>);
begin
  if AEvent = evAfterScroll then
    FLog := FLog + 'G';
end;

{ ── Bağlantısız ─────────────────────────────────────────────────────────────── }

procedure TRadEventHandlerTests.Query_Atayinca_ListeyeEklenir;
begin
  FEvh.Query := FQry;
  Assert.AreEqual(1, Sayi(FQry));
  Assert.AreSame(FEvh, FQry.Setting.EventHandlers[0].Handler);
  Assert.AreEqual(0, FQry.Setting.EventHandlers.IndexOfHandler(FEvh));
end;

procedure TRadEventHandlerTests.Query_IkiKezAtayinca_TekOge;
begin
  FEvh.Query := FQry;
  FEvh.Query := nil;
  FEvh.Query := FQry;
  FQry.Setting.EventHandlers.AddHandler(FEvh);
  Assert.AreEqual(1, Sayi(FQry));
end;

procedure TRadEventHandlerTests.Query_ElleEklenmisken_CiftOlmaz;
begin
  FQry.Setting.EventHandlers.Add.Handler := FEvh;
  FEvh.Query := FQry;
  Assert.AreEqual(1, Sayi(FQry));
end;

procedure TRadEventHandlerTests.ElleIkinciAtama_EArgumentException;
begin
  FQry.Setting.EventHandlers.Add.Handler := FEvh;
  Assert.WillRaise(
    procedure
    begin
      FQry.Setting.EventHandlers.Add.Handler := FEvh;
    end, EArgumentException);
end;

procedure TRadEventHandlerTests.Query_Degisince_EskiSorgudanCikar;
var
  LDiger: TRadQuery;
begin
  LDiger := TRadQuery.Create(FOwner);
  FEvh.Query := FQry;
  FEvh.Query := LDiger;
  Assert.AreEqual(0, Sayi(FQry));
  Assert.AreEqual(1, Sayi(LDiger));
end;

procedure TRadEventHandlerTests.Query_Nil_ListedenCikar;
begin
  FEvh.Query := FQry;
  FEvh.Query := nil;
  Assert.AreEqual(0, Sayi(FQry));
  Assert.IsNull(FEvh.Query);
end;

procedure TRadEventHandlerTests.HandlerFree_QueryIleEklenen_Silinir;
begin
  FEvh.Query := FQry;
  FreeAndNil(FEvh);
  Assert.AreEqual(0, Sayi(FQry));
end;

procedure TRadEventHandlerTests.HandlerFree_ElleEklenen_Silinir;
begin
  FQry.Setting.EventHandlers.Add.Handler := FEvh;
  FreeAndNil(FEvh);
  Assert.AreEqual(0, Sayi(FQry));
end;

procedure TRadEventHandlerTests.QueryOnceFree_HandlerQueryNil_SonraHandlerFree_AVYok;
begin
  FEvh.Query := FQry;
  FreeAndNil(FQry);
  Assert.IsNull(FEvh.Query);
  FreeAndNil(FEvh);
  Assert.Pass;
end;

procedure TRadEventHandlerTests.SahipFree_HandlerOnceOlusturulmus_AVYok;
var
  LSahip: TComponent;
  LEvh: TRadEventHandler;
begin
  LSahip := TComponent.Create(nil);
  try
    LEvh := TRadEventHandler.Create(LSahip);
    LEvh.Query := TRadQuery.Create(LSahip);
  finally
    LSahip.Free;
  end;
  Assert.Pass;
end;

procedure TRadEventHandlerTests.SahipFree_QueryOnceOlusturulmus_AVYok;
var
  LSahip: TComponent;
  LQry: TRadQuery;
begin
  LSahip := TComponent.Create(nil);
  try
    LQry := TRadQuery.Create(LSahip);
    TRadEventHandler.Create(LSahip).Query := LQry;
    LQry.Setting.EventHandlers.Add.Handler := TRadEventHandler.Create(LSahip);
  finally
    LSahip.Free;
  end;
  Assert.Pass;
end;

procedure TRadEventHandlerTests.Tasarimda_Eklenmez;
begin
  TComponentAccess(FEvh).SetDesigning(True, False);
  FEvh.Query := FQry;
  Assert.AreEqual(0, Sayi(FQry), 'IDE''de karşı sorgunun DFM''sine öğe yazılmamalı');
  Assert.AreSame(FQry, FEvh.Query);
end;

const
  CDfmHandlerSonra =
    'object Root: TComponent'#13#10 +
    '  object Q: TRadQuery'#13#10 +
    '  end'#13#10 +
    '  object H: TRadEventHandler'#13#10 +
    '    Query = Q'#13#10 +
    '  end'#13#10 +
    'end';

  CDfmHandlerOnce =
    'object Root: TComponent'#13#10 +
    '  object H: TRadEventHandler'#13#10 +
    '    Query = Q'#13#10 +
    '  end'#13#10 +
    '  object Q: TRadQuery'#13#10 +
    '  end'#13#10 +
    'end';

  CDfmOgeVeQuery =
    'object Root: TComponent'#13#10 +
    '  object H: TRadEventHandler'#13#10 +
    '    Query = Q'#13#10 +
    '  end'#13#10 +
    '  object Q: TRadQuery'#13#10 +
    '    Setting.EventHandlers = <'#13#10 +
    '      item'#13#10 +
    '        Handler = H'#13#10 +
    '      end>'#13#10 +
    '  end'#13#10 +
    'end';

  CDfmCiftOge =
    'object Root: TComponent'#13#10 +
    '  object H: TRadEventHandler'#13#10 +
    '  end'#13#10 +
    '  object Q: TRadQuery'#13#10 +
    '    Setting.EventHandlers = <'#13#10 +
    '      item'#13#10 +
    '        Handler = H'#13#10 +
    '      end'#13#10 +
    '      item'#13#10 +
    '        Handler = H'#13#10 +
    '      end>'#13#10 +
    '  end'#13#10 +
    'end';

procedure TRadEventHandlerTests.Dfm_HandlerSonra_LoadedEkler;
var
  LRoot: TComponent;
  LQ: TRadQuery;
begin
  LRoot := Yukle(CDfmHandlerSonra);
  try
    LQ := LRoot.FindComponent('Q') as TRadQuery;
    Assert.AreEqual(1, Sayi(LQ));
    Assert.AreSame(LRoot.FindComponent('H'), LQ.Setting.EventHandlers[0].Handler);
  finally
    LRoot.Free;
  end;
end;

procedure TRadEventHandlerTests.Dfm_HandlerOnce_IleriReferans_LoadedEkler;
var
  LRoot: TComponent;
begin
  LRoot := Yukle(CDfmHandlerOnce);
  try
    Assert.AreEqual(1, Sayi(LRoot.FindComponent('Q') as TRadQuery));
  finally
    LRoot.Free;
  end;
end;

procedure TRadEventHandlerTests.Dfm_OgeVeQueryBirlikte_TekOge;
var
  LRoot: TComponent;
begin
  LRoot := Yukle(CDfmOgeVeQuery);
  try
    Assert.AreEqual(1, Sayi(LRoot.FindComponent('Q') as TRadQuery));
  finally
    LRoot.Free;
  end;
end;

procedure TRadEventHandlerTests.Dfm_EskiCiftOge_YuklemeBozulmaz;
var
  LRoot: TComponent;
begin
  LRoot := Yukle(CDfmCiftOge);
  try
    Assert.AreEqual(2, Sayi(LRoot.FindComponent('Q') as TRadQuery), 'eski DFM olduğu gibi yüklenmeli');
  finally
    LRoot.Free;
  end;
end;

{ ── Canlı (PostgreSQL) ──────────────────────────────────────────────────────── }

procedure TRadEventHandlerTests.Canli_Scroll_Next_OnceBeforeSonraAfter;
var
  LQ: TRadQuery;
begin
  if Atla then Exit;
  LQ := CanliSorgu('select generate_series(1, 3) as n');
  NewHandler([evBeforeScroll, evAfterScroll], OnKaydet).Query := LQ;
  LQ.Open;
  FLog := '';
  LQ.Next;
  Assert.AreEqual('BA', FLog);
end;

procedure TRadEventHandlerTests.Canli_Scroll_EventsteYoksa_Cagrilmaz;
var
  LQ: TRadQuery;
begin
  if Atla then Exit;
  LQ := CanliSorgu('select generate_series(1, 3) as n');
  NewHandler([evAfterPost], OnKaydet).Query := LQ;
  LQ.Open;
  LQ.Next;
  Assert.AreEqual('', FLog);
end;

procedure TRadEventHandlerTests.Canli_Scroll_GlobalEventeGider;
var
  LQ: TRadQuery;
begin
  if Atla then Exit;
  LQ := CanliSorgu('select generate_series(1, 3) as n');
  LQ.Open;
  FCn.GlobalEvent := OnGlobal;
  LQ.Next;
  Assert.AreEqual('G', FLog);
end;

procedure TRadEventHandlerTests.Canli_OnEventIcindeSonrakiHandlerFree_O_Cagrilmaz;
var
  LQ: TRadQuery;
begin
  if Atla then Exit;
  LQ := CanliSorgu('select generate_series(1, 3) as n');
  LQ.Open;
  NewHandler([evAfterScroll], OnKill).Query := LQ;
  FVictim := NewHandler([evAfterScroll], OnH2);
  FVictim.Query := LQ;
  NewHandler([evAfterScroll], OnH3).Query := LQ;
  LQ.Next;
  Assert.AreEqual('K3', FLog, 'free edilen handler çağrılmamalı');
  Assert.AreEqual(2, Sayi(LQ));
end;

procedure TRadEventHandlerTests.Canli_OnEventIcindeOncekiHandlerFree_Sonraki_Atlanmaz;
var
  LQ: TRadQuery;
begin
  if Atla then Exit;
  LQ := CanliSorgu('select generate_series(1, 3) as n');
  LQ.Open;
  FVictim := NewHandler([evAfterScroll], OnH1);
  FVictim.Query := LQ;
  NewHandler([evAfterScroll], OnKill).Query := LQ;
  NewHandler([evAfterScroll], OnH3).Query := LQ;
  LQ.Next;
  Assert.AreEqual('1K3', FLog, 'liste kısalınca sonraki handler atlanmamalı');
  Assert.AreEqual(2, Sayi(LQ));
end;

procedure TRadEventHandlerTests.Canli_EskiCiftOge_TekKezCagrilir;
var
  LRoot: TComponent;
  LQ: TRadQuery;
  LH: TRadEventHandler;
begin
  if Atla then Exit;
  LRoot := Yukle(CDfmCiftOge);
  try
    LQ := LRoot.FindComponent('Q') as TRadQuery;
    LH := LRoot.FindComponent('H') as TRadEventHandler;
    LH.Events := [evAfterScroll];
    LH.OnEvent := OnKaydet;
    LQ.Connection := FCn;
    LQ.SQL.Text := 'select generate_series(1, 3) as n';
    LQ.Open;
    FLog := '';
    LQ.Next;
    Assert.AreEqual('A', FLog);
  finally
    LRoot.Free;
  end;
end;

initialization
  RegisterClasses([TRadQuery, TRadEventHandler]);

end.
