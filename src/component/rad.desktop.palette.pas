unit rad.desktop.palette;

(* The ERP desktop's colours as properties. A palette is a set of overrides on top of the theme:
   clDefault means "the theme decides", so an empty palette changes nothing. Colours only: the alpha
   of each role stays the theme's (hover stays see-through), except the box opacity and the title
   strip, which a custom colour makes solid. One role table drives the properties, the JSON and the
   editor rows. *)

interface

uses
  System.SysUtils,
  System.Classes,
  System.UITypes,
  Vcl.Graphics,
  rad.desktop.paint;

type
  TRadDeskPaletteRole = (prWallTop, prWallBottom, prWallGlow1, prWallGlow2, prWallText,
    prGroupBack, prGroupBorder, prGroupTitleBack, prGroupTitleText, prShadow,
    prText, prSubText, prHover, prFocus, prUp, prDown, prBroken,
    prAccent1, prAccent2, prAccent3, prAccent4, prAccent5, prAccent6, prAccent7, prAccent8);

  TRadDeskPaletteRoleInfo = record
    /// <summary>JSON key.</summary>
    Key: string;
    Caption: string;
    /// <summary>Editor group.</summary>
    Category: string;
  end;

  TRadDeskPalette = class(TPersistent)
  private
    FColors: array[TRadDeskPaletteRole] of TColor;
    FGroupOpacity: Integer;
    FOnChange: TNotifyEvent;
    function GetColor(AIndex: Integer): TColor;
    procedure SetColor(AIndex: Integer; AValue: TColor);
    function GetRoleColor(ARole: TRadDeskPaletteRole): TColor;
    procedure SetRoleColor(ARole: TRadDeskPaletteRole; AValue: TColor);
    procedure SetGroupOpacity(AValue: Integer);
    procedure Changed;
    procedure Reset;
  public
    constructor Create;
    procedure Assign(ASource: TPersistent); override;
    /// <summary>Every role back to clDefault.</summary>
    procedure Clear;
    function IsEmpty: Boolean;
    /// <summary>Lays the set roles over ATheme, keeping the theme's alpha per role.</summary>
    procedure ApplyTo(var ATheme: TRadDeskTheme);
    /// <summary>Takes every colour of ATheme: a custom palette starts from the current look.</summary>
    procedure LoadFromTheme(const ATheme: TRadDeskTheme);
    /// <summary>Only the set roles: {"wallTop":"#0B1E33","groupOpacity":200}.</summary>
    function ToJson: string;
    /// <summary>False (and an empty palette) for text that is not a JSON object.</summary>
    function FromJson(const AJson: string): Boolean;
    class function Info(ARole: TRadDeskPaletteRole): TRadDeskPaletteRoleInfo; static;
    property Colors[ARole: TRadDeskPaletteRole]: TColor read GetRoleColor write SetRoleColor;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  published
    property WallTop: TColor index Ord(prWallTop) read GetColor write SetColor default clDefault;
    property WallBottom: TColor index Ord(prWallBottom) read GetColor write SetColor default clDefault;
    property WallGlow1: TColor index Ord(prWallGlow1) read GetColor write SetColor default clDefault;
    property WallGlow2: TColor index Ord(prWallGlow2) read GetColor write SetColor default clDefault;
    /// <summary>Captions straight on the wallpaper (loose icons); Text is the one inside boxes.</summary>
    property WallText: TColor index Ord(prWallText) read GetColor write SetColor default clDefault;
    property GroupBack: TColor index Ord(prGroupBack) read GetColor write SetColor default clDefault;
    property GroupBorder: TColor index Ord(prGroupBorder) read GetColor write SetColor default clDefault;
    property GroupTitleBack: TColor index Ord(prGroupTitleBack) read GetColor write SetColor default clDefault;
    property GroupTitleText: TColor index Ord(prGroupTitleText) read GetColor write SetColor default clDefault;
    property Shadow: TColor index Ord(prShadow) read GetColor write SetColor default clDefault;
    property Text: TColor index Ord(prText) read GetColor write SetColor default clDefault;
    property SubText: TColor index Ord(prSubText) read GetColor write SetColor default clDefault;
    property Hover: TColor index Ord(prHover) read GetColor write SetColor default clDefault;
    property Focus: TColor index Ord(prFocus) read GetColor write SetColor default clDefault;
    property Up: TColor index Ord(prUp) read GetColor write SetColor default clDefault;
    property Down: TColor index Ord(prDown) read GetColor write SetColor default clDefault;
    property Broken: TColor index Ord(prBroken) read GetColor write SetColor default clDefault;
    property Accent1: TColor index Ord(prAccent1) read GetColor write SetColor default clDefault;
    property Accent2: TColor index Ord(prAccent2) read GetColor write SetColor default clDefault;
    property Accent3: TColor index Ord(prAccent3) read GetColor write SetColor default clDefault;
    property Accent4: TColor index Ord(prAccent4) read GetColor write SetColor default clDefault;
    property Accent5: TColor index Ord(prAccent5) read GetColor write SetColor default clDefault;
    property Accent6: TColor index Ord(prAccent6) read GetColor write SetColor default clDefault;
    property Accent7: TColor index Ord(prAccent7) read GetColor write SetColor default clDefault;
    property Accent8: TColor index Ord(prAccent8) read GetColor write SetColor default clDefault;
    /// <summary>Box (glass) opacity 0..255; -1 keeps the theme's.</summary>
    property GroupOpacity: Integer read FGroupOpacity write SetGroupOpacity default -1;
  end;

implementation

uses
  System.Math,
  mormot.core.base,
  mormot.core.unicode,
  mormot.core.variants;

const
  CWall = 'Duvar kağıdı';
  CBox = 'Kutu';
  CText = 'Yazı';
  CState = 'Etkileşim ve durum';
  CAccents = 'Grup renkleri';
  COpacityKey = 'groupOpacity';
  CSolid = $FF;
  CAccentCount = 8;
  CRoles: array[TRadDeskPaletteRole] of TRadDeskPaletteRoleInfo = (
    (Key: 'wallTop'; Caption: 'Üst renk'; Category: CWall),
    (Key: 'wallBottom'; Caption: 'Alt renk'; Category: CWall),
    (Key: 'wallGlow1'; Caption: '1. parıltı'; Category: CWall),
    (Key: 'wallGlow2'; Caption: '2. parıltı'; Category: CWall),
    (Key: 'wallText'; Caption: 'Masaüstü yazısı'; Category: CWall),
    (Key: 'groupBack'; Caption: 'Kutu zemini'; Category: CBox),
    (Key: 'groupBorder'; Caption: 'Kutu kenarı'; Category: CBox),
    (Key: 'groupTitleBack'; Caption: 'Başlık şeridi'; Category: CBox),
    (Key: 'groupTitleText'; Caption: 'Başlık yazısı'; Category: CBox),
    (Key: 'shadow'; Caption: 'Gölge'; Category: CBox),
    (Key: 'text'; Caption: 'Yazı'; Category: CText),
    (Key: 'subText'; Caption: 'İkincil yazı'; Category: CText),
    (Key: 'hover'; Caption: 'Üzerine gelme'; Category: CState),
    (Key: 'focus'; Caption: 'Odak'; Category: CState),
    (Key: 'up'; Caption: 'Yükseliş'; Category: CState),
    (Key: 'down'; Caption: 'Düşüş'; Category: CState),
    (Key: 'broken'; Caption: 'Bozuk kısayol'; Category: CState),
    (Key: 'accent1'; Caption: '1. renk'; Category: CAccents),
    (Key: 'accent2'; Caption: '2. renk'; Category: CAccents),
    (Key: 'accent3'; Caption: '3. renk'; Category: CAccents),
    (Key: 'accent4'; Caption: '4. renk'; Category: CAccents),
    (Key: 'accent5'; Caption: '5. renk'; Category: CAccents),
    (Key: 'accent6'; Caption: '6. renk'; Category: CAccents),
    (Key: 'accent7'; Caption: '7. renk'; Category: CAccents),
    (Key: 'accent8'; Caption: '8. renk'; Category: CAccents));

{ TRadDeskPalette }

constructor TRadDeskPalette.Create;
begin
  inherited Create;
  Reset;
end;

class function TRadDeskPalette.Info(ARole: TRadDeskPaletteRole): TRadDeskPaletteRoleInfo;
begin
  Result := CRoles[ARole];
end;

procedure TRadDeskPalette.Reset;
var
  LRole: TRadDeskPaletteRole;
begin
  for LRole := Low(TRadDeskPaletteRole) to High(TRadDeskPaletteRole) do
    FColors[LRole] := clDefault;
  FGroupOpacity := -1;
end;

procedure TRadDeskPalette.Changed;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TRadDeskPalette.Clear;
begin
  Reset;
  Changed;
end;

function TRadDeskPalette.IsEmpty: Boolean;
var
  LRole: TRadDeskPaletteRole;
begin
  for LRole := Low(TRadDeskPaletteRole) to High(TRadDeskPaletteRole) do
    if FColors[LRole] <> clDefault then
      Exit(False);
  Result := FGroupOpacity < 0;
end;

procedure TRadDeskPalette.Assign(ASource: TPersistent);
begin
  if not (ASource is TRadDeskPalette) then
  begin
    inherited Assign(ASource);
    Exit;
  end;
  FColors := TRadDeskPalette(ASource).FColors;
  FGroupOpacity := TRadDeskPalette(ASource).FGroupOpacity;
  Changed;
end;

function TRadDeskPalette.GetColor(AIndex: Integer): TColor;
begin
  Result := FColors[TRadDeskPaletteRole(AIndex)];
end;

procedure TRadDeskPalette.SetColor(AIndex: Integer; AValue: TColor);
begin
  SetRoleColor(TRadDeskPaletteRole(AIndex), AValue);
end;

function TRadDeskPalette.GetRoleColor(ARole: TRadDeskPaletteRole): TColor;
begin
  Result := FColors[ARole];
end;

procedure TRadDeskPalette.SetRoleColor(ARole: TRadDeskPaletteRole; AValue: TColor);
begin
  if AValue = clNone then
    AValue := clDefault;
  if FColors[ARole] = AValue then
    Exit;
  FColors[ARole] := AValue;
  Changed;
end;

procedure TRadDeskPalette.SetGroupOpacity(AValue: Integer);
begin
  AValue := EnsureRange(AValue, -1, CSolid);
  if FGroupOpacity = AValue then
    Exit;
  FGroupOpacity := AValue;
  Changed;
end;

procedure TRadDeskPalette.ApplyTo(var ATheme: TRadDeskTheme);

  // The role's colour with the alpha the theme gave that field.
  procedure Put(ARole: TRadDeskPaletteRole; var AField: Cardinal);
  begin
    if FColors[ARole] <> clDefault then
      AField := TRadDeskDraw.FromColor(FColors[ARole], Byte(AField shr 24));
  end;

var
  I: Integer;
begin
  Put(prWallTop, ATheme.WallTop);
  Put(prWallBottom, ATheme.WallBottom);
  Put(prWallGlow1, ATheme.WallGlow1);
  Put(prWallGlow2, ATheme.WallGlow2);
  Put(prGroupBack, ATheme.GlassTint);
  if FGroupOpacity >= 0 then
    ATheme.GlassTint := TRadDeskDraw.WithAlpha(ATheme.GlassTint, FGroupOpacity);
  Put(prGroupBorder, ATheme.GlassBorder);
  // These three are 0 in a theme (strip: tint with the group colour; texts: same as Text/Title).
  // A chosen colour is solid.
  if FColors[prGroupTitleBack] <> clDefault then
    ATheme.TitleBand := TRadDeskDraw.FromColor(FColors[prGroupTitleBack], CSolid);
  if FColors[prGroupTitleText] <> clDefault then
    ATheme.GroupTitle := TRadDeskDraw.FromColor(FColors[prGroupTitleText], CSolid);
  if FColors[prWallText] <> clDefault then
    ATheme.WallText := TRadDeskDraw.FromColor(FColors[prWallText], CSolid);
  Put(prShadow, ATheme.Shadow);
  Put(prText, ATheme.Text);
  Put(prSubText, ATheme.SubText);
  Put(prHover, ATheme.Hover);
  Put(prHover, ATheme.Pressed);
  Put(prFocus, ATheme.Focus);
  Put(prFocus, ATheme.DropTarget);
  Put(prUp, ATheme.Up);
  Put(prDown, ATheme.Down);
  Put(prBroken, ATheme.Broken);
  // A private copy: themes built from the same constructor may share the array.
  ATheme.Accents := Copy(ATheme.Accents);
  if Length(ATheme.Accents) < CAccentCount then
    SetLength(ATheme.Accents, CAccentCount);
  for I := 0 to CAccentCount - 1 do
    if FColors[TRadDeskPaletteRole(Ord(prAccent1) + I)] <> clDefault then
      ATheme.Accents[I] := TRadDeskDraw.FromColor(FColors[TRadDeskPaletteRole(Ord(prAccent1) + I)]);
end;

procedure TRadDeskPalette.LoadFromTheme(const ATheme: TRadDeskTheme);
var
  I: Integer;
begin
  FColors[prWallTop] := TRadDeskDraw.ToColor(ATheme.WallTop);
  FColors[prWallBottom] := TRadDeskDraw.ToColor(ATheme.WallBottom);
  FColors[prWallGlow1] := TRadDeskDraw.ToColor(ATheme.WallGlow1);
  FColors[prWallGlow2] := TRadDeskDraw.ToColor(ATheme.WallGlow2);
  FColors[prGroupBack] := TRadDeskDraw.ToColor(ATheme.GlassTint);
  FColors[prGroupBorder] := TRadDeskDraw.ToColor(ATheme.GlassBorder);
  if ATheme.TitleBand <> 0 then
    FColors[prGroupTitleBack] := TRadDeskDraw.ToColor(ATheme.TitleBand)
  else
    FColors[prGroupTitleBack] := clDefault;
  if ATheme.GroupTitle <> 0 then
    FColors[prGroupTitleText] := TRadDeskDraw.ToColor(ATheme.GroupTitle)
  else
    FColors[prGroupTitleText] := TRadDeskDraw.ToColor(ATheme.Title);
  if ATheme.WallText <> 0 then
    FColors[prWallText] := TRadDeskDraw.ToColor(ATheme.WallText)
  else
    FColors[prWallText] := TRadDeskDraw.ToColor(ATheme.Text);
  FColors[prShadow] := TRadDeskDraw.ToColor(ATheme.Shadow);
  FColors[prText] := TRadDeskDraw.ToColor(ATheme.Text);
  FColors[prSubText] := TRadDeskDraw.ToColor(ATheme.SubText);
  FColors[prHover] := TRadDeskDraw.ToColor(ATheme.Hover);
  FColors[prFocus] := TRadDeskDraw.ToColor(ATheme.Focus);
  FColors[prUp] := TRadDeskDraw.ToColor(ATheme.Up);
  FColors[prDown] := TRadDeskDraw.ToColor(ATheme.Down);
  FColors[prBroken] := TRadDeskDraw.ToColor(ATheme.Broken);
  for I := 0 to CAccentCount - 1 do
    if I < Length(ATheme.Accents) then
      FColors[TRadDeskPaletteRole(Ord(prAccent1) + I)] := TRadDeskDraw.ToColor(ATheme.Accents[I])
    else
      FColors[TRadDeskPaletteRole(Ord(prAccent1) + I)] := clDefault;
  FGroupOpacity := Integer(ATheme.GlassTint shr 24);
  Changed;
end;

function TRadDeskPalette.ToJson: string;
var
  LDoc: TDocVariantData;
  LRole: TRadDeskPaletteRole;
begin
  LDoc.InitFast(dvObject);
  for LRole := Low(TRadDeskPaletteRole) to High(TRadDeskPaletteRole) do
    if FColors[LRole] <> clDefault then
      LDoc.AddValue(StringToUtf8(CRoles[LRole].Key),
        Format('#%.6x', [TRadDeskDraw.FromColor(FColors[LRole]) and $FFFFFF]));
  if FGroupOpacity >= 0 then
    LDoc.AddValue(COpacityKey, FGroupOpacity);
  Result := Utf8ToString(LDoc.ToJson);
end;

function TRadDeskPalette.FromJson(const AJson: string): Boolean;
var
  LDoc: TDocVariantData;
  LRole: TRadDeskPaletteRole;
  LText: RawUtf8;
  LValue, LOpacity: Integer;
begin
  Reset;
  Result := True;
  if Trim(AJson) <> '' then
  begin
    Result := LDoc.InitJson(StringToUtf8(AJson), JSON_FAST) and (LDoc.Kind = dvObject);
    if Result then
    begin
      for LRole := Low(TRadDeskPaletteRole) to High(TRadDeskPaletteRole) do
        if LDoc.GetAsRawUtf8(StringToUtf8(CRoles[LRole].Key), LText) and (Length(LText) = 7) and
          (LText[1] = '#') and TryStrToInt('$' + Utf8ToString(Copy(LText, 2, 6)), LValue) then
          FColors[LRole] := TRadDeskDraw.ToColor(Cardinal(LValue));
      if LDoc.GetAsInteger(COpacityKey, LOpacity) then
        FGroupOpacity := EnsureRange(LOpacity, -1, CSolid);
    end;
  end;
  Changed;
end;

end.
