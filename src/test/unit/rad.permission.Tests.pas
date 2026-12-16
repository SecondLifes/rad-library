unit rad.permission.Tests;

{ IPermission core API. IsExists, Get and Add(False) passed the UTF-16 name to mORMot's untyped
  FindHashed, so a granted permission was never found and never removed. }

interface

uses
  DUnitX.TestFramework,
  rad.permission;

type
  [TestFixture]
  TRadPermissionTests = class
  public
    [Test]
    procedure IsExists_GrantedName_ReturnsTrue;
    [Test]
    procedure IsExists_DifferentCase_ReturnsTrue;
    [Test]
    procedure IsExists_TurkishName_ReturnsTrue;
    [Test]
    procedure IsExists_MissingName_ReturnsFalse;
    [Test]
    procedure Get_GrantedName_IgnoresDefault;
    [Test]
    procedure Add_False_RemovesGrant;
    [Test]
    procedure FromJson_LoadedNames_AreFound;
  end;

implementation

const
  CName = 'Fatura.Sil';
  CTurkishName = 'Müşteri.Ekle';

procedure TRadPermissionTests.IsExists_GrantedName_ReturnsTrue;
var
  LPerm: IPermission;
begin
  LPerm := TRadPermissions.New;
  LPerm.Add(CName, True);
  Assert.IsTrue(LPerm.IsExists(CName));
end;

procedure TRadPermissionTests.IsExists_DifferentCase_ReturnsTrue;
var
  LPerm: IPermission;
begin
  LPerm := TRadPermissions.New;
  LPerm.Add(CName, True);
  Assert.IsTrue(LPerm.IsExists('fatura.sil'));
end;

procedure TRadPermissionTests.IsExists_TurkishName_ReturnsTrue;
var
  LPerm: IPermission;
begin
  LPerm := TRadPermissions.New;
  LPerm.Add(CTurkishName, True);
  Assert.IsTrue(LPerm.IsExists(CTurkishName));
end;

procedure TRadPermissionTests.IsExists_MissingName_ReturnsFalse;
var
  LPerm: IPermission;
begin
  LPerm := TRadPermissions.New;
  LPerm.Add(CName, True);
  Assert.IsFalse(LPerm.IsExists('Fatura.Ekle'));
end;

procedure TRadPermissionTests.Get_GrantedName_IgnoresDefault;
var
  LPerm: IPermission;
begin
  LPerm := TRadPermissions.New;
  LPerm.Add(CName, True);
  Assert.IsTrue(LPerm.Get(CName, False));
  Assert.IsFalse(LPerm.Get('Fatura.Ekle', False));
end;

procedure TRadPermissionTests.Add_False_RemovesGrant;
var
  LPerm: IPermission;
begin
  LPerm := TRadPermissions.New;
  LPerm.Add(CName, True);
  LPerm.Add(CName, False);
  Assert.IsFalse(LPerm.IsExists(CName));
  Assert.AreEqual('[]', string(LPerm.ToJson));
end;

procedure TRadPermissionTests.FromJson_LoadedNames_AreFound;
var
  LPerm: IPermission;
begin
  LPerm := TRadPermissions.New('["Fatura.Sil","Stok.Gor"]');
  Assert.IsTrue(LPerm.IsExists('Stok.Gor'));
  Assert.IsFalse(LPerm.AddOrGet('Yeni', False));
end;

initialization
  TDUnitX.RegisterTestFixture(TRadPermissionTests);

end.
