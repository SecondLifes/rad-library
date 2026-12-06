unit rad.desktop.menutree.Tests;

{ TRadDeskMenuTree (rad.desktop üzerinden): menünün ağaca aktarımı, süzme, çalıştırma, öğe silinmesi.
  Yalnız giriş birimi kullanılır; bir takma ad eksikse bu birim derlenmez (single-entry-facade). }

interface

uses
  System.Classes,
  System.Types,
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
    FView: TRADDesktopView;
    FCmds: TRADCommands;
    FYasak: string;
    procedure Tikla(Sender: TObject);
    procedure Izin(Sender: TObject; const AId: string; var AAllowed: Boolean);
    procedure MasaustuKur;
    function Cocuklar(AParent: TcxTreeListNode): string;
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
    [Test]
    procedure Masaustu_IlkKokDugumKonumSirasiyla;
    [Test]
    procedure Masaustu_YetkisizKisayolVeBosGrupGorunmez;
    [Test]
    procedure Masaustu_CalistirKisayoluCalistirir;
    [Test]
    procedure Masaustu_DuzenDegisinceAgacYenilenir;
    [Test]
    procedure Masaustu_GorunumSilininceKokKalkar;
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

procedure TMenuTreeTests.Izin(Sender: TObject; const AId: string; var AAllowed: Boolean);
begin
  AAllowed := AId <> FYasak;
end;

function TMenuTreeTests.Kokler: string;
begin
  Result := Cocuklar(FTree.Root);
end;

function TMenuTreeTests.Cocuklar(AParent: TcxTreeListNode): string;
var
  LNode: TcxTreeListNode;
begin
  Result := '';
  LNode := AParent.getFirstChild;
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
  FYasak := '';
  FView := nil;
  FCmds := nil;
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

procedure TMenuTreeTests.MasaustuKur;
var
  G: TRadDeskGroup;
begin
  FAgac.ItemOf(Bul('Kasa Kartı')).Name := 'miKasa';
  FAgac.ItemOf(Bul('Yurt İçi Satış Faturası')).Name := 'miFatura';
  FCmds := TRADCommands.Create(FForm);
  FCmds.Sources.Add.Menu := FMenu;
  FCmds.OnAllow := Izin;
  FView := TRADDesktopView.Create(FForm);
  FView.Parent := FForm;
  FView.Commands := FCmds;
  // Ağaçta sıra ekrandaki yerdir (satır, sonra sütun), düzendeki sıra değil.
  G := FView.Layout.AddGroup('Araçlar', gsFolder);
  G.Row := 3;
  G.Items.Add(TRadDeskItem.Create(dkWidget, 'clock'));
  G := FView.Layout.AddGroup('Hızlı', gsBox);
  G.Col := 8;
  G.Items.Add(TRadDeskItem.Create(dkShortcut, 'menu:miKasa'));
  FView.AddLooseShortcuts(['menu:miFatura'], Point(0, 0));
  FAgac.MasaustuBasligi := 'ERP Plus';
  FAgac.Masaustu := FView;
end;

procedure TMenuTreeTests.Masaustu_IlkKokDugumKonumSirasiyla;
begin
  MasaustuKur;
  Assert.AreEqual('ERP Plus,Finans,Genel', Kokler);
  // Tek başına kısayol doğrudan kökte, kutu klasör olur; yalnız widget'lı klasör görünmez.
  Assert.AreEqual('Yurt İçi Satış Faturası,Hızlı', Cocuklar(Bul('ERP Plus')));
  Assert.AreEqual('Kasa Kartı', Cocuklar(Bul('Hızlı')));
  Assert.IsTrue(Bul('ERP Plus').Expanded, 'ilk kurulumda kök açık');
end;

procedure TMenuTreeTests.Masaustu_YetkisizKisayolVeBosGrupGorunmez;
begin
  MasaustuKur;
  FYasak := 'menu:miKasa';
  FAgac.Doldur;
  Assert.AreEqual('Yurt İçi Satış Faturası', Cocuklar(Bul('ERP Plus')));
end;

procedure TMenuTreeTests.Masaustu_CalistirKisayoluCalistirir;
var
  LNode: TcxTreeListNode;
begin
  MasaustuKur;
  LNode := Bul('ERP Plus').getFirstChild;
  Assert.IsNull(FAgac.ItemOf(LNode), 'masaüstü düğümü menü öğesi değildir');
  Assert.IsFalse(FAgac.CanDrag(LNode), 'masaüstü düğümü masaüstüne yeniden sürüklenmez');
  Assert.IsTrue(FAgac.Calistir(LNode));
  Assert.AreEqual(1, FTik);
  Assert.IsFalse(FAgac.Calistir(Bul('ERP Plus')), 'kök çalışmaz');
end;

procedure TMenuTreeTests.Masaustu_DuzenDegisinceAgacYenilenir;
begin
  MasaustuKur;
  FView.AddLooseShortcuts(['menu:miKasa'], Point(0, 10));
  // Yenileme sıraya alınır: bırakma anında ağaç sürüklemenin kaynağı olabilir.
  Assert.AreEqual('Yurt İçi Satış Faturası,Hızlı', Cocuklar(Bul('ERP Plus')));
  CheckSynchronize;
  Assert.AreEqual('Yurt İçi Satış Faturası,Hızlı,Kasa Kartı', Cocuklar(Bul('ERP Plus')));
end;

procedure TMenuTreeTests.Masaustu_GorunumSilininceKokKalkar;
begin
  MasaustuKur;
  FreeAndNil(FView);
  Assert.IsNull(FAgac.Masaustu);
  CheckSynchronize;
  Assert.AreEqual('Finans,Genel', Kokler);
end;

initialization
  TDUnitX.RegisterTestFixture(TMenuTreeTests);

end.
