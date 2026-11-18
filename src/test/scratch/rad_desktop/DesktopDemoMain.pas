unit DesktopDemoMain;

(* Demo host of the ERP desktop: a TRADCommands on the form (actions and a menu) shared by the desktop
   and the search box, sample widgets, a file
   store. "--shot <folder>" writes PNG snapshots of the main states and exits. *)

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  System.Actions,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.ActnList,
  Vcl.Menus,
  Vcl.ImgList,
  Vcl.StdCtrls,
  Vcl.ExtCtrls,
  System.ImageList,
  cxTextEdit,
  rad.formstate,
  rad.desktop,
  rad.search;

type
  TDemoForm = class(TForm)
    alMain: TActionList;
    actFatura: TAction;
    actIrsaliye: TAction;
    actSiparis: TAction;
    actTeklif: TAction;
    actCari: TAction;
    actStok: TAction;
    actSayim: TAction;
    actTransfer: TAction;
    actKasa: TAction;
    actBanka: TAction;
    actCek: TAction;
    actSenet: TAction;
    actTahsilat: TAction;
    actTediye: TAction;
    actRapor: TAction;
    actAyarlar: TAction;
    actPersonel: TAction;
    actMail: TAction;
    ilIcons: TImageList;
    mmMain: TMainMenu;
    miDosya: TMenuItem;
    miYedekAl: TMenuItem;
    miCikis: TMenuItem;
    pnlStatus: TPanel;
    lblStatus: TLabel;
    Desktop: TRADDesktopView;
    edtSearch: TcxTextEdit;
    Commands: TRADCommands;
    SearchBox: TRadSearchBox;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure ActionExecute(Sender: TObject);
    procedure miYedekAlClick(Sender: TObject);
    procedure miCikisClick(Sender: TObject);
    procedure CommandsAllow(Sender: TObject; const AId: string; var AAllowed: Boolean);
  private
    FStorage: TRadAppStorage;
    FStore: TRadPropertiesStore;
    procedure BuildIcons;
    procedure AddWidgets;
    procedure SeedLayout;
    procedure DashboardOpen(Sender: TObject; AItem: TRadDeskItem);
  public
    procedure ShotBackgrounds(const AFolder: string);
    procedure ShotSkins(const AFolder: string);
    procedure ShotForm(AForm: TForm; const AFile: string);
    procedure ShotCustom(const AFolder: string);
    procedure Shots(const AFolder: string);
  end;

var
  DemoForm: TDemoForm;

implementation

{$R *.dfm}

uses
  System.IOUtils,
  System.Math,
  // Before Winapi.GDIPAPI: dxGDIPlusClasses declares FontStyleBold with another type (E2010).
  cxGraphics,
  dxGDIPlusClasses,
  Winapi.GDIPAPI,
  Winapi.GDIPOBJ,
  rad.desktop.theme,
  rad.desktop.core,
  rad.desktop.picker,
  rad.desktop.appearance,
  rad.desktop.color,
  dxSkinsForm,
  cxLookAndFeels,
  dxSkinsCore,
  dxSkinWXI,
  dxSkinOffice2019Black,
  Vcl.Imaging.pngimage;

// A 16x16 SVG list as ERPPlus has, one document glyph per command, to show it drawn at IconSize.
function SvgIcons(AOwner: TComponent; ACount: Integer): TcxImageList;
const
  CDoc = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">' +
    '<path d="M3 1h7l3 3v11H3z" fill="#2B7CD3"/><path d="M10 1v3h3z" fill="#9CC3EE"/>' +
    '<rect x="5" y="7" width="6" height="1.2" fill="#FFFFFF"/><rect x="5" y="9.5" width="6" height="1.2" fill="#FFFFFF"/>' +
    '<rect x="5" y="12" width="4" height="1.2" fill="#FFFFFF"/></svg>';
var
  LSvg: TdxSmartImage;
  LStream: TStringStream;
  I: Integer;
begin
  Result := TcxImageList.Create(AOwner);
  Result.SetSize(16, 16);
  LSvg := TdxSmartImage.Create;
  try
    LStream := TStringStream.Create(CDoc, TEncoding.UTF8);
    try
      LSvg.LoadFromStream(LStream);
    finally
      LStream.Free;
    end;
    for I := 1 to ACount do
      Result.Add(LSvg);
  finally
    LSvg.Free;
  end;
end;

const
  CDemoSkin = 'WXI';

type
  TViewAccess = class(TRADDesktopView);

const
  CIconSize = 40;
  CGlyphFont = 'Segoe Fluent Icons';
  CGlyphFallback = 'Segoe MDL2 Assets';

type
  TIconDef = record
    Glyph: Char;
    Color: Cardinal;
  end;

const
  CIcons: array[0..17] of TIconDef = (
    (Glyph: #$E8A5; Color: $FF3B82F6), (Glyph: #$E7B8; Color: $FF6366F1), (Glyph: #$E7BF; Color: $FF0EA5E9),
    (Glyph: #$E8EC; Color: $FF8B5CF6), (Glyph: #$E716; Color: $FF10B981), (Glyph: #$E7B8; Color: $FFF59E0B),
    (Glyph: #$E8EF; Color: $FFF97316), (Glyph: #$E8AB; Color: $FFEAB308), (Glyph: #$E8C7; Color: $FF22C55E),
    (Glyph: #$E825; Color: $FF14B8A6), (Glyph: #$E7C3; Color: $FF06B6D4), (Glyph: #$E8A4; Color: $FF0891B2),
    (Glyph: #$E8C7; Color: $FF16A34A), (Glyph: #$E8C8; Color: $FFDC2626), (Glyph: #$E9D2; Color: $FFEC4899),
    (Glyph: #$E713; Color: $FF64748B), (Glyph: #$E77B; Color: $FF84CC16), (Glyph: #$E715; Color: $FFEF4444));

function GlyphFont: string;
begin
  if Screen.Fonts.IndexOf(CGlyphFont) >= 0 then
    Result := CGlyphFont
  else
    Result := CGlyphFallback;
end;

procedure TDemoForm.BuildIcons;
var
  I: Integer;
  LBmp: TGPBitmap;
  G: TGPGraphics;
  LIcon: TIcon;
  LHandle: HICON;
  R: TGPRectF;
begin
  ilIcons.Clear;
  ilIcons.ColorDepth := cd32Bit;
  ilIcons.SetSize(CIconSize, CIconSize);
  for I := 0 to High(CIcons) do
  begin
    LBmp := TGPBitmap.Create(CIconSize, CIconSize, PixelFormat32bppARGB);
    try
      G := TGPGraphics.Create(LBmp);
      try
        TRadDeskDraw.Prepare(G);
        G.SetTextRenderingHint(TextRenderingHintAntiAliasGridFit);
        R := MakeRect(1.0, 1, CIconSize - 2, CIconSize - 2);
        TRadDeskDraw.FillRound(G, R, 10, CIcons[I].Color);
        TRadDeskDraw.FillRound(G, MakeRect(1.0, 1, CIconSize - 2, (CIconSize - 2) / 2), 10,
          TRadDeskDraw.WithAlpha($FFFFFFFF, 34));
        TRadDeskDraw.Text(G, CIcons[I].Glyph, GlyphFont, 20, FontStyleRegular, R, $FFFFFFFF,
          StringAlignmentCenter, StringAlignmentCenter, False);
      finally
        G.Free;
      end;
      LBmp.GetHICON(LHandle);
      LIcon := TIcon.Create;
      try
        LIcon.Handle := LHandle;
        ilIcons.AddIcon(LIcon);
      finally
        LIcon.Free;
      end;
    finally
      LBmp.Free;
    end;
  end;
end;

procedure TDemoForm.AddWidgets;
begin
  Desktop.RegisterWidget(TRadDeskFuncWidget.Create('ciro', 'Günlük ciro', dsWide, 60000,
    procedure(ASettings: string; AData: TRadDeskWidgetData)
    const
      CSeries: array[0..13] of Double = (42, 47, 44, 52, 58, 55, 61, 66, 63, 70, 74, 71, 79, 86);
    var
      V: Double;
    begin
      AData.Title := 'Günlük ciro';
      AData.Value := '₺ 1,28 M';
      AData.SubText := 'Dün: ₺ 1,12 M  ·  +14,3%';
      AData.Trend := dtUp;
      for V in CSeries do
        AData.AddPoint(V);
    end));
  Desktop.RegisterWidget(TRadDeskFuncWidget.Create('tahsilat', 'Tahsilat oranı', dsSmall, 60000,
    procedure(ASettings: string; AData: TRadDeskWidgetData)
    begin
      AData.Title := 'Tahsilat';
      AData.Value := '%87';
      AData.SubText := 'Hedef %90';
      AData.Trend := dtDown;
    end));
  Desktop.RegisterWidget(TRadDeskFuncWidget.Create('siparis', 'Bekleyen siparişler', dsLarge, 60000,
    procedure(ASettings: string; AData: TRadDeskWidgetData)
    begin
      AData.Title := 'Bekleyen siparişler';
      AData.Value := '23';
      AData.SubText := '5 tanesi bugün sevk edilmeli';
      AData.AddLine('SP-1042  Akdeniz Gıda'#9'₺ 84.300');
      AData.AddLine('SP-1045  Ege Tekstil'#9'₺ 41.950');
      AData.AddLine('SP-1047  Marmara Yapı'#9'₺ 128.000');
      AData.AddLine('SP-1050  Karadeniz Lojistik'#9'₺ 22.480');
      AData.AddLine('SP-1051  Anadolu Medikal'#9'₺ 9.600');
    end));
  Desktop.RegisterWidget(TRadDeskFuncWidget.Create('kasa', 'Kasa bakiyesi', dsSmall, 60000,
    procedure(ASettings: string; AData: TRadDeskWidgetData)
    begin
      AData.Title := 'Kasa';
      AData.Value := '₺ 214 B';
      AData.SubText := '3 kasa';
      AData.Trend := dtUp;
    end));
end;

procedure TDemoForm.SeedLayout;
var
  L: TRadDeskLayout;
  G: TRadDeskGroup;

  procedure Add(AGroup: TRadDeskGroup; const AId: string);
  begin
    AGroup.Items.Add(TRadDeskItem.Create(dkShortcut, AId));
  end;

  function Widget(AGroup: TRadDeskGroup; const AId: string; ASize: TRadDeskSize): TRadDeskItem;
  begin
    Result := TRadDeskItem.Create(dkWidget, AId);
    Result.Size := ASize;
    AGroup.Items.Add(Result);
  end;

begin
  L := Desktop.Layout;
  if L.Groups.Count > 0 then
    Exit;
  G := L.AddGroup('Satış');
  G.Col := 0; G.Row := 0; G.Cols := 8; G.Color := $FF3B82F6;
  Add(G, 'act:actFatura'); Add(G, 'act:actIrsaliye'); Add(G, 'act:actSiparis'); Add(G, 'act:actTeklif');
  Add(G, 'act:actCari'); Add(G, 'act:actMail');
  G := L.AddGroup('Bugün');
  G.Col := 9; G.Row := 0; G.Cols := 8; G.Color := $FF10B981;
  Widget(G, 'ciro', dsWide); Widget(G, 'clock', dsWide); Widget(G, 'tahsilat', dsSmall);
  Widget(G, 'kasa', dsSmall); Widget(G, 'siparis', dsLarge);
  G := L.AddGroup('Stok');
  G.Col := 0; G.Row := 6; G.Cols := 8; G.Color := $FFF59E0B;
  Add(G, 'act:actStok'); Add(G, 'act:actSayim'); Add(G, 'act:actTransfer'); Add(G, 'act:actEski');
  G := L.AddGroup('Tahsilat', gsFolder);
  G.Col := 19; G.Row := 0; G.Color := $FF8B5CF6;
  Add(G, 'act:actTahsilat'); Add(G, 'act:actKasa'); Add(G, 'act:actBanka'); Add(G, 'act:actCek');
  Add(G, 'act:actSenet');
  G := L.AddGroup('Tediye', gsFolder);
  G.Col := 19; G.Row := 2; G.Color := $FFEF4444;
  Add(G, 'act:actTediye'); Add(G, 'act:actKasa'); Add(G, 'act:actBanka');
  G := L.AddGroup('Raporlar');
  G.Col := 0; G.Row := 10; G.Cols := 8; G.Color := $FFEC4899;
  L.Groups.Last.Items.Add(TRadDeskItem.Create(dkDashboard, 'Satış Performansı'));
  L.Groups.Last.Items.Last.Size := dsWide;
  Add(G, 'act:actRapor');
  Add(G, 'menu:miYedekAl');
  G := L.AddGroup('Sistem', gsFolder);
  G.Col := 19; G.Row := 4; G.Color := $FF64748B;
  Add(G, 'act:actAyarlar'); Add(G, 'act:actPersonel');
  // Shortcuts lying on the desktop itself, no group.
  G := L.AddGroup('', gsIcon);
  G.Col := 23; G.Row := 0;
  Add(G, 'act:actCari');
  G := L.AddGroup('', gsIcon);
  G.Col := 25; G.Row := 0;
  Add(G, 'act:actBanka');
  G := L.AddGroup('', gsIcon);
  G.Col := 23; G.Row := 2;
  Add(G, 'act:actTransfer');
  Desktop.Changed;
end;

procedure TDemoForm.FormCreate(Sender: TObject);
var
  LRoot: string;
  LSkins: TdxSkinController;
begin
  // Like ERPPlus: a skin controller themes the forms, the popup menus and the desktop itself.
  LSkins := TdxSkinController.Create(Self);
  LSkins.NativeStyle := False;
  LSkins.SkinName := CDemoSkin;
  BuildIcons;
  LRoot := TPath.Combine(ExtractFilePath(ParamStr(0)), 'desktop-state');
  if FindCmdLineSwitch('shot') and TDirectory.Exists(LRoot) then
    TDirectory.Delete(LRoot, True);
  // A host drops these two in the DFM; the demo builds them in code.
  FStorage := TRadAppStorage.Create(Self);
  FStorage.Folder := LRoot;
  FStorage.User := 'demo';
  FStore := TRadPropertiesStore.Create(Self);
  FStore.Items.Add.Component := Desktop;
  FStore.Load;
  AddWidgets;
  Desktop.OnOpenDashboard := DashboardOpen;
  SeedLayout;
end;

procedure TDemoForm.FormDestroy(Sender: TObject);
begin
  FStore.Save; // created in code, so no form hook saves it
end;

procedure TDemoForm.CommandsAllow(Sender: TObject; const AId: string; var AAllowed: Boolean);
begin
  AAllowed := AId <> 'act:actPersonel';
end;

procedure TDemoForm.ActionExecute(Sender: TObject);
begin
  lblStatus.Caption := 'Çalıştırıldı: ' + TAction(Sender).Caption;
end;

procedure TDemoForm.DashboardOpen(Sender: TObject; AItem: TRadDeskItem);
begin
  lblStatus.Caption := 'Dashboard açılacak: ' + AItem.Target;
end;

procedure TDemoForm.miYedekAlClick(Sender: TObject);
begin
  lblStatus.Caption := 'Yedek alındı';
end;

procedure TDemoForm.miCikisClick(Sender: TObject);
begin
  Close;
end;

procedure SavePng(ABitmap: TBitmap; const AFileName: string);
var
  LPng: TPngImage;
begin
  LPng := TPngImage.Create;
  try
    LPng.Assign(ABitmap);
    LPng.SaveToFile(AFileName);
  finally
    LPng.Free;
  end;
end;

const
  CWallSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1600 900">' +
    '<defs><linearGradient id="bg" x1="0" y1="0" x2="1" y2="1">' +
    '<stop offset="0" stop-color="#1a1446"/><stop offset="0.55" stop-color="#3b1d6e"/>' +
    '<stop offset="1" stop-color="#0d4f6b"/></linearGradient>' +
    '<radialGradient id="g1" cx="0.8" cy="0.2" r="0.6"><stop offset="0" stop-color="#ff7ab6" stop-opacity="0.55"/>' +
    '<stop offset="1" stop-color="#ff7ab6" stop-opacity="0"/></radialGradient>' +
    '<radialGradient id="g2" cx="0.15" cy="0.9" r="0.6"><stop offset="0" stop-color="#2ee6c5" stop-opacity="0.45"/>' +
    '<stop offset="1" stop-color="#2ee6c5" stop-opacity="0"/></radialGradient></defs>' +
    '<rect width="1600" height="900" fill="url(#bg)"/><rect width="1600" height="900" fill="url(#g1)"/>' +
    '<rect width="1600" height="900" fill="url(#g2)"/>' +
    '<path d="M0 640 C 300 560 520 760 860 680 S 1380 540 1600 610 L1600 900 L0 900 Z" fill="#ffffff" fill-opacity="0.06"/>' +
    '<path d="M0 720 C 360 650 600 820 960 760 S 1420 650 1600 700 L1600 900 L0 900 Z" fill="#ffffff" fill-opacity="0.07"/>' +
    '</svg>';

procedure TDemoForm.ShotBackgrounds(const AFolder: string);
var
  LSettings, LOld: TRadDeskSettings;
  LSvg: string;
begin
  LOld := Desktop.Layout.Settings;
  LSvg := TPath.Combine(AFolder, 'duvar.svg');
  TFile.WriteAllText(LSvg, CWallSvg, TEncoding.UTF8);
  LSettings := LOld;
  LSettings.BackKind := bkPicture;
  LSettings.BackPicture := LSvg;
  LSettings.PictureMode := pmFill;
  LSettings.Dim := 10;
  Desktop.ApplySettings(LSettings);
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '09_arka_plan_svg.png'));
  LSettings := LOld;
  LSettings.BackKind := bkGradient;
  LSettings.BackColor1 := $FF2D1B4E;
  LSettings.BackColor2 := $FF0F3D3E;
  LSettings.CellSize := 56;
  Desktop.ApplySettings(LSettings);
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '10_renk_buyuk_kutucuk.png'));
  ShotSkins(AFolder);
  Desktop.ApplySettings(LOld);
end;

procedure TDemoForm.ShotSkins(const AFolder: string);
var
  LSettings: TRadDeskSettings;
  LOldNames: TArray<string>;
  I: Integer;
begin
  SetLength(LOldNames, Desktop.Layout.Groups.Count);
  for I := 0 to Desktop.Layout.Groups.Count - 1 do
  begin
    LOldNames[I] := Desktop.Layout.Groups[I].ColorName;
    Desktop.Layout.Groups[I].ColorName := RAD_DESK_SKIN_COLORS[I mod Length(RAD_DESK_SKIN_COLORS)];
  end;
  LSettings := TRadDeskSettings.Default;
  LSettings.Theme := RAD_DESK_THEME_SKIN;
  LSettings.BackKind := bkTheme;
  Desktop.ApplySettings(LSettings);
  RootLookAndFeel.NativeStyle := False;
  RootLookAndFeel.SkinName := 'WXI';
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '11_tema_wxi.png'));
  RootLookAndFeel.SkinName := 'Office2019Black';
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '12_tema_office_siyah.png'));
  // Reading aids: flat wallpaper of the theme, larger bold captions on a plate.
  RootLookAndFeel.SkinName := 'WXI';
  LSettings.BackKind := bkThemeFlat;
  LSettings.FontSize := 14;
  LSettings.CaptionBold := True;
  LSettings.CaptionPlate := True;
  Desktop.ApplySettings(LSettings);
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '17_duz_duvar_yazi.png'));
  // File shortcuts: a program, a folder and a file that is gone (type icon + badge).
  I := Desktop.Layout.Groups.Count;
  Desktop.AddLooseFiles([ParamStr(0), ExtractFileDir(ParamStr(0)), TPath.Combine(ExtractFileDir(ParamStr(0)),
    'Satis raporu.xlsx')], Desktop.CellAt(Point(Desktop.ClientWidth - 420, Desktop.ClientHeight - 170)));
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '18_dosya_kisayollari.png'));
  Desktop.SelectAll;
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '19_coklu_secim.png'));
  Desktop.SelectItems([]);
  // SVG icons from a 16x16 list, drawn at 48 px; the first shortcut as a large tile.
  Desktop.Images := SvgIcons(Self, ilIcons.Count);
  LSettings.IconSize := 48;
  Desktop.ApplySettings(LSettings);
  Desktop.Layout.Groups[0].Items[0].Size := dsLarge;
  Desktop.Changed;
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '20_svg_ikon_48.png'));
  Desktop.Layout.Groups[0].Items[0].Size := dsSmall;
  Desktop.Images := ilIcons;
  while Desktop.Layout.Groups.Count > I do
    Desktop.Layout.Groups.Delete(Desktop.Layout.Groups.Count - 1);
  Desktop.Changed;
  RootLookAndFeel.SkinName := CDemoSkin;
  for I := 0 to High(LOldNames) do
    Desktop.Layout.Groups[I].ColorName := LOldNames[I];
end;

procedure TDemoForm.ShotForm(AForm: TForm; const AFile: string);
var
  LBmp: TBitmap;
begin
  AForm.Show;
  Application.ProcessMessages;
  LBmp := AForm.GetFormImage;
  try
    SavePng(LBmp, AFile);
  finally
    LBmp.Free;
  end;
end;

// A developer palette (tkCustom): every colour of the desktop is a property.
procedure TDemoForm.ShotCustom(const AFolder: string);
begin
  Desktop.Palette.WallTop := RGB(30, 28, 58);
  Desktop.Palette.WallBottom := RGB(92, 44, 84);
  Desktop.Palette.GroupBack := RGB(250, 247, 255);
  Desktop.Palette.GroupTitleBack := RGB(70, 60, 150);
  Desktop.Palette.GroupTitleText := clWhite;
  Desktop.Palette.WallText := clWhite;
  Desktop.Palette.Focus := RGB(210, 80, 160);
  Desktop.ThemeKind := tkCustom;
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '16_ozel_palet.png'));
  Desktop.Palette.Clear;
  Desktop.ThemeKind := tkSkin;
end;

procedure TDemoForm.Shots(const AFolder: string);

  procedure Pump;
  begin
    Application.ProcessMessages;
  end;

  function TileCenter(const ATarget: string): TPoint;
  var
    LTile: TRadDeskTileView;
  begin
    for LTile in Desktop.Tiles do
      if LTile.Item.Target = ATarget then
        Exit(LTile.Rect.CenterPoint);
    Result := Point(-1, -1);
  end;

  function GroupByTitle(const ATitle: string): TRadDeskGroup;
  var
    LGroup: TRadDeskGroup;
  begin
    for LGroup in Desktop.Layout.Groups do
      if LGroup.Title = ATitle then
        Exit(LGroup);
    Result := nil;
  end;

var
  P, Q: TPoint;
  LPicker: TRadDeskPickerForm;
  LLook: TRadDeskAppearanceForm;
  LColor: TRadDeskColorForm;
begin
  ForceDirectories(AFolder);
  Pump;
  Desktop.RefreshAllWidgets;
  Desktop.SetFocus;
  Desktop.FocusItem('');
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '01_masaustu_koyu.png'));
  Desktop.OpenFolder(GroupByTitle('Tahsilat'));
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '02_klasor_acik.png'));
  Desktop.CloseFolder;
  Desktop.Rebuild;
  P := TileCenter('act:actFatura');
  Q := Point(Desktop.GroupViews[2].Rect.Left + 120, Desktop.GroupViews[2].Rect.Top + 90);
  Desktop.Perform(WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(P.X, P.Y));
  Desktop.Perform(WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(P.X + 20, P.Y + 20));
  Desktop.Perform(WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(Q.X, Q.Y));
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '03_surukle.png'));
  Desktop.Perform(WM_KEYDOWN, VK_ESCAPE, 0);
  Desktop.Perform(WM_LBUTTONUP, 0, MakeLParam(Q.X, Q.Y));
  // A group lifted by its title: the ghost follows the cursor, the target cell is outlined.
  P := Point(Desktop.GroupViews[2].TitleRect.Left + 60, Desktop.GroupViews[2].TitleRect.CenterPoint.Y);
  Q := Point(P.X + 470, P.Y + 230);
  Desktop.Perform(WM_LBUTTONDOWN, MK_LBUTTON, MakeLParam(P.X, P.Y));
  Desktop.Perform(WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(P.X + 20, P.Y + 20));
  Desktop.Perform(WM_MOUSEMOVE, MK_LBUTTON, MakeLParam(Q.X, Q.Y));
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '08_grup_surukle.png'));
  Desktop.Perform(WM_KEYDOWN, VK_ESCAPE, 0);
  Desktop.Perform(WM_LBUTTONUP, 0, MakeLParam(Q.X, Q.Y));
  ShotBackgrounds(AFolder);
  Desktop.ThemeKind := tkLight;
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '04_masaustu_acik.png'));
  Desktop.ThemeKind := tkDark;
  Desktop.Effects := deReduced;
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '05_uzak_masaustu.png'));
  Desktop.Effects := deAuto;
  // 150%: what VCL calls on WM_DPICHANGED (Scaled off so CurrentPPI follows ChangeScale, not the monitor).
  Desktop.OpenFolder(GroupByTitle('Tahsilat'));
  Scaled := False;
  TViewAccess(Desktop).ChangeScale(144, 96, True);
  Desktop.SaveSnapshot(TPath.Combine(AFolder, '07_dpi_150.png'));
  TViewAccess(Desktop).ChangeScale(96, 144, True);
  Desktop.CloseFolder;
  LPicker := TRadDeskPickerForm.Create(nil);
  try
    LPicker.Load(Commands.All);
    ShotForm(LPicker, TPath.Combine(AFolder, '06_kisayol_ekle.png'));
  finally
    LPicker.Free;
  end;
  LLook := TRadDeskAppearanceForm.Create(nil);
  try
    LLook.Load(Desktop.Layout.Settings);
    ShotForm(LLook, TPath.Combine(AFolder, '13_gorunum.png'));
  finally
    LLook.Free;
  end;
  LColor := TRadDeskColorForm.Create(nil);
  try
    LColor.Load('@Primary', 0);
    ShotForm(LColor, TPath.Combine(AFolder, '14_grup_rengi.png'));
  finally
    LColor.Free;
  end;
  // The colours page with the program's colours applied and one saved template.
  LLook := TRadDeskAppearanceForm.Create(nil);
  try
    LLook.Base := Desktop.CustomBase;
    LLook.Load(Desktop.Layout.Settings);
    LLook.ApplyPreset('Programın teması');
    LLook.SaveTemplate('Gece mavisi');
    LLook.pcMain.ActivePage := LLook.tsColors;
    ShotForm(LLook, TPath.Combine(AFolder, '15_renk_paleti.png'));
  finally
    LLook.Free;
  end;
  ShotCustom(AFolder);
end;

initialization
  RegisterClass(TRADDesktopView);

end.
