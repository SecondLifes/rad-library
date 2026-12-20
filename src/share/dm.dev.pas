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
    // Yüzde: en çok 4 ondalık, sondaki sıfırlar gösterilmez; yüzdenin şirket ayarı yok. erYuzde sınırsızdır (ÖTV
    // %100'ü aşabilir), erYuzde100 en çok 100'dür (iskonto, KDV).
    erYuzde: TcxEditRepositoryCurrencyItem;
    erYuzde100: TcxEditRepositoryCurrencyItem;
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
 uses rad,  mormot.core.base, mormot.core.data,mormot.core.variants,mormot.core.text, Vcl.Consts, cxEditConsts;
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

/// Navigatör ipuçları Türkçe. DFM'de kendi ipucu yazılmış düğme kendi metnini gösterir.
procedure NavigatorTurkcelestir;
begin
  cxSetResourceString(@cxNavigatorHint_First, 'İlk kayıt');
  cxSetResourceString(@cxNavigatorHint_Prior, 'Önceki kayıt');
  cxSetResourceString(@cxNavigatorHint_PriorPage, 'Önceki sayfa');
  cxSetResourceString(@cxNavigatorHint_Next, 'Sonraki kayıt');
  cxSetResourceString(@cxNavigatorHint_NextPage, 'Sonraki sayfa');
  cxSetResourceString(@cxNavigatorHint_Last, 'Son kayıt');
  cxSetResourceString(@cxNavigatorHint_Insert, 'Araya kayıt ekle');
  cxSetResourceString(@cxNavigatorHint_Append, 'Yeni kayıt');
  cxSetResourceString(@cxNavigatorHint_Delete, 'Kaydı sil');
  cxSetResourceString(@cxNavigatorHint_Edit, 'Düzenle');
  cxSetResourceString(@cxNavigatorHint_Post, 'Kaydet');
  cxSetResourceString(@cxNavigatorHint_Cancel, 'Vazgeç');
  cxSetResourceString(@cxNavigatorHint_Refresh, 'Yenile');
  cxSetResourceString(@cxNavigatorHint_SaveBookmark, 'Yer imi koy');
  cxSetResourceString(@cxNavigatorHint_GotoBookmark, 'Yer imine git');
  cxSetResourceString(@cxNavigatorHint_Filter, 'Süz');
end;

/// Mesaj kutusunun düğmeleri ve başlıkları Türkçe. Yalnız DevExpress'in dxMessageDlg'si okur
/// (cxGetResourceString); VCL'in MessageDlg'si Vcl.Consts'u doğrudan okur ve İngilizce kalır (Delphi 37.0).
procedure MesajTurkcelestir;
begin
  cxSetResourceString(@SMsgDlgYes, '&Evet');
  cxSetResourceString(@SMsgDlgNo, '&Hayır');
  cxSetResourceString(@SMsgDlgOK, 'Tamam');
  cxSetResourceString(@SMsgDlgCancel, 'Vazgeç');
  cxSetResourceString(@SMsgDlgAbort, '&Durdur');
  cxSetResourceString(@SMsgDlgRetry, '&Yeniden Dene');
  cxSetResourceString(@SMsgDlgIgnore, '&Yoksay');
  cxSetResourceString(@SMsgDlgAll, '&Tümü');
  cxSetResourceString(@SMsgDlgNoToAll, 'Tümüne H&ayır');
  cxSetResourceString(@SMsgDlgYesToAll, 'Tümüne E&vet');
  cxSetResourceString(@SMsgDlgHelp, '&Yardım');
  cxSetResourceString(@SMsgDlgClose, '&Kapat');
  cxSetResourceString(@SMsgDlgWarning, 'Uyarı');
  cxSetResourceString(@SMsgDlgError, 'Hata');
  cxSetResourceString(@SMsgDlgInformation, 'Bilgi');
  cxSetResourceString(@SMsgDlgConfirm, 'Onay');
end;

initialization
  NavigatorTurkcelestir;
  MesajTurkcelestir;

end.
