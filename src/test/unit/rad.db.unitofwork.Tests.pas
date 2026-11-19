unit rad.db.unitofwork.Tests;

(* TRadUnitOfWork işlem sınırı: kendi başlattığı işlemi bitirir, açık bir işleme savepoint ile katılır ve o işlemi
  bitirmez. Gerçek PostgreSQL'e karşı çalışır; geçici tablo (temp) kullanır, hiçbir tabloya kalıcı yazmaz.

  Bağlantı ortam değişkenleriyle verilir (parola repoya yazılmaz):
    RAD_TEST_PGPWD   (zorunlu; yoksa testler "atlandı" diye geçer)
    RAD_TEST_PGHOST  (varsayılan 127.0.0.1), RAD_TEST_PGPORT (5432), RAD_TEST_PGUSER (postgres),
    RAD_TEST_PGDB    (postgres) *)

interface

uses
  DUnitX.TestFramework,
  System.SysUtils, Uni, PostgreSQLUniProvider,
  rad.db;

type
  [TestFixture]
  TRadUnitOfWorkTests = class
  strict private
    FCn: TRadConnection;
    FUow: TRadUnitOfWork;
    function Atla: Boolean;
    function Sayi: Integer;
    function IslemAcik: Boolean;
    procedure Ekle(N: Integer);
  public
    [SetupFixture] procedure SetupFixture;
    [TearDownFixture] procedure TearDownFixture;
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;

    [Test] procedure Commit_KendiIsleminde_YazarVeBitirir;
    [Test] procedure Commit_DisIslemVarken_DisIslemAcikKalir;
    [Test] procedure Commit_DisIslemdeHata_YalnizKendiIsiGeriAlinir;
    [Test] procedure Rollback_DisIslemeDokunmaz;
    [Test] procedure Run_KendiIsleminde_CommitEder;
    [Test] procedure Run_KendiIslemindeHata_GeriAlir;
    [Test] procedure Run_DisIslemVarken_DisIslemAcikKalir;
    [Test] procedure Run_DisIslemdeHata_YalnizKendiIsiGeriAlinir;
    [Test] procedure Run_IcIce_IkisiDeYazar;
    [Test] procedure Run_BaglantiYoksa_Hata;
  end;

implementation

function Ortam(const AAd, AVarsayilan: string): string;
begin
  Result := GetEnvironmentVariable(AAd);
  if Result = '' then
    Result := AVarsayilan;
end;

{ TRadUnitOfWorkTests }

procedure TRadUnitOfWorkTests.SetupFixture;
begin
  if GetEnvironmentVariable('RAD_TEST_PGPWD') = '' then
    Exit;
  FCn := TRadConnection.Create(nil);
  FCn.ProviderName := 'PostgreSQL';
  FCn.Server := Ortam('RAD_TEST_PGHOST', '127.0.0.1');
  FCn.Port := StrToInt(Ortam('RAD_TEST_PGPORT', '5432'));
  FCn.Username := Ortam('RAD_TEST_PGUSER', 'postgres');
  FCn.Password := GetEnvironmentVariable('RAD_TEST_PGPWD');
  FCn.Database := Ortam('RAD_TEST_PGDB', 'postgres');
  FCn.LoginPrompt := False;
  FCn.Connect;
  FCn.ExecSQL('create temp table uow_t (n int not null)');
end;

procedure TRadUnitOfWorkTests.TearDownFixture;
begin
  FreeAndNil(FCn);
end;

procedure TRadUnitOfWorkTests.Setup;
begin
  if FCn = nil then
    Exit;
  FCn.ExecSQL('delete from uow_t');
  FUow := TRadUnitOfWork.Create(nil);
  FUow.Connection := FCn;
end;

procedure TRadUnitOfWorkTests.TearDown;
begin
  FreeAndNil(FUow);
  if (FCn <> nil) and IslemAcik then
    FCn.Rollback;
end;

function TRadUnitOfWorkTests.Atla: Boolean;
begin
  Result := FCn = nil;
  if Result then
    Assert.Pass('RAD_TEST_PGPWD yok: atlandı');
end;

function TRadUnitOfWorkTests.Sayi: Integer;
begin
  Result := FCn.QueryInt('select count(*) from uow_t');
end;

function TRadUnitOfWorkTests.IslemAcik: Boolean;
begin
  Result := TUniConnection(FCn).InTransaction;
end;

procedure TRadUnitOfWorkTests.Ekle(N: Integer);
begin
  FCn.ExecSQL('insert into uow_t (n) values (:n)', [N]);
end;

procedure TRadUnitOfWorkTests.Commit_KendiIsleminde_YazarVeBitirir;
begin
  if Atla then Exit;
  FUow.RegisterSQL('insert into uow_t (n) values (1)');
  Assert.IsTrue(FUow.Commit);
  Assert.IsFalse(IslemAcik, 'kendi başlattığı işlemi bitirmeli');
  Assert.AreEqual(1, Sayi);
end;

procedure TRadUnitOfWorkTests.Commit_DisIslemVarken_DisIslemAcikKalir;
begin
  if Atla then Exit;
  FCn.StartTransaction;
  FUow.RegisterSQL('insert into uow_t (n) values (1)');
  Assert.IsTrue(FUow.Commit);
  Assert.IsTrue(IslemAcik, 'dış işlemi commit etmemeli');
  FCn.Rollback;
  Assert.AreEqual(0, Sayi, 'dış işlem geri alınınca UoW''nin yazdığı da gitmeli');
end;

procedure TRadUnitOfWorkTests.Commit_DisIslemdeHata_YalnizKendiIsiGeriAlinir;
begin
  if Atla then Exit;
  FCn.StartTransaction;
  Ekle(1);
  FUow.RegisterSQL('insert into uow_t (n) values (2)');
  FUow.RegisterSQL('insert into uow_t (n) values (null)');
  Assert.WillRaiseAny(procedure begin FUow.Commit; end);
  Assert.IsTrue(IslemAcik, 'dış işlemi geri almamalı');
  Assert.AreEqual(1, Sayi, 'yalnız dış işlemin satırı kalmalı');
end;

procedure TRadUnitOfWorkTests.Rollback_DisIslemeDokunmaz;
begin
  if Atla then Exit;
  FCn.StartTransaction;
  Ekle(1);
  FUow.RegisterSQL('insert into uow_t (n) values (2)');
  FUow.Rollback;
  Assert.IsFalse(FUow.InWork);
  Assert.IsTrue(IslemAcik, 'UoW''nin başlatmadığı işlemi geri almamalı');
  Assert.AreEqual(1, Sayi);
end;

procedure TRadUnitOfWorkTests.Run_KendiIsleminde_CommitEder;
begin
  if Atla then Exit;
  FUow.Run(procedure begin Ekle(1); Ekle(2); end);
  Assert.IsFalse(IslemAcik);
  Assert.AreEqual(2, Sayi);
end;

procedure TRadUnitOfWorkTests.Run_KendiIslemindeHata_GeriAlir;
begin
  if Atla then Exit;
  Assert.WillRaise(procedure begin
    FUow.Run(procedure begin Ekle(1); raise EArgumentException.Create('test'); end);
  end, EArgumentException);
  Assert.IsFalse(IslemAcik);
  Assert.AreEqual(0, Sayi);
end;

procedure TRadUnitOfWorkTests.Run_DisIslemVarken_DisIslemAcikKalir;
begin
  if Atla then Exit;
  FCn.StartTransaction;
  FUow.Run(procedure begin Ekle(1); end);
  Assert.IsTrue(IslemAcik);
  FCn.Rollback;
  Assert.AreEqual(0, Sayi);
end;

procedure TRadUnitOfWorkTests.Run_DisIslemdeHata_YalnizKendiIsiGeriAlinir;
begin
  if Atla then Exit;
  FCn.StartTransaction;
  Ekle(1);
  Assert.WillRaise(procedure begin
    FUow.Run(procedure begin Ekle(2); raise EArgumentException.Create('test'); end);
  end, EArgumentException);
  Assert.IsTrue(IslemAcik);
  Assert.AreEqual(1, Sayi);
end;

procedure TRadUnitOfWorkTests.Run_IcIce_IkisiDeYazar;
begin
  if Atla then Exit;
  FUow.Run(procedure begin
    Ekle(1);
    FUow.Run(procedure begin Ekle(2); end);
  end);
  Assert.IsFalse(IslemAcik);
  Assert.AreEqual(2, Sayi);
end;

procedure TRadUnitOfWorkTests.Run_BaglantiYoksa_Hata;
var
  LUow: TRadUnitOfWork;
begin
  LUow := TRadUnitOfWork.Create(nil);
  try
    Assert.WillRaiseAny(procedure begin LUow.Run(procedure begin end); end);
  finally
    LUow.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TRadUnitOfWorkTests);

end.
