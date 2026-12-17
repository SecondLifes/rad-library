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
  private
    FSilent: Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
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
    [Test]
    procedure Strict_NotLoaded_Raises;
    [Test]
    procedure Strict_MissingWithDefaultTrue_Raises;
    [Test]
    procedure Strict_MissingWithDefaultFalse_ReturnsFalse;
    [Test]
    procedure Strict_EmptyListLoaded_IsLoaded;
    [Test]
    procedure Strict_Clear_IsNotLoaded;
    [Test]
    procedure Silent_NotLoaded_ReturnsDefault;
    [Test]
    procedure Silent_MissingWithDefaultTrue_ReturnsTrue;
    [Test]
    procedure SilentError_DefaultsToFalse;
  end;

implementation

uses
  System.SysUtils;

const
  CName = 'Fatura.Sil';
  CTurkishName = 'Müşteri.Ekle';

procedure TRadPermissionTests.Setup;
begin
  FSilent := TRadPermissions.SilentError;
  TRadPermissions.SilentError := False;
end;

procedure TRadPermissionTests.TearDown;
begin
  TRadPermissions.SilentError := FSilent;
end;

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

procedure TRadPermissionTests.Strict_NotLoaded_Raises;
var
  LPerm: IPermission;
begin
  LPerm := TRadPermissions.New;
  Assert.IsFalse(LPerm.IsLoaded);
  Assert.WillRaise(procedure begin LPerm.Get(CName, False); end, ERadPermission);
  Assert.WillRaise(procedure begin LPerm.Get(CName, True); end, ERadPermission);
end;

procedure TRadPermissionTests.Strict_MissingWithDefaultTrue_Raises;
var
  LPerm: IPermission;
begin
  LPerm := TRadPermissions.New('["Stok.Gor"]');
  Assert.WillRaise(procedure begin LPerm.Get(CName, True); end, ERadPermission);
  Assert.IsTrue(LPerm.Get('Stok.Gor', True), 'a granted name is still True');
end;

procedure TRadPermissionTests.Strict_MissingWithDefaultFalse_ReturnsFalse;
var
  LPerm: IPermission;
begin
  LPerm := TRadPermissions.New('["Stok.Gor"]');
  Assert.IsFalse(LPerm.Get(CName, False));
end;

procedure TRadPermissionTests.Strict_EmptyListLoaded_IsLoaded;
var
  LPerm: IPermission;
begin
  // A user with no permissions at all: loaded, so a missing name is a plain False, not an error.
  LPerm := TRadPermissions.New;
  LPerm.FromJson('[]');
  Assert.IsTrue(LPerm.IsLoaded);
  Assert.IsFalse(LPerm.Get(CName, False));
end;

procedure TRadPermissionTests.Strict_Clear_IsNotLoaded;
var
  LPerm: IPermission;
begin
  LPerm := TRadPermissions.New('["Stok.Gor"]');
  LPerm.Clear;
  Assert.IsFalse(LPerm.IsLoaded);
  Assert.WillRaise(procedure begin LPerm.Get('Stok.Gor', False); end, ERadPermission);
end;

procedure TRadPermissionTests.Silent_NotLoaded_ReturnsDefault;
var
  LPerm: IPermission;
begin
  TRadPermissions.SilentError := True;
  LPerm := TRadPermissions.New;
  Assert.IsTrue(LPerm.Get(CName, True));
  Assert.IsFalse(LPerm.Get(CName, False));
end;

procedure TRadPermissionTests.Silent_MissingWithDefaultTrue_ReturnsTrue;
var
  LPerm: IPermission;
begin
  TRadPermissions.SilentError := True;
  LPerm := TRadPermissions.New('["Stok.Gor"]');
  Assert.IsTrue(LPerm.Get(CName, True));
  Assert.IsTrue(LPerm.Get('Stok.Gor', False));
end;

procedure TRadPermissionTests.SilentError_DefaultsToFalse;
begin
  Assert.IsFalse(FSilent, 'strict by default (user decision 2026-12-17)');
end;

initialization
  TDUnitX.RegisterTestFixture(TRadPermissionTests);

end.
