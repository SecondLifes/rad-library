unit dm.dev;

interface

uses
  System.SysUtils, System.Classes, dxCore, cxLookAndFeels, cxClasses,
  dxSkinsForm, System.ImageList, Vcl.ImgList, Vcl.Controls, cxImageList,
  cxGraphics,help.dev, dxLayoutLookAndFeels, cxEdit, cxEditRepositoryItems, cxStyles,
  System.Generics.Collections, dxCoreGraphics, Vcl.Graphics;

type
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
    // Zaman damgası giriş formunda iki editördür, ikisi de aynı timestamptz alanına bağlı (ERPPlus ui-components.md
    // 11, 14): erTarih tarihi değiştirir saati korur (SaveTime), erSaat saati değiştirir tarihi korur. erTarihSaat
    // ikisi tek kutuda, dar yerler için.
    erTarih: TcxEditRepositoryDateItem;
    erSaat: TcxEditRepositoryTimeItem;
    erTarihSaat: TcxEditRepositoryDateItem;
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
      FAdliYazilar: TDictionary<TcxStyle, TdxNamedColorKind>;
      FOnStillerBoyandi: TNotifyEvent;
    procedure SkinRenkUygula(Sender: TObject);
    procedure AdliStilleriTopla;
    procedure AdliStilleriBoya;
  public
    /// <summary>Skin değişip adlandırılmış renkler boyandıktan sonra (ilk boyamada da) çağrılır. Kullanıcının stil
    /// değerleri burada yeniden uygulanır (ERPPlus: TRadStilKatalogu.Boya, Özel Ayarlar).</summary>
    property OnStillerBoyandi: TNotifyEvent read FOnStillerBoyandi write FOnStillerBoyandi;
  end;



implementation
 uses rad,  mormot.core.base, mormot.core.data,mormot.core.variants,mormot.core.text;
{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

procedure Tdm_dev.DataModuleCreate(Sender: TObject);
begin
  SkinController._Load;
  FAdliStiller := TDictionary<TcxStyle, TdxNamedColorKind>.Create;
  FAdliYazilar := TDictionary<TcxStyle, TdxNamedColorKind>.Create;
  AdliStilleriTopla;   // TSkinRenk.Init'ten önce: Init ilk boyamayı tetikler
  TSkinRenk.OnChanged := SkinRenkUygula;
  TSkinRenk.Init;
end;

procedure Tdm_dev.DataModuleDestroy(Sender: TObject);
begin
  TSkinRenk.OnChanged := nil;
  FreeAndNil(FAdliStiller);
  FreeAndNil(FAdliYazilar);
  SkinController._Save;
end;




// Adlandırılmış zemin ya da yazı rengi (@Danger ...) taşıyan stilleri bir kez kaydeder: renk kodla atanınca adı
// kaybolur.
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
      if LStil.TextColorEx.NamedColor <> TdxNamedColorKind.Default then
        FAdliYazilar.Add(LStil, LStil.TextColorEx.NamedColor);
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
  for LCift in FAdliYazilar do
    LCift.Key.TextColor := TdxAlphaColors.ToColor(
      TdxColorData.Create(LCift.Value).GetDisplayAlphaColor(RootLookAndFeel.Painter.ActiveColorPalette));
end;

procedure Tdm_dev.SkinRenkUygula(Sender: TObject);
begin
  DefaultEditStyle.StyleFocused.Color := SkinRenk.Focus;
  DefaultEditStyle.StyleFocused.TextColor := SkinRenk.FocusText;
  AdliStilleriBoya;
  if Assigned(FOnStillerBoyandi) then
    FOnStillerBoyandi(Self);
end;

(* Stil_tel'in (eski adiyla Edit_tel) OnValidate isleyicisi KALDIRILDI: kosulsuz Error := True
   yapiyordu ve ValidationOptions varsayilani [evoRaiseException] oldugu icin
   HER numara bir istisnayla reddediliyordu (DxAuditTest T01). Eksik numarayi
   maskenin kendisi zaten reddediyor (T02 olcumu) - gercek bir dogrulama
   kaybolmadi. *)

end.
