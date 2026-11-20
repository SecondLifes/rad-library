unit rad.desktop.menutree.Tests;

{ TRadDeskMenuTree (rad.desktop üzerinden): menünün ağaca aktarımı, süzme, çalıştırma, öğe silinmesi.
  Yalnız giriş birimi kullanılır; bir takma ad eksikse bu birim derlenmez (single-entry-facade). }

interface

uses
  System.Classes,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Menus,
  cxTL,
  DUnitX.TestFramework,
  rad.desktop;

type
  [TestFixture]
  TMenuTreeTests = class
  private
    FForm: TForm;
    FTree: TcxTreeList;
    FMenu: TMainMenu;
    FAgac: TRadDeskMenuTree;
    FTik: Integer;
    procedure Tikla(Sender: TObject);
    function Ekle(AParent: TMenuItem; const ACaption: string; ATiklanir: Boolean = True): TMenuItem;
    function Bul(const ACaption: string): TcxTreeListNode;
    function Kokler: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure Doldur_GizliAyiracVeBosGrupAtlanir;
    [Test]
    procedure Doldur_IlkSeferdeKokGruplarAcik;
    [Test]
    procedure Suz_BasHarfVeTurkceHarf;
    [Test]
    procedure Suz_GrupAdiYapraklariTutar;
    [Test]
    procedure Suz_BosMetinAcikGruplariGeriGetirir;
    [Test]
    procedure Calistir_PasifVeGrupCalismaz;
    [Test]
    procedure MenuOgesiSilinince_DugumSilinir;
    [Test]
    procedure Doldur_AcikGruplariKorur;
    [Test]
    procedure Doldur_SuzmeSurer;
    [Test]
    procedure Surukle_YalnizAdliKomutDugumu;
    [Test]
    procedure Coz_SuruklemeAyariniGeriVerir;
    [Test]
    procedure Doldur_SiraliSutundaBileMenuSirasi;
  end;

implementation

uses
  System.SysUtils,
  dxCore;

{ TMenuTreeTests }

procedure TMenuTreeTests.Tikla(Sender: TObject);
begin
  Inc(FTik);
end;

function TMenuTreeTests.Ekle(AParent: TMenuItem; const ACaption: string; ATiklanir: Boolean): TMenuItem;
begin
  Result := TMenuItem.Create(FMenu);
  Result.Caption := ACaption;
  if ATiklanir then
    Result.OnClick := Tikla;
  AParent.Add(Result);
end;

function TMenuTreeTests.Bul(const ACaption: string): TcxTreeListNode;
begin
  Result := FTree.Root.getFirstChild;
  while Assigned(Result) and (Result.Texts[0] <> ACaption) do
    Result := Result.GetNext;
end;

function TMenuTreeTests.Kokler: string;
var
  LNode: TcxTreeListNode;
begin
  Result := '';
  LNode := FTree.Root.getFirstChild;
  while Assigned(LNode) do
  begin
    if Result <> '' then
      Result := Result + ',';
    Result := Result + LNode.Texts[0];
    LNode := LNode.getNextSibling;
  end;
end;

procedure TMenuTreeTests.Setup;
var
  LFinans, LTanim, LBos, LGenel: TMenuItem;
begin
  FTik := 0;
  FForm := TForm.CreateNew(nil);
  FTree := TcxTreeList.Create(FForm);
  FTree.Parent := FForm;
  FMenu := TMainMenu.Create(FForm);
  LFinans := Ekle(FMenu.Items, '&Finans', False);
  LTanim := Ekle(LFinans, 'Tanımlar', False);
  Ekle(LTanim, 'Kasa Kartı');
  Ekle(LTanim, 'Cari Kartı');
  Ekle(LFinans, '-', False);
  Ekle(LFinans, 'Yurt İçi Satış Faturası');
  Ekle(LFinans, 'Gizli').Visible := False;
  LBos := Ekle(FMenu.Items, 'Boş', False);
  Ekle(LBos, 'Gizli 2').Visible := False;
  Ekle(FMenu.Items, 'Etiket', False);
  LGenel := Ekle(FMenu.Items, 'Genel', False);
  Ekle(LGenel, 'Ayarlar').Enabled := False;
  FAgac := TRadDesktop.MenuAgaci(FTree, FMenu, nil, FForm);
  FAgac.Doldur;
end;

procedure TMenuTreeTests.Surukle_YalnizAdliKomutDugumu;
var
  LDrag: TRADCommandDragObject;
begin
  Assert.IsTrue(FTree.DragMode = dmAutomatic, 'Bagla ağacı sürüklenebilir yapar');
  Bul('Kasa Kartı').Focused := True;
  Assert.IsFalse(FAgac.CanDrag(Bul('Kasa Kartı')), 'adı olmayan öğe kimlik alamaz');
  FAgac.ItemOf(Bul('Kasa Kartı')).Name := 'miKasa';
  Assert.IsTrue(FAgac.CanDrag(Bul('Kasa Kartı')));
  Assert.IsFalse(FAgac.CanDrag(Bul('Tanımlar')), 'grup sürüklenmez');
  Assert.IsFalse(FAgac.CanDrag(nil));
  Assert.IsNull(FAgac.DragObjectOf(Bul('Tanımlar')));
  LDrag := FAgac.DragObjectOf(Bul('Kasa Kartı'));
  try
    Assert.IsNotNull(LDrag);
    Assert.AreSame(FAgac.ItemOf(Bul('Kasa Kartı')), LDrag.Item);
    Assert.AreSame(FTree, LDrag.Control, 'kaynak ağaç: masaüstü ağacın kendi düğüm taşımasıyla karışmaz');
  finally
    LDrag.Free;
  end;
end;

procedure TMenuTreeTests.Coz_SuruklemeAyariniGeriVerir;
begin
  FAgac.Coz;
  Assert.IsTrue(FTree.DragMode = dmManual);
  Assert.IsFalse(Assigned(FTree.OnStartDrag));
  Assert.IsFalse(Assigned(FTree.OnBeginDragNode));
end;

procedure TMenuTreeTests.TearDown;
begin
  FreeAndNil(FForm);
end;

procedure TMenuTreeTests.Doldur_GizliAyiracVeBosGrupAtlanir;
begin
  Assert.AreEqual('Finans,Genel', Kokler);
  Assert.IsNull(Bul('Gizli'));
  Assert.IsNull(Bul('-'));
  Assert.IsNull(Bul('Etiket'));
  Assert.AreEqual(2, Bul('Finans').Count, 'Tanımlar ve fatura; ayraç ve gizli yok');
  Assert.IsFalse(Bul('Ayarlar').Enabled, 'pasif öğe pasif düğüm');
end;

procedure TMenuTreeTests.Doldur_IlkSeferdeKokGruplarAcik;
begin
  Assert.IsTrue(Bul('Finans').Expanded);
  Assert.IsFalse(Bul('Tanımlar').Expanded);
end;

procedure TMenuTreeTests.Suz_BasHarfVeTurkceHarf;
begin
  FAgac.Suz('YISF');
  Assert.IsTrue(Bul('Yurt İçi Satış Faturası').Visible);
  Assert.IsFalse(Bul('Kasa Kartı').Visible);
  Assert.IsFalse(Bul('Tanımlar').Visible, 'eşleşen yaprağı kalmayan grup gizlenir');
  Assert.IsFalse(Bul('Genel').Visible);
  FAgac.Suz('satis');
  Assert.IsTrue(Bul('Yurt İçi Satış Faturası').Visible);
end;

procedure TMenuTreeTests.Suz_GrupAdiYapraklariTutar;
begin
  FAgac.Suz('tanımlar');
  Assert.IsTrue(Bul('Kasa Kartı').Visible);
  Assert.IsTrue(Bul('Cari Kartı').Visible);
  Assert.IsTrue(Bul('Tanımlar').Expanded, 'eşleşenin grubu açılır');
  Assert.IsFalse(Bul('Yurt İçi Satış Faturası').Visible);
end;

procedure TMenuTreeTests.Suz_BosMetinAcikGruplariGeriGetirir;
begin
  FAgac.Suz('kasa');
  Assert.IsTrue(Bul('Tanımlar').Expanded);
  FAgac.Suz('  ');
  Assert.AreEqual('', FAgac.Filter);
  Assert.IsTrue(Bul('Genel').Visible);
  Assert.IsTrue(Bul('Cari Kartı').Visible);
  Assert.IsFalse(Bul('Tanımlar').Expanded, 'süzmeden önce kapalıydı');
  Assert.IsTrue(Bul('Finans').Expanded);
end;

procedure TMenuTreeTests.Calistir_PasifVeGrupCalismaz;
begin
  Assert.IsTrue(FAgac.Calistir(Bul('Kasa Kartı')));
  Assert.AreEqual(1, FTik);
  Assert.IsFalse(FAgac.Calistir(Bul('Ayarlar')), 'pasif');
  Assert.IsFalse(FAgac.Calistir(Bul('Finans')), 'grup');
  Assert.IsFalse(FAgac.Calistir(nil));
  Assert.AreEqual(1, FTik);
end;

procedure TMenuTreeTests.MenuOgesiSilinince_DugumSilinir;
begin
  FAgac.ItemOf(Bul('Cari Kartı')).Free;
  Assert.IsNull(Bul('Cari Kartı'));
  Assert.IsNotNull(Bul('Kasa Kartı'));
  FAgac.Doldur;
  Assert.IsNull(Bul('Cari Kartı'));
end;

procedure TMenuTreeTests.Doldur_AcikGruplariKorur;
begin
  Bul('Tanımlar').Expanded := True;
  Bul('Genel').Expanded := False;
  Bul('Kasa Kartı').Focused := True;
  FAgac.Doldur;
  Assert.IsTrue(Bul('Tanımlar').Expanded);
  Assert.IsFalse(Bul('Genel').Expanded);
  Assert.IsTrue(Bul('Kasa Kartı').Focused, 'seçili satır yeniden kurulumdan sonra yerinde');
end;

procedure TMenuTreeTests.Doldur_SuzmeSurer;
begin
  FAgac.Suz('kasa');
  FAgac.Doldur;
  Assert.IsTrue(Bul('Kasa Kartı').Visible);
  Assert.IsFalse(Bul('Cari Kartı').Visible);
end;

procedure TMenuTreeTests.Doldur_SiraliSutundaBileMenuSirasi;
var
  LTanim: TcxTreeListNode;
begin
  // Host'un DFM'inde sütun SortOrder = soAscending olabilir (ERPPlus'ta öyleydi): ağaç yine menü sırasını
  // izlemeli. Menüde Kasa Kartı, Cari Kartı'ndan önce.
  FTree.Columns[0].SortOrder := soAscending;
  FAgac.Doldur;
  LTanim := Bul('Tanımlar');
  Assert.IsNotNull(LTanim);
  Assert.AreEqual('Kasa Kartı', LTanim.getFirstChild.Texts[0], 'menüdeki ilk öğe ilk sırada');
  Assert.AreEqual('Cari Kartı', LTanim.getFirstChild.getNextSibling.Texts[0]);
  Assert.IsFalse(FTree.OptionsBehavior.Sorting, 'kullanıcı başlıktan sıralayamaz');
end;

initialization
  TDUnitX.RegisterTestFixture(TMenuTreeTests);

end.
