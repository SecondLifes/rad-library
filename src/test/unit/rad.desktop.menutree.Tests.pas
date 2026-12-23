unit rad.desktop.menutree.Tests;

{ TRadDeskMenuTree (rad.desktop üzerinden): menünün ağaca aktarımı, süzme, çalıştırma, öğe silinmesi.
  Yalnız giriş birimi kullanılır; bir takma ad eksikse bu birim derlenmez (single-entry-facade). }

interface

uses
  System.Classes,
  System.Types,
  System.Generics.Collections,
  System.Generics.Defaults,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Menus,
  cxTL,
  cxButtons,
  dxBreadcrumbEdit,
  DUnitX.TestFramework,
  rad.desktop,
  rad.formstate;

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
    FSayfa: TRADDesktopView;
    FStorage: TRadAppStorage;
    FRoot: string;
    FSuruklenen: TDragObject;
    procedure Tikla(Sender: TObject);
    procedure Izin(Sender: TObject; const AId: string; var AAllowed: Boolean);
    procedure MasaustuKur;
    procedure SayfaKur;
    procedure BankaliSayfaKur;
    procedure SurukleYakala(Sender: TObject; var DragObject: TDragObject);
    procedure SayfadanDisariSurukle;
    procedure Evet(Sender: TObject; const AMessage: string; var AConfirmed: Boolean);
    procedure SayfalarAcik(AAcik: Boolean);
    function Dosemeler: string;
    function Doseme(const ATarget: string): TRadDeskItem;
    function Cocuklar(AParent: TcxTreeListNode): string;
    function Ekle(AParent: TMenuItem; const ACaption: string; ATiklanir: Boolean = True): TMenuItem;
    function Bul(const ACaption: string): TcxTreeListNode;
    function Kokler: string;
    function MasaustuGrubu(const ATarget: string): TRadDeskGroup;
    function Nokta(ANode: TcxTreeListNode): TPoint;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure Doldur_GizliAyiracVeBosGrupAtlanir;
    [Test]
    procedure Doldur_IlkSeferdeHepsiKapali;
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
    [Test]
    procedure Sayfa_GrupSecilinceCocuklariGosterir;
    [Test]
    procedure Sayfa_KlasorDosemesiAgactaSecer;
    [Test]
    procedure Sayfa_YaprakUstSayfayiAcarVeSecer;
    [Test]
    procedure Sayfa_MasaustuDugumuMasaustunuGosterir;
    [Test]
    procedure Sayfa_AyarKapaliysaMasaustuKalir;
    [Test]
    procedure Sayfa_KullaniciDegisikligiKalir;
    [Test]
    procedure Sayfa_SifirlaUreteniGeriGetirir;
    [Test]
    procedure Sayfa_AyriPaneldeDeMasaustuGizlenir;
    [Test]
    procedure Sayfa_KapanistaBekleyenKayitYazilir;
    [Test]
    procedure Sayfa_YenidenKurulunceFareAltiSifirlanir;
    [Test]
    procedure Geri_UstMenuyeVeMasaustuneGider;
    [Test]
    procedure Geri_YapraktaGrubununUstune;
    [Test]
    procedure Geri_DugmeVeAgacTuslari;
    [Test]
    procedure Geri_GorunumTuslariVeFareTusu;
    [Test]
    procedure Adres_AgacIleIkiYonluEslenir;
    [Test]
    procedure Adres_DoldurYenidenKurar;
    [Test]
    procedure Gonder_AgactanBosHucreye;
    [Test]
    procedure Gonder_SayfaKisayolundan;
    [Test]
    procedure Gonder_SecilenlerinHepsi;
    [Test]
    procedure Gonder_SecimDisindakiTekGider;
    [Test]
    procedure Gonder_SecimdekiKlasorVeVarOlanAtlanir;
    [Test]
    procedure Birak_AgactanMasaustuDalina;
    [Test]
    procedure Birak_SayfaDosemesiDisariSuruklenir;
    [Test]
    procedure Birak_SecilenlerinHepsi;
  end;

implementation

uses
  Winapi.Windows,
  Winapi.Messages,
  Vcl.ExtCtrls,
  System.SysUtils,
  System.IOUtils,
  dxCore;

type
  TGorunumErisim = class(TRADDesktopView);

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
  FSuruklenen := nil;
  FView := nil;
  FCmds := nil;
  FSayfa := nil;
  FStorage := nil;
  FRoot := '';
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
  if (FRoot <> '') and TDirectory.Exists(FRoot) then
    TDirectory.Delete(FRoot, True);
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
  Bul('Finans').Expanded := True;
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
  Assert.IsFalse(Bul('ERP Plus').Expanded, 'ilk kurulumda kök de kapalı');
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

procedure TMenuTreeTests.Evet(Sender: TObject; const AMessage: string; var AConfirmed: Boolean);
begin
  AConfirmed := True;
end;

procedure TMenuTreeTests.SayfaKur;
begin
  MasaustuKur;
  FAgac.ItemOf(Bul('Finans')).Name := 'miFinans';
  FAgac.ItemOf(Bul('Tanımlar')).Name := 'miTanim';
  FAgac.ItemOf(Bul('Cari Kartı')).Name := 'miCari';
  FRoot := TPath.Combine(TPath.GetTempPath, 'radmenu_' + TGUID.NewGuid.ToString);
  FStorage := TRadAppStorage.Create(FForm);
  FStorage.Folder := FRoot;
  FStorage.User := 'ali';
  FSayfa := TRADDesktopView.Create(FForm);
  FSayfa.Parent := FForm;
  FSayfa.SetBounds(0, 0, 800, 600);
  FSayfa.Commands := FCmds;
  FSayfa.OnConfirm := Evet;
  FAgac.Sayfa := FSayfa;
end;

procedure TMenuTreeTests.SayfalarAcik(AAcik: Boolean);
var
  LAyar: TRadDeskSettings;
begin
  LAyar := FView.Layout.Settings;
  LAyar.MenuPages := AAcik;
  FView.ApplySettings(LAyar);
  CheckSynchronize;
end;

function TMenuTreeTests.Dosemeler: string;
var
  LGroups: TArray<TRadDeskGroup>;
  LGroup: TRadDeskGroup;
  LItem: TRadDeskItem;
  LInfo: TRadDeskCommandInfo;
begin
  Result := '';
  LGroups := FSayfa.Layout.Groups.ToArray;
  TArray.Sort<TRadDeskGroup>(LGroups, TComparer<TRadDeskGroup>.Construct(
    function(const A, B: TRadDeskGroup): Integer
    begin
      Result := A.Row - B.Row;
      if Result = 0 then
        Result := A.Col - B.Col;
    end));
  for LGroup in LGroups do
    for LItem in LGroup.Items do
    begin
      FSayfa.ResolveItem(LItem, LInfo);
      if Result <> '' then
        Result := Result + ',';
      Result := Result + LInfo.Caption;
    end;
end;

function TMenuTreeTests.Doseme(const ATarget: string): TRadDeskItem;
var
  LGroup: TRadDeskGroup;
  LItem: TRadDeskItem;
begin
  for LGroup in FSayfa.Layout.Groups do
    for LItem in LGroup.Items do
      if LItem.Target = ATarget then
        Exit(LItem);
  Result := nil;
end;

procedure TMenuTreeTests.Sayfa_GrupSecilinceCocuklariGosterir;
begin
  SayfaKur;
  Bul('Finans').Focused := True;
  Assert.AreEqual('miFinans', FSayfa.PageKey);
  // Ayraç ve gizli öğe ağaçta olmadığı gibi sayfada da yok; alt menü klasör döşemesidir.
  Assert.AreEqual('Tanımlar,Yurt İçi Satış Faturası', Dosemeler);
  Assert.IsTrue(Doseme('miTanim').Kind = dkPage);
  Assert.IsTrue(Doseme('menu:miFatura').Kind = dkShortcut);
  Assert.IsTrue(FSayfa.Visible, 'sayfa görünür');
  Assert.IsFalse(FView.Visible, 'aynı yerdeki masaüstü gizlenir');
end;

procedure TMenuTreeTests.Sayfa_KlasorDosemesiAgactaSecer;
begin
  SayfaKur;
  Bul('Finans').Focused := True;
  Assert.IsTrue(FSayfa.ExecuteItem(Doseme('miTanim')));
  // Sıraya alınır: döşeme, görünümün fare işleyişi bitmeden serbest kalmamalı.
  Assert.AreEqual('miFinans', FSayfa.PageKey);
  CheckSynchronize;
  Assert.IsTrue(Bul('Tanımlar').Focused, 'ağaçta o menü seçilir');
  Assert.AreEqual('miTanim', FSayfa.PageKey);
  Assert.AreEqual('Kasa Kartı,Cari Kartı', Dosemeler);
end;

procedure TMenuTreeTests.Sayfa_YaprakUstSayfayiAcarVeSecer;
var
  LSecili: TArray<TRadDeskItem>;
begin
  SayfaKur;
  Bul('Cari Kartı').Focused := True;
  Assert.AreEqual('miTanim', FSayfa.PageKey);
  LSecili := FSayfa.SelectedItems;
  Assert.AreEqual(1, Integer(Length(LSecili)));
  Assert.AreEqual('menu:miCari', LSecili[0].Target);
end;

procedure TMenuTreeTests.Sayfa_MasaustuDugumuMasaustunuGosterir;
begin
  SayfaKur;
  Bul('Finans').Focused := True;
  Bul('ERP Plus').Focused := True;
  Assert.IsTrue(FView.Visible);
  Assert.IsFalse(FSayfa.Visible);
end;

procedure TMenuTreeTests.Sayfa_AyarKapaliysaMasaustuKalir;
begin
  SayfaKur;
  Bul('Finans').Focused := True;
  SayfalarAcik(False);
  Assert.IsTrue(FView.Visible, 'ayar kapanınca açık sayfa kapanır');
  Assert.IsFalse(FSayfa.Visible);
  Bul('Tanımlar').Focused := True;
  Assert.IsTrue(FView.Visible, 'kapalıyken grup seçmek sayfa açmaz');
  Assert.IsFalse(FSayfa.Visible);
  SayfalarAcik(True);
  Assert.IsTrue(FSayfa.Visible, 'açılınca seçili grubun sayfası gelir');
  Assert.AreEqual('miTanim', FSayfa.PageKey);
end;

procedure TMenuTreeTests.Sayfa_KullaniciDegisikligiKalir;
begin
  SayfaKur;
  Bul('Finans').Focused := True;
  FSayfa.AddLooseShortcuts(['menu:miKasa'], Point(0, 20));
  Assert.IsTrue(FSayfa.RemoveItem(Doseme('menu:miFatura')));
  Bul('Tanımlar').Focused := True;
  Bul('Finans').Focused := True;
  Assert.AreEqual('Tanımlar,Kasa Kartı', Dosemeler, 'eklenen kalır, silinen menüden geri gelmez');
  Assert.IsTrue(TFile.Exists(TPath.Combine(FRoot, 'desktop\pages\miFinans\user.ali.state')),
    'kullanıcı katmanı sayfanın anahtarında');
end;

procedure TMenuTreeTests.Sayfa_SifirlaUreteniGeriGetirir;
begin
  SayfaKur;
  Bul('Finans').Focused := True;
  Assert.IsTrue(FSayfa.RemoveItem(Doseme('menu:miFatura')));
  FSayfa.DoResetLayout;
  Assert.AreEqual('Tanımlar,Yurt İçi Satış Faturası', Dosemeler);
end;

procedure TMenuTreeTests.Sayfa_AyriPaneldeDeMasaustuGizlenir;
var
  LPanel: TWinControl;
begin
  SayfaKur;
  // ERPPlus'taki hata: sayfa alClient bir panele taşınmış, masaüstü formda kalmıştı; panel masaüstünü örtüyordu.
  LPanel := TPanel.Create(FForm);
  LPanel.Parent := FForm;
  FSayfa.Parent := LPanel;
  Bul('Finans').Focused := True;
  Assert.IsFalse(FView.Visible, 'farklı Parent''taki masaüstü de gizlenir');
  Assert.IsTrue(FSayfa.Visible);
  Bul('ERP Plus').Focused := True;
  Assert.IsTrue(FView.Visible);
  Assert.IsFalse(FSayfa.Visible);
end;

procedure TMenuTreeTests.Sayfa_KapanistaBekleyenKayitYazilir;
var
  LDosya: string;
begin
  SayfaKur;
  Bul('Finans').Focused := True;
  FSayfa.AddLooseShortcuts(['menu:miKasa'], Point(0, 20));
  LDosya := TPath.Combine(FRoot, 'desktop\pages\miFinans\user.ali.state');
  Assert.IsFalse(TFile.Exists(LDosya), 'kayıt SaveDelayMs sonra yazılır');
  // Sayfa görünümü form store'unda değil: form kapanırken bekleyen kaydını kendisi yazmalı.
  FreeAndNil(FForm);
  Assert.IsTrue(TFile.Exists(LDosya), 'form kapanırken bekleyen sayfa kaydı yazılır');
end;

procedure TMenuTreeTests.Sayfa_YenidenKurulunceFareAltiSifirlanir;
var
  X, Y: Integer;
begin
  SayfaKur;
  Bul('Finans').Focused := True;
  // Fareyi bir döşemenin üstüne getir: ipucu döşemenin başlığı olur.
  Y := 0;
  while (FSayfa.Hint = '') and (Y < 300) do
  begin
    X := 0;
    while (FSayfa.Hint = '') and (X < 400) do
    begin
      FSayfa.Perform(WM_MOUSEMOVE, 0, MakeLParam(X, Y));
      Inc(X, 8);
    end;
    Inc(Y, 8);
  end;
  Assert.AreNotEqual('', FSayfa.Hint, 'fare bir döşemenin üstünde');
  // Sayfa yeniden kurulunca o döşeme serbest kalır; fare altı ona işaret ederse boyama erişim ihlali verir
  // (ERPPlus, 2026-12-07: System.@UStrEqual, Read of address FFFFFFFF).
  Bul('Tanımlar').Focused := True;
  Assert.AreEqual('', FSayfa.Hint, 'yeniden kurulunca fare altı sıfırlanır');
end;

procedure TMenuTreeTests.Geri_UstMenuyeVeMasaustuneGider;
begin
  SayfaKur;
  Bul('Tanımlar').Focused := True;
  Assert.IsTrue(FAgac.GeriVar);
  Assert.IsTrue(FAgac.Geri);
  Assert.IsTrue(Bul('Finans').Focused, 'Tanımlar''ın üstü Finans');
  Assert.AreEqual('miFinans', FSayfa.PageKey, 'sayfa da üst menünün');
  Assert.IsTrue(FAgac.Geri);
  Assert.IsTrue(Bul('ERP Plus').Focused, 'en üstte masaüstü');
  Assert.IsTrue(FView.Visible);
  Assert.IsFalse(FAgac.GeriVar);
  Assert.IsFalse(FAgac.Geri, 'masaüstünün üstü yok');
end;

procedure TMenuTreeTests.Geri_YapraktaGrubununUstune;
begin
  SayfaKur;
  // Cari Kartı masaüstünde yok: Bul ilk eşleşeni, yani masaüstündeki kısayolu bulmaz.
  Bul('Cari Kartı').Focused := True;
  Assert.IsTrue(FAgac.Geri);
  Assert.IsTrue(Bul('Finans').Focused, 'yaprağın yeri grubu: Tanımlar''ın üstü Finans');
end;

procedure TMenuTreeTests.Geri_DugmeVeAgacTuslari;
var
  LGeri: TcxButton;
  LKey: Word;
begin
  SayfaKur;
  LGeri := TcxButton.Create(FForm);
  LGeri.Parent := FForm;
  FAgac.GeriDugmesi := LGeri;
  Bul('Tanımlar').Focused := True;
  Assert.IsTrue(LGeri.Enabled);
  LGeri.Click;
  Assert.IsTrue(Bul('Finans').Focused);
  LKey := VK_LEFT;
  FTree.OnKeyDown(FTree, LKey, [ssAlt]);
  Assert.AreEqual(0, Integer(LKey), 'Alt+Sol işlendi');
  Assert.IsTrue(Bul('ERP Plus').Focused);
  Assert.IsFalse(LGeri.Enabled, 'masaüstünde geri yok');
  Bul('Tanımlar').Focused := True;
  LKey := VK_BACK;
  FTree.OnKeyDown(FTree, LKey, []);
  Assert.IsTrue(Bul('Finans').Focused, 'Backspace');
  LKey := VK_UP;
  FTree.OnKeyDown(FTree, LKey, [ssAlt]);
  Assert.IsTrue(Bul('ERP Plus').Focused, 'Alt+Yukarı');
  LKey := VK_RIGHT;
  FTree.OnKeyDown(FTree, LKey, [ssAlt]);
  Assert.AreEqual(Integer(VK_RIGHT), Integer(LKey), 'ileri yok: Alt+Sağ ağaçta kalır');
end;

const
  CAltDown = $20000000; // WM_SYSKEYDOWN lParam: bit 29, Alt basılı
  // Gerçek fare: HIWORD = FAPPCOMMAND_MOUSE ($8000) or komut; lParam Win32'de negatif olur.
  CMouseBack = $8001;
  CMouseForward = $8002;

procedure TMenuTreeTests.Geri_GorunumTuslariVeFareTusu;
begin
  SayfaKur;
  Bul('Cari Kartı').Focused := True;
  FSayfa.Perform(WM_KEYDOWN, VK_BACK, 0);
  Assert.IsTrue(Bul('Finans').Focused, 'sayfada Backspace');
  Bul('Tanımlar').Focused := True;
  FSayfa.Perform(WM_SYSKEYDOWN, VK_LEFT, CAltDown);
  Assert.IsTrue(Bul('Finans').Focused, 'sayfada Alt+Sol');
  Bul('Tanımlar').Focused := True;
  FSayfa.Perform(WM_SYSKEYDOWN, VK_UP, CAltDown);
  Assert.IsTrue(Bul('Finans').Focused, 'sayfada Alt+Yukarı');
  Assert.AreEqual(1, Integer(FSayfa.Perform(WM_APPCOMMAND, 0, MakeLParam(0, CMouseBack))), 'fare geri tuşu işlendi');
  Assert.IsTrue(Bul('ERP Plus').Focused, 'sayfada fare geri tuşu');
  Assert.AreEqual(0, Integer(FView.Perform(WM_APPCOMMAND, 0, MakeLParam(0, CMouseForward))), 'ileri tuşu işlenmez');
  Bul('Tanımlar').Focused := True;
  Assert.AreEqual(1, Integer(FTree.Perform(WM_APPCOMMAND, 0, MakeLParam(0, CMouseBack))));
  Assert.IsTrue(Bul('Finans').Focused, 'ağaçta fare geri tuşu');
  FAgac.Coz;
  Assert.AreNotEqual(Pointer(FAgac), TMethod(FTree.WindowProc).Data, 'Coz kancayı geri verir');
end;

procedure TMenuTreeTests.Adres_AgacIleIkiYonluEslenir;
var
  LAdres: TdxBreadcrumbEdit;
begin
  SayfaKur;
  LAdres := TdxBreadcrumbEdit.Create(FForm);
  LAdres.Parent := FForm;
  FAgac.Adres := LAdres;
  Assert.AreEqual('ERP Plus', LAdres.Root.Name);
  Assert.AreEqual(1, LAdres.Root.Count, 'yalnız adı olan grup: Genel adsız');
  Bul('Cari Kartı').Focused := True;
  Assert.AreEqual('miTanim', LAdres.Selected.Name, 'yaprak kendi grubunu gösterir');
  Assert.AreEqual('Tanımlar', LAdres.Selected.DisplayName);
  Assert.AreEqual('miFinans', LAdres.Selected.Parent.Name);
  LAdres.Selected := LAdres.Selected.Parent;
  Assert.IsTrue(Bul('Finans').Focused, 'adresten seçmek ağaçta seçer');
  Assert.AreEqual('miFinans', FSayfa.PageKey);
  LAdres.Selected := LAdres.Root;
  Assert.IsTrue(Bul('ERP Plus').Focused);
  Assert.IsTrue(FView.Visible);
end;

procedure TMenuTreeTests.Adres_DoldurYenidenKurar;
var
  LAdres: TdxBreadcrumbEdit;
begin
  SayfaKur;
  LAdres := TdxBreadcrumbEdit.Create(FForm);
  LAdres.Parent := FForm;
  FAgac.Adres := LAdres;
  Bul('Tanımlar').Focused := True;
  FAgac.ItemOf(Bul('Genel')).Name := 'miGenel';
  FAgac.Doldur;
  Assert.AreEqual(2, LAdres.Root.Count);
  Assert.AreEqual('miTanim', LAdres.Selected.Name, 'seçim yeniden kurulan düğüme geçer');
  FAgac.Adres := nil;
  Assert.IsFalse(Assigned(LAdres.OnPathSelected), 'bırakınca olay geri verilir');
end;

function TMenuTreeTests.MasaustuGrubu(const ATarget: string): TRadDeskGroup;
var
  LGroup: TRadDeskGroup;
  LItem: TRadDeskItem;
begin
  for LGroup in FView.Layout.Groups do
    for LItem in LGroup.Items do
      if LItem.Target = ATarget then
        Exit(LGroup);
  Result := nil;
end;

procedure TMenuTreeTests.Gonder_AgactanBosHucreye;
var
  LOge: TMenuItem;
  LYeni: TRadDeskGroup;
  LFatura, LKasa: TPoint;
begin
  MasaustuKur;
  FAgac.ItemOf(Bul('Cari Kartı')).Name := 'miCari';
  LOge := TMenuItem.Create(FForm);
  FAgac.GonderOgesi := LOge;
  Bul('Tanımlar').Focused := True;
  Assert.IsFalse(LOge.Enabled, 'grup gönderilmez');
  Assert.IsFalse(FAgac.MasaustuneGonder);
  Bul('Cari Kartı').Focused := True;
  Assert.IsTrue(LOge.Enabled);
  // Geniş: dar görünümde yerleşim kutuyu sığdırmak için sola çeker, bu testin konusu değil.
  FView.Width := 2000;
  LFatura := Point(MasaustuGrubu('menu:miFatura').Col, MasaustuGrubu('menu:miFatura').Row);
  LKasa := Point(MasaustuGrubu('menu:miKasa').Col, MasaustuGrubu('menu:miKasa').Row);
  LOge.Click;
  LYeni := MasaustuGrubu('menu:miCari');
  Assert.IsNotNull(LYeni, 'kısayol masaüstüne kondu');
  Assert.IsTrue(LYeni.Style = gsIcon);
  // Boş hücreye: var olan simge ve kutu yerinden itilmez.
  Assert.AreEqual<TPoint>(LFatura, Point(MasaustuGrubu('menu:miFatura').Col, MasaustuGrubu('menu:miFatura').Row));
  Assert.AreEqual<TPoint>(LKasa, Point(MasaustuGrubu('menu:miKasa').Col, MasaustuGrubu('menu:miKasa').Row));
  Assert.IsFalse(FAgac.MasaustuneGonder, 'zaten oradaysa ikinci kez eklenmez');
  Assert.IsTrue(FView.IsSelected(LYeni.Items[0].Id), 'var olan seçilir');
  FView.Locked := True;
  Assert.IsFalse(FAgac.MasaustuneGonderVar, 'kilitli masaüstüne gönderilmez');
  FAgac.GonderOgesi := nil;
  Assert.IsFalse(Assigned(LOge.OnClick), 'öğe bırakılınca olayı geri alınır');
end;

procedure TMenuTreeTests.Gonder_SayfaKisayolundan;
begin
  SayfaKur;
  Bul('Tanımlar').Focused := True;
  Assert.IsFalse(FView.CanSendToDesktop(MasaustuGrubu('menu:miKasa').Items[0]), 'masaüstünün kendisinde seçenek yok');
  Assert.IsTrue(FSayfa.CanSendToDesktop(Doseme('menu:miCari')));
  Assert.IsTrue(FSayfa.SendToDesktop(Doseme('menu:miCari')));
  Assert.IsNotNull(MasaustuGrubu('menu:miCari'));
  Bul('Finans').Focused := True;
  Assert.IsFalse(FSayfa.CanSendToDesktop(Doseme('miTanim')), 'klasör döşemesi gönderilmez');
  FAgac.Sayfa := nil;
  Assert.IsFalse(Assigned(FSayfa.OnSendToDesktop));
end;

// Sayfada masaüstünde olmayan iki komut (Cari, Banka) ve olan bir komut (Kasa) bulunur.
procedure TMenuTreeTests.BankaliSayfaKur;
begin
  Ekle(FAgac.ItemOf(Bul('Tanımlar')), 'Banka Kartı').Name := 'miBanka';
  FAgac.Doldur;
  SayfaKur;
  FView.ClearUndo;
  Bul('Tanımlar').Focused := True;
end;

procedure TMenuTreeTests.Gonder_SecilenlerinHepsi;
var
  LCari, LBanka: TRadDeskGroup;
begin
  BankaliSayfaKur;
  FSayfa.SelectItems([Doseme('menu:miCari').Id, Doseme('menu:miBanka').Id]);
  Assert.IsTrue(FSayfa.SendToDesktop(Doseme('menu:miCari')));
  LCari := MasaustuGrubu('menu:miCari');
  LBanka := MasaustuGrubu('menu:miBanka');
  Assert.IsNotNull(LCari);
  Assert.IsNotNull(LBanka, 'seçilenlerin hepsi gider');
  Assert.IsTrue((Abs(LCari.Col - LBanka.Col) >= 2) or (Abs(LCari.Row - LBanka.Row) >= 2), 'üst üste binmez');
  Assert.IsTrue(FView.Undo);
  Assert.IsNull(MasaustuGrubu('menu:miCari'), 'tek geri al hepsini kaldırır');
  Assert.IsNull(MasaustuGrubu('menu:miBanka'));
  Assert.IsFalse(FView.CanUndo);
end;

procedure TMenuTreeTests.Gonder_SecimDisindakiTekGider;
begin
  BankaliSayfaKur;
  FSayfa.SelectItems([Doseme('menu:miKasa').Id, Doseme('menu:miBanka').Id]);
  FSayfa.SendToDesktop(Doseme('menu:miCari'));
  Assert.IsNotNull(MasaustuGrubu('menu:miCari'));
  Assert.IsNull(MasaustuGrubu('menu:miBanka'), 'seçim gönderilmez');
end;

procedure TMenuTreeTests.Gonder_SecimdekiKlasorVeVarOlanAtlanir;
var
  LGrup: Integer;
begin
  BankaliSayfaKur;
  LGrup := FView.Layout.Groups.Count;
  FSayfa.SelectAll;
  FSayfa.SendToDesktop(Doseme('menu:miKasa'));
  Assert.AreEqual(LGrup + 2, FView.Layout.Groups.Count, 'Kasa zaten masaüstünde');
  FSayfa.SendToDesktop(Doseme('menu:miKasa'));
  Assert.AreEqual(LGrup + 2, FView.Layout.Groups.Count, 'yeniden göndermek eklemez');
  Assert.AreEqual(3, Integer(Length(FView.SelectedItems)), 'hepsi oradaysa hepsi seçilir');
  Bul('Finans').Focused := True;
  FView.Undo;
  FSayfa.SelectAll;
  FSayfa.SendToDesktop(Doseme('menu:miFatura'));
  Assert.AreEqual(LGrup, FView.Layout.Groups.Count, 'klasör döşemesi atlanır');
end;

function TMenuTreeTests.Nokta(ANode: TcxTreeListNode): TPoint;
begin
  FTree.SetBounds(0, 0, 300, 600);
  FTree.HandleNeeded; // görünüm bilgisi pencere olmadan hesaplanmaz
  ANode.MakeVisible;
  Result := ANode.DisplayRect(False).CenterPoint;
  Assert.AreSame(ANode, FTree.GetNodeAt(Result.X, Result.Y),
    Format('%s düğümü %d,%d noktasında (%s)', [ANode.Texts[0], Result.X, Result.Y,
    BoolToStr(FTree.HandleAllocated, True)]));
end;

procedure TMenuTreeTests.Doldur_IlkSeferdeHepsiKapali;
var
  LNode: TcxTreeListNode;
begin
  MasaustuKur;
  LNode := FTree.Root.getFirstChild;
  while Assigned(LNode) do
  begin
    Assert.IsFalse(LNode.Expanded, LNode.Texts[0] + ' kapalı başlar');
    LNode := LNode.GetNext;
  end;
  Bul('Finans').Expanded := True;
  FAgac.Doldur;
  Assert.IsTrue(Bul('Finans').Expanded, 'yeniden doldurunca kullanıcının açtığı kalır');
end;

procedure TMenuTreeTests.Birak_AgactanMasaustuDalina;
var
  LDrag: TRADCommandDragObject;
  LCari: TcxTreeListNode;
  P: TPoint;
  LKabul, LKopya, LBitti: Boolean;
begin
  MasaustuKur;
  FAgac.ItemOf(Bul('Cari Kartı')).Name := 'miCari';
  LCari := Bul('Cari Kartı');
  LDrag := FAgac.DragObjectOf(LCari);
  try
    P := Nokta(Bul('Finans'));
    FTree.OnDragOver(FTree, LDrag, P.X, P.Y, dsDragMove, LKabul);
    Assert.IsFalse(LKabul, 'menü grubuna bırakılmaz');
    P := Nokta(Bul('ERP Plus'));
    FTree.OnDragOver(FTree, LDrag, P.X, P.Y, dsDragMove, LKabul);
    Assert.IsTrue(LKabul, 'masaüstü kökü bırakma yeri');
    FTree.OnDragDrop(FTree, LDrag, P.X, P.Y);
  finally
    LDrag.Free;
  end;
  Assert.IsNotNull(MasaustuGrubu('menu:miCari'), 'kısayol masaüstüne kondu');
  // cxTreeList bırakmadan sonra sürüklenen düğümleri taşır (Controller.DragDrop); OnMoveTo bunu iptal eder.
  LKopya := False;
  LBitti := False;
  FTree.OnMoveTo(FTree, Bul('ERP Plus'), tlamAddChild, nil, LKopya, LBitti);
  Assert.IsTrue(LBitti, 'ağaç düğüm taşımaz');
  Assert.AreEqual('Tanımlar', LCari.Parent.Texts[0]);
  CheckSynchronize;
  Assert.IsTrue(Pos('Cari Kartı', Cocuklar(Bul('ERP Plus'))) > 0, 'ağaçtaki masaüstü dalı yenilenir');
end;

procedure TMenuTreeTests.Birak_SayfaDosemesiDisariSuruklenir;
var
  LDrag: TRADCommandDragObject;
  P: TPoint;
  LKabul: Boolean;
begin
  SayfaKur;
  Bul('Tanımlar').Focused := True;
  // Kendi döşemesi geri bırakılırsa yeni kısayol olmaz.
  LDrag := TRADCommandDragObject.CreateId(FSayfa, 'menu:miCari');
  try
    TGorunumErisim(FSayfa).DragOver(LDrag, 10, 10, dsDragMove, LKabul);
    Assert.IsFalse(LKabul);
    P := Nokta(Bul('ERP Plus'));
    FTree.OnDragOver(FTree, LDrag, P.X, P.Y, dsDragMove, LKabul);
    Assert.IsTrue(LKabul, 'sayfa döşemesi ağaçtaki masaüstüne bırakılır');
    FTree.OnDragDrop(FTree, LDrag, P.X, P.Y);
  finally
    LDrag.Free;
  end;
  Assert.IsNotNull(MasaustuGrubu('menu:miCari'));
  SayfadanDisariSurukle;
  CancelDrag;
end;

// Görünümün kendi kuracağı sürükleme nesnesini alır; dıştaki DoStartDrag dolu görünce yenisini yapmaz.
procedure TMenuTreeTests.SurukleYakala(Sender: TObject; var DragObject: TDragObject);
begin
  TGorunumErisim(FSayfa).OnStartDrag := nil;
  TGorunumErisim(FSayfa).DoStartDrag(DragObject);
  FSuruklenen := DragObject;
end;

procedure TMenuTreeTests.Birak_SecilenlerinHepsi;
var
  P: TPoint;
begin
  BankaliSayfaKur;
  FSayfa.SelectAll;
  P := Nokta(Bul('ERP Plus'));
  TGorunumErisim(FSayfa).OnStartDrag := SurukleYakala;
  SayfadanDisariSurukle;
  try
    Assert.IsNotNull(FSuruklenen);
    FTree.OnDragDrop(FTree, FSuruklenen, P.X, P.Y);
  finally
    CancelDrag;
  end;
  Assert.IsNotNull(MasaustuGrubu('menu:miCari'));
  Assert.IsNotNull(MasaustuGrubu('menu:miBanka'), 'seçilenlerin hepsi bırakılır');
end;

// Görünümden çıkan sürükleme VCL sürüklemesine döner. Basış odak ister: form görünür olmalı.
procedure TMenuTreeTests.SayfadanDisariSurukle;
var
  X, Y: Integer;
begin
  FForm.Show;
  X := 0;
  Y := 0;
  while (FSayfa.Hint = '') and (Y < 300) do
  begin
    X := 0;
    while (FSayfa.Hint = '') and (X < 400) do
    begin
      FSayfa.Perform(WM_MOUSEMOVE, 0, MakeLParam(X, Y));
      Inc(X, 8);
    end;
    Inc(Y, 8);
  end;
  Dec(X, 8);
  Dec(Y, 8);
  FSayfa.Perform(WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(X, Y));
  FSayfa.Perform(WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(X + 20, Y));
  Assert.IsFalse(FSayfa.Dragging, 'içeride kendi taşımasıdır');
  FSayfa.Perform(WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(FSayfa.Width + 20, Y));
  Assert.IsTrue(FSayfa.Dragging, 'dışarı çıkınca VCL sürüklemesi');
end;

initialization
  TDUnitX.RegisterTestFixture(TMenuTreeTests);

end.
