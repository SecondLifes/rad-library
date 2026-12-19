unit rad.stilkatalog;

{ Kullanım: veri modülüne TRadStilKatalogu bırakılır, Repository stil deposuna bağlanır, Items'a stillerin açıklaması
  yazılır. Uygulama kullanıcının değerlerini Uygula ile verir; skin her boyandıktan sonra Boya çağrılır.

  Katalog stilin DFM'deki asıl durumunu (adlandırılmış renk dahil) Loaded'da kaydeder; boyarken önce asıl durumu
  (adlandırılmış renk aktif skin paletinden çözülerek) geri yazar, sonra kullanıcının değerlerini. Böylece "varsayılana
  dön" değeri silmekten ibarettir ve skin değişince kullanıcı değeri kaybolmaz. }

interface

uses
  System.Classes, System.SysUtils, System.Generics.Collections, Vcl.Graphics, cxStyles, dxCoreGraphics;

type
  /// <summary>Yazı tipi değeri. Ad boş, Boyut 0, Kalin ve Italik False ise değer yoktur (stilin kendi yazı tipi).</summary>
  TRadStilYazi = record
    Ad: string;
    Boyut: Integer;
    Kalin: Boolean;
    Italik: Boolean;
    function Bos: Boolean;
  end;

  /// <summary>Bir stilin kullanıcı değerleri; anahtar stilin Name'i. Renk '#RRGGBB' metni, boş = stilin kendi değeri.
  /// Dil bağımsızdır, olduğu gibi saklanır (Config).</summary>
  TRadStilDegeri = record
    Ad: string;
    Zemin: string;
    Yazi: string;
    Font: TRadStilYazi;
    function Bos: Boolean;
  end;

  TRadStilDegerleri = TArray<TRadStilDegeri>;

  TRadStilOgesi = class(TCollectionItem)
  private
    FStil: TcxStyle;
    FAciklama: string;
    FGrup: string;
    FDegistirilebilir: Boolean;
    procedure SetStil(const AValue: TcxStyle);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(ACollection: TCollection); override;
  published
    property Stil: TcxStyle read FStil write SetStil;
    property Aciklama: string read FAciklama write FAciklama;
    property Grup: string read FGrup write FGrup;
    property Degistirilebilir: Boolean read FDegistirilebilir write FDegistirilebilir default True;
  end;

  TRadStilOgeleri = class(TOwnedCollection)
  private
    function GetItem(AIndex: Integer): TRadStilOgesi;
  public
    function Add: TRadStilOgesi;
    property Items[AIndex: Integer]: TRadStilOgesi read GetItem; default;
  end;

  TRadStilKatalogu = class(TComponent)
  private type
    TAsil = class
      Degerler: TcxStyleValues;
      Zemin: TdxColorData;
      Yazi: TdxColorData;
      Font: TFont;
      destructor Destroy; override;
    end;
  private
    FRepository: TcxStyleRepository;
    FItems: TRadStilOgeleri;
    FAsil: TObjectDictionary<TcxStyle, TAsil>;
    FDegerler: TRadStilDegerleri;
    procedure SetRepository(const AValue: TcxStyleRepository);
    procedure SetItems(const AValue: TRadStilOgeleri);
    procedure AsilYaz(AStil: TcxStyle; AAsil: TAsil);
    procedure DegerYaz(AStil: TcxStyle; const ADeger: TRadStilDegeri);
    function StilBul(const AAd: string): TcxStyle;
  protected
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; AOperation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Repository'deki stillerin asıl durumunu kaydeder; yalnız ilk görülen stil için. Loaded çağırır;
    /// skin boyamasından önce çalışmalı (boyama adlandırılmış rengi düz renge çevirir).</summary>
    procedure Hazirla;
    /// <summary>Kullanıcı değerlerini saklar ve boyar. Değeri boş satır ve stil adı bulunmayan satır atlanır.</summary>
    procedure Uygula(const ADegerler: TRadStilDegerleri);
    /// <summary>Her stile asıl durumunu, ardından kullanıcı değerini yazar. Skin boyandıktan sonra çağrılır.</summary>
    procedure Boya;
    /// <summary>Repository'deki bütün TcxStyle'lar, depodaki sırayla.</summary>
    function Stiller: TArray<TcxStyle>;
    /// <summary>Stilin katalog öğesi; yoksa nil.</summary>
    function Oge(AStil: TcxStyle): TRadStilOgesi;
    /// <summary>Kullanıcıya görünen ad: katalogdaki açıklama, yoksa bileşen adı.</summary>
    function Aciklama(AStil: TcxStyle): string;
    function Grup(AStil: TcxStyle): string;
    function Degistirilebilir(AStil: TcxStyle): Boolean;
    /// <summary>Stilin şu anki kullanıcı değeri; yoksa yalnız Ad dolu boş değer.</summary>
    function Deger(AStil: TcxStyle): TRadStilDegeri;
    property Degerler: TRadStilDegerleri read FDegerler;
    /// <summary>'#RRGGBB'.</summary>
    class function RenkMetni(AColor: TColor): string; static;
    /// <summary>'#RRGGBB' metnini çözer; boş ya da bozuksa False.</summary>
    class function MetinRenk(const AMetin: string; out AColor: TColor): Boolean; static;
    /// <summary>Skin'in adlandırılmış rengi, aktif skin paletinden (paletsiz skinde DevExpress'in sabit tablosu).</summary>
    class function AdliRenk(AKind: TdxNamedColorKind): TColor; static;
    /// <summary>Adı verilen adlandırılmış renk ('Primary', 'Success' ...; büyük/küçük harf fark etmez).</summary>
    class function AdliRenkBul(const AAd: string; out AColor: TColor): Boolean; static;
  published
    property Repository: TcxStyleRepository read FRepository write SetRepository;
    property Items: TRadStilOgeleri read FItems write SetItems;
  end;

implementation

uses
  cxLookAndFeels;

{ TRadStilYazi }

function TRadStilYazi.Bos: Boolean;
begin
  Result := (Ad = '') and (Boyut <= 0) and not Kalin and not Italik;
end;

{ TRadStilDegeri }

function TRadStilDegeri.Bos: Boolean;
begin
  Result := (Zemin = '') and (Yazi = '') and Font.Bos;
end;

{ TRadStilOgesi }

constructor TRadStilOgesi.Create(ACollection: TCollection);
begin
  inherited;
  FDegistirilebilir := True;
end;

function TRadStilOgesi.GetDisplayName: string;
begin
  if FAciklama <> '' then
    Result := FAciklama
  else if FStil <> nil then
    Result := FStil.Name
  else
    Result := inherited GetDisplayName;
end;

procedure TRadStilOgesi.SetStil(const AValue: TcxStyle);
var
  LSahip: TPersistent;
begin
  if FStil = AValue then
    Exit;
  FStil := AValue;
  LSahip := Collection.Owner;
  if (AValue <> nil) and (LSahip is TComponent) then
    AValue.FreeNotification(TComponent(LSahip));
end;

{ TRadStilOgeleri }

function TRadStilOgeleri.Add: TRadStilOgesi;
begin
  Result := TRadStilOgesi(inherited Add);
end;

function TRadStilOgeleri.GetItem(AIndex: Integer): TRadStilOgesi;
begin
  Result := TRadStilOgesi(inherited Items[AIndex]);
end;

{ TRadStilKatalogu.TAsil }

destructor TRadStilKatalogu.TAsil.Destroy;
begin
  Font.Free;
  inherited;
end;

{ TRadStilKatalogu }

constructor TRadStilKatalogu.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TRadStilOgeleri.Create(Self, TRadStilOgesi);
  FAsil := TObjectDictionary<TcxStyle, TAsil>.Create([doOwnsValues]);
end;

destructor TRadStilKatalogu.Destroy;
begin
  FAsil.Free;
  FItems.Free;
  inherited;
end;

procedure TRadStilKatalogu.Loaded;
begin
  inherited;
  if not (csDesigning in ComponentState) then
    Hazirla;
end;

procedure TRadStilKatalogu.Notification(AComponent: TComponent; AOperation: TOperation);
var
  I: Integer;
begin
  inherited;
  if AOperation <> opRemove then
    Exit;
  if AComponent = FRepository then
    FRepository := nil;
  if AComponent is TcxStyle then
  begin
    FAsil.Remove(TcxStyle(AComponent));
    for I := 0 to FItems.Count - 1 do
      if FItems[I].FStil = AComponent then
        FItems[I].FStil := nil;
  end;
end;

procedure TRadStilKatalogu.SetItems(const AValue: TRadStilOgeleri);
begin
  FItems.Assign(AValue);
end;

procedure TRadStilKatalogu.SetRepository(const AValue: TcxStyleRepository);
begin
  if FRepository = AValue then
    Exit;
  FRepository := AValue;
  if AValue <> nil then
    AValue.FreeNotification(Self);
end;

procedure TRadStilKatalogu.Hazirla;
var
  LStil: TcxStyle;
  LAsil: TAsil;
begin
  for LStil in Stiller do
    if not FAsil.ContainsKey(LStil) then
    begin
      LAsil := TAsil.Create;
      LAsil.Degerler := LStil.AssignedValues;
      LAsil.Zemin := LStil.ColorEx.Data;
      LAsil.Yazi := LStil.TextColorEx.Data;
      LAsil.Font := TFont.Create;
      LAsil.Font.Assign(LStil.Font);
      FAsil.Add(LStil, LAsil);
      LStil.FreeNotification(Self);
    end;
end;

function TRadStilKatalogu.Stiller: TArray<TcxStyle>;
var
  I: Integer;
  LListe: TList<TcxStyle>;
begin
  if FRepository = nil then
    Exit(nil);
  LListe := TList<TcxStyle>.Create;
  try
    for I := 0 to FRepository.Count - 1 do
      if FRepository[I] is TcxStyle then
        LListe.Add(TcxStyle(FRepository[I]));
    Result := LListe.ToArray;
  finally
    LListe.Free;
  end;
end;

function TRadStilKatalogu.StilBul(const AAd: string): TcxStyle;
var
  LStil: TcxStyle;
begin
  for LStil in Stiller do
    if SameText(LStil.Name, AAd) then
      Exit(LStil);
  Result := nil;
end;

function TRadStilKatalogu.Oge(AStil: TcxStyle): TRadStilOgesi;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    if FItems[I].Stil = AStil then
      Exit(FItems[I]);
  Result := nil;
end;

function TRadStilKatalogu.Aciklama(AStil: TcxStyle): string;
var
  LOge: TRadStilOgesi;
begin
  LOge := Oge(AStil);
  if (LOge <> nil) and (LOge.Aciklama <> '') then
    Result := LOge.Aciklama
  else
    Result := AStil.Name;
end;

function TRadStilKatalogu.Grup(AStil: TcxStyle): string;
var
  LOge: TRadStilOgesi;
begin
  LOge := Oge(AStil);
  if LOge <> nil then
    Result := LOge.Grup
  else
    Result := '';
end;

function TRadStilKatalogu.Degistirilebilir(AStil: TcxStyle): Boolean;
var
  LOge: TRadStilOgesi;
begin
  LOge := Oge(AStil);
  Result := (LOge = nil) or LOge.Degistirilebilir;
end;

function TRadStilKatalogu.Deger(AStil: TcxStyle): TRadStilDegeri;
var
  LDeger: TRadStilDegeri;
begin
  for LDeger in FDegerler do
    if SameText(LDeger.Ad, AStil.Name) then
      Exit(LDeger);
  Result := Default(TRadStilDegeri);
  Result.Ad := AStil.Name;
end;

procedure TRadStilKatalogu.Uygula(const ADegerler: TRadStilDegerleri);
var
  LDeger: TRadStilDegeri;
  LStil: TcxStyle;
  LListe: TList<TRadStilDegeri>;
begin
  LListe := TList<TRadStilDegeri>.Create;
  try
    for LDeger in ADegerler do
    begin
      LStil := StilBul(LDeger.Ad);
      // Silinmiş ya da yeniden adlandırılmış stil sessizce atlanır; değiştirilemez stilin değeri uygulanmaz.
      if (LStil <> nil) and not LDeger.Bos and Degistirilebilir(LStil) then
        LListe.Add(LDeger);
    end;
    FDegerler := LListe.ToArray;
  finally
    LListe.Free;
  end;
  Boya;
end;

procedure TRadStilKatalogu.Boya;
var
  LStil: TcxStyle;
  LAsil: TAsil;
begin
  Hazirla;
  for LStil in Stiller do
    if FAsil.TryGetValue(LStil, LAsil) then
    begin
      AsilYaz(LStil, LAsil);
      DegerYaz(LStil, Deger(LStil));
    end;
end;

// Asıl durum: adlandırılmış renk aktif paletten çözülür (grid stil rengini paletsiz okur, dm.dev ile aynı neden),
// düz renk olduğu gibi yazılır; sonunda yalnız asılda atanmış değerler atanmış kalır.
procedure TRadStilKatalogu.AsilYaz(AStil: TcxStyle; AAsil: TAsil);
begin
  if AAsil.Zemin.ColorType = TdxColorType.NamedColor then
    AStil.Color := AdliRenk(TdxNamedColorKind(AAsil.Zemin.ColorValue))
  else
    AStil.ColorEx.Data := AAsil.Zemin;
  if AAsil.Yazi.ColorType = TdxColorType.NamedColor then
    AStil.TextColor := AdliRenk(TdxNamedColorKind(AAsil.Yazi.ColorValue))
  else
    AStil.TextColorEx.Data := AAsil.Yazi;
  AStil.Font := AAsil.Font;
  AStil.AssignedValues := AAsil.Degerler;
end;

procedure TRadStilKatalogu.DegerYaz(AStil: TcxStyle; const ADeger: TRadStilDegeri);
var
  LRenk: TColor;
  LFont: TFont;
  LYazi: TFontStyles;
begin
  if MetinRenk(ADeger.Zemin, LRenk) then
    AStil.Color := LRenk;
  if MetinRenk(ADeger.Yazi, LRenk) then
    AStil.TextColor := LRenk;
  if ADeger.Font.Bos then
    Exit;
  LFont := TFont.Create;
  try
    LFont.Assign(AStil.Font);
    if ADeger.Font.Ad <> '' then
      LFont.Name := ADeger.Font.Ad;
    if ADeger.Font.Boyut > 0 then
      LFont.Size := ADeger.Font.Boyut;
    LYazi := LFont.Style - [fsBold, fsItalic];
    if ADeger.Font.Kalin then
      Include(LYazi, fsBold);
    if ADeger.Font.Italik then
      Include(LYazi, fsItalic);
    LFont.Style := LYazi;
    AStil.Font := LFont;
  finally
    LFont.Free;
  end;
end;

class function TRadStilKatalogu.RenkMetni(AColor: TColor): string;
var
  LRgb: Integer;
begin
  LRgb := ColorToRGB(AColor);
  Result := Format('#%.2X%.2X%.2X', [LRgb and $FF, (LRgb shr 8) and $FF, (LRgb shr 16) and $FF]);
end;

class function TRadStilKatalogu.MetinRenk(const AMetin: string; out AColor: TColor): Boolean;
var
  LDeger: Integer;
begin
  AColor := clNone;
  Result := (Length(AMetin) = 7) and (AMetin[1] = '#') and TryStrToInt('$' + Copy(AMetin, 2, 6), LDeger);
  if Result then
    AColor := TColor(((LDeger and $FF) shl 16) or (LDeger and $FF00) or ((LDeger shr 16) and $FF));
end;

class function TRadStilKatalogu.AdliRenk(AKind: TdxNamedColorKind): TColor;
begin
  Result := TdxAlphaColors.ToColor(
    TdxColorData.Create(AKind).GetDisplayAlphaColor(RootLookAndFeel.Painter.ActiveColorPalette));
end;

class function TRadStilKatalogu.AdliRenkBul(const AAd: string; out AColor: TColor): Boolean;
var
  LTur: TdxNamedColorKind;
begin
  // TdxColorDataHelper.Names DevExpress 26.2.3'te "for internal use" ama public.
  for LTur := Succ(Low(TdxNamedColorKind)) to High(TdxNamedColorKind) do
    if SameText(TdxColorDataHelper.Names[LTur], AAd) then
    begin
      AColor := AdliRenk(LTur);
      Exit(True);
    end;
  AColor := clNone;
  Result := False;
end;

end.
