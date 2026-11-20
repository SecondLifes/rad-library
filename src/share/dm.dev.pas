unit dm.dev;

interface

uses
  System.SysUtils, System.Classes, dxCore, cxLookAndFeels, cxClasses,
  dxSkinsForm, System.ImageList, Vcl.ImgList, Vcl.Controls, cxImageList,
  cxGraphics,help.dev, dxLayoutLookAndFeels, cxEdit, cxEditRepositoryItems, cxStyles,
  System.Generics.Collections, dxCoreGraphics, Vcl.Graphics;

type
  /// <summary>Yazı rengi skin'in zeminine göre seçilen stil: açık zeminde Acik, koyu zeminde Koyu.</summary>
  TStilYaziRengi = record
    Stil: TcxStyle;
    Acik: TColor;
    Koyu: TColor;
  end;

  Tdm_dev = class(TDataModule)
    SkinController: TdxSkinController;
    cxLookAndFeelController: TcxLookAndFeelController;
    dxLayoutFeel: TdxLayoutLookAndFeelList;
    dxLayoutSkin: TdxLayoutSkinLookAndFeel;
    EditRepository: TcxEditRepository;
    StyleRepository: TcxStyleRepository;
    Stil_Password: TcxEditRepositoryTextItem;
    DefaultEditStyle: TcxDefaultEditStyleController;
    Stil_tel: TcxEditRepositoryMaskItem;
    stilDefault: TcxStyle;
    stilDanger: TcxStyle;
    stilPrimary: TcxStyle;
    stilQuestion: TcxStyle;
    stilSuccess: TcxStyle;
    stilWarning: TcxStyle;
    procedure DataModuleDestroy(Sender: TObject);
    procedure DataModuleCreate(Sender: TObject);
  private
      FAdliStiller: TDictionary<TcxStyle, TdxNamedColorKind>;
    procedure SkinRenkUygula(Sender: TObject);
    procedure AdliStilleriTopla;
    procedure AdliStilleriBoya;
  private
    FYaziRenkleri: TArray<TStilYaziRengi>;
    procedure YaziRenkleriniBoya;
  public
    /// <summary>AStil'in yazı rengini skin'in zeminine göre atar (açık zeminde AAcik, koyu zeminde AKoyu) ve skin
    /// değişince yeniler. Renkleri uygulama verir (ERPPlus: md.erp); stil DFM'dedir, DFM'deki yazı rengi
    /// çalışırken bununla ezilir. Adlandırılmış renk (@Success) bir paletin kendi tonuna uyar; bu ise yalnız açık
    /// ve koyu zemini ayırır.</summary>
    procedure StilYaziRengi(AStil: TcxStyle; AAcik, AKoyu: TColor);
  end;



implementation
 uses rad,  mormot.core.base, mormot.core.data,mormot.core.variants,mormot.core.text;
{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure Tdm_dev.DataModuleCreate(Sender: TObject);
begin
  SkinController._Load;
  FAdliStiller := TDictionary<TcxStyle, TdxNamedColorKind>.Create;
  AdliStilleriTopla;   // TSkinRenk.Init'ten önce: Init ilk boyamayı tetikler
  TSkinRenk.OnChanged := SkinRenkUygula;
  TSkinRenk.Init;
end;

procedure Tdm_dev.DataModuleDestroy(Sender: TObject);
begin
  TSkinRenk.OnChanged := nil;
  FreeAndNil(FAdliStiller);
  SkinController._Save;
end;




// Adlandırılmış renk (@Danger ...) taşıyan stilleri bir kez kaydeder: renk kodla atanınca adı kaybolur.
procedure Tdm_dev.AdliStilleriTopla;
var
  I: Integer;
  LStil: TcxStyle;
begin
  for I := 0 to StyleRepository.Count - 1 do
    if StyleRepository[I] is TcxStyle then
    begin
      LStil := TcxStyle(StyleRepository[I]);
      if LStil.ColorEx.NamedColor <> TdxNamedColorKind.Default then
        FAdliStiller.Add(LStil, LStil.ColorEx.NamedColor);
    end;
end;

// Grid ve TreeList stil rengini paletsiz okur (DevExpress'in sabit tablosu). Rengi aktif skin
// paletinden çözüp yazar; paletsiz (raster) skinde DevExpress'in sabit rengine düşer.
procedure Tdm_dev.AdliStilleriBoya;
var
  LCift: TPair<TcxStyle, TdxNamedColorKind>;
begin
  for LCift in FAdliStiller do
    LCift.Key.Color := TdxAlphaColors.ToColor(
      TdxColorData.Create(LCift.Value).GetDisplayAlphaColor(RootLookAndFeel.Painter.ActiveColorPalette));
end;

procedure Tdm_dev.SkinRenkUygula(Sender: TObject);
begin
  DefaultEditStyle.StyleFocused.Color := SkinRenk.Focus;
  DefaultEditStyle.StyleFocused.TextColor := SkinRenk.FocusText;
  AdliStilleriBoya;
  YaziRenkleriniBoya;
end;

// Skin'in içerik zemini koyu mu: algılanan parlaklık (ITU-R 601 ağırlıkları) yarının altında.
function KoyuZemin: Boolean;
var
  LRenk: TColor;
begin
  LRenk := ColorToRGB(SkinRenk.Content);
  Result := (299 * (LRenk and $FF) + 587 * ((LRenk shr 8) and $FF) + 114 * ((LRenk shr 16) and $FF)) div 1000 < 128;
end;

procedure Tdm_dev.StilYaziRengi(AStil: TcxStyle; AAcik, AKoyu: TColor);
var
  LKayit: TStilYaziRengi;
begin
  Assert(AStil <> nil);
  LKayit.Stil := AStil;
  LKayit.Acik := AAcik;
  LKayit.Koyu := AKoyu;
  FYaziRenkleri := FYaziRenkleri + [LKayit];
  YaziRenkleriniBoya;   // skin zaten yüklü: TSkinRenk.Init DataModuleCreate'te çalıştı
end;

procedure Tdm_dev.YaziRenkleriniBoya;
var
  LKoyu: Boolean;
  LKayit: TStilYaziRengi;
begin
  LKoyu := KoyuZemin;
  for LKayit in FYaziRenkleri do
    if LKoyu then
      LKayit.Stil.TextColor := LKayit.Koyu
    else
      LKayit.Stil.TextColor := LKayit.Acik;
end;

(* Stil_tel'in (eski adiyla Edit_tel) OnValidate isleyicisi KALDIRILDI: kosulsuz Error := True
   yapiyordu ve ValidationOptions varsayilani [evoRaiseException] oldugu icin
   HER numara bir istisnayla reddediliyordu (DxAuditTest T01). Eksik numarayi
   maskenin kendisi zaten reddediyor (T02 olcumu) - gercek bir dogrulama
   kaybolmadi. *)

end.
