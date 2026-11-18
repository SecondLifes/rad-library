unit rad.desktop.theme;

(* Look of the ERP desktop (docs/specs/rad.desktop.md): theme record and GDI+ drawing, DevExpress skin
   colours and theme, the colour palette (every colour as a property) and wallpaper pictures. One unit for
   everything about how the desktop looks; the view only decides what to draw where. *)

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Types,
  System.UITypes,
  Vcl.Graphics,
  Winapi.GDIPAPI,
  Winapi.GDIPOBJ,
  System.Classes,
  dxCore,
  cxLookAndFeels,
  cxLookAndFeelPainters,
  rad.desktop.core;

// ===== rad.desktop.paint =====
(* Theme and GDI+ drawing primitives. RTL GDI+ (Winapi.GDIPOBJ): software rendering, no GPU, no extra DLL,
   the same on a shared RDS server. *)

type
  /// <summary>tkSkin: built from the application's DevExpress skin (rad.desktop.skin). tkCustom: the skin
  /// theme with the view's Palette (and the user's own palette) laid over it.</summary>
  TRadDeskThemeKind = (tkDark, tkLight, tkSkin, tkCustom);

  /// <summary>Colors are ARGB. Accents is the palette offered for groups.</summary>
  TRadDeskTheme = record
    Kind: TRadDeskThemeKind;
    WallTop: Cardinal;
    WallBottom: Cardinal;
    WallGlow1: Cardinal;
    WallGlow2: Cardinal;
    GlassTint: Cardinal;
    GlassBorder: Cardinal;
    GlassHighlight: Cardinal;
    Shadow: Cardinal;
    Title: Cardinal;
    Text: Cardinal;
    SubText: Cardinal;
    Hover: Cardinal;
    Pressed: Cardinal;
    Focus: Cardinal;
    DropTarget: Cardinal;
    Broken: Cardinal;
    Up: Cardinal;
    Down: Cardinal;
    /// <summary>Group title strip; 0 tints it with the group's own colour.</summary>
    TitleBand: Cardinal;
    /// <summary>Group title and count; 0 uses Title. Apart from Title, which widget values also use.</summary>
    GroupTitle: Cardinal;
    /// <summary>Text straight on the wallpaper (loose icons, hints); 0 uses Text. A dark wallpaper
    /// under light boxes needs both.</summary>
    WallText: Cardinal;
    Accents: TArray<Cardinal>;
    class function Dark: TRadDeskTheme; static;
    class function Light: TRadDeskTheme; static;
    /// <summary>tkSkin gives Dark here: this unit has no DevExpress; TRadDeskSkin.Theme builds it.</summary>
    class function ForKind(AKind: TRadDeskThemeKind): TRadDeskTheme; static;
    /// <summary>AColor, or the accent picked by AIndex when AColor is 0.</summary>
    function Accent(AColor: Cardinal; AIndex: Integer): Cardinal;
  end;

  /// <summary>Stateless GDI+ helpers. Every rectangle is in device pixels.</summary>
  TRadDeskDraw = class abstract
  public
    class function Argb(A, R, G, B: Byte): Cardinal; static; inline;
    class function WithAlpha(AColor: Cardinal; AAlpha: Byte): Cardinal; static; inline;
    /// <summary>Mixes toward white (AAmount &gt; 0) or black (&lt; 0), -1..1.</summary>
    class function Shade(AColor: Cardinal; AAmount: Single): Cardinal; static;
    class function FromColor(AColor: TColor; AAlpha: Byte = 255): Cardinal; static;
    class function ToColor(AArgb: Cardinal): TColor; static;
    class function RectF(const ARect: TRect): TGPRectF; static; inline;
    /// <summary>Caller frees.</summary>
    class function RoundPath(const ARect: TGPRectF; ARadius: Single): TGPGraphicsPath; static;
    class procedure FillRound(G: TGPGraphics; const ARect: TGPRectF; ARadius: Single; AColor: Cardinal); static;
    class procedure StrokeRound(G: TGPGraphics; const ARect: TGPRectF; ARadius, AWidth: Single;
      AColor: Cardinal); static;
    /// <summary>Soft shadow from stacked translucent rounded rectangles; cheap and DPI-proportional.</summary>
    class procedure Shadow(G: TGPGraphics; const ARect: TGPRectF; ARadius, ASize: Single; AColor: Cardinal); static;
    /// <summary>Frosted glass: blurred backdrop clipped to the shape, tint, highlight edge.</summary>
    class procedure Glass(G: TGPGraphics; ABackdrop: TGPBitmap; const ARect: TGPRectF; ARadius: Single;
      const ATheme: TRadDeskTheme; ATint: Cardinal); static;
    /// <summary>Vector folder: back tab and gradient front sheet in AColor.</summary>
    class procedure Folder(G: TGPGraphics; const ARect: TGPRectF; AColor: Cardinal); static;
    /// <summary>Rounded square with the first letter of ACaption: icon of a command without an image.</summary>
    class procedure Monogram(G: TGPGraphics; const ARect: TGPRectF; const ACaption: string;
      AColor: Cardinal; const AFontName: string); static;
    /// <summary>Three ascending bars: the dashboard glyph.</summary>
    class procedure Bars(G: TGPGraphics; const ARect: TGPRectF; AColor: Cardinal); static;
    class procedure Triangle(G: TGPGraphics; const ARect: TGPRectF; AUp: Boolean; AColor: Cardinal); static;
    /// <summary>Line + area chart of AValues inside ARect.</summary>
    class procedure Sparkline(G: TGPGraphics; const ARect: TGPRectF; const AValues: TArray<Double>;
      AColor: Cardinal); static;
    class procedure Text(G: TGPGraphics; const AText, AFontName: string; ASize: Single; AStyle: Integer;
      const ARect: TGPRectF; AColor: Cardinal; AAlign, ALineAlign: TStringAlignment; AWrap: Boolean); static;
    /// <summary>Largest size from AMax down to AMin at which AText, wrapped to AWidth, fits AHeight.</summary>
    class function FitWrapped(G: TGPGraphics; const AText, AFontName: string; AMax, AMin: Single;
      AStyle: Integer; AWidth, AHeight: Single): Single; static;
    /// <summary>One-line width of AText in pixels.</summary>
    class function TextWidth(G: TGPGraphics; const AText, AFontName: string; ASize: Single; AStyle: Integer): Single; static;
    /// <summary>Box that AText takes when drawn by Text wrapped, centred, from the top of ARect.</summary>
    class function TextBounds(G: TGPGraphics; const AText, AFontName: string; ASize: Single; AStyle: Integer;
      const ARect: TGPRectF): TGPRectF; static;
    /// <summary>Perceived brightness 0..255 of an ARGB colour.</summary>
    class function Luma(AArgb: Cardinal): Integer; static;
    /// <summary>Largest size from AMax down to AMin (step 1px) at which AText fits AWidth on one line.</summary>
    class function FitSize(G: TGPGraphics; const AText, AFontName: string; AMax, AMin: Single; AStyle: Integer;
      AWidth: Single): Single; static;
    /// <summary>User gradient: AColor1 (top) to AColor2 (bottom) with one soft glow of AColor1's light tone.</summary>
    class procedure Gradient(G: TGPGraphics; const ARect: TGPRectF; AColor1, AColor2: Cardinal); static;
    /// <summary>Procedural wallpaper: vertical gradient and two soft radial glows.</summary>
    class procedure Wallpaper(G: TGPGraphics; const ARect: TGPRectF; const ATheme: TRadDeskTheme); static;
    /// <summary>Blur by downscaling 1/AFactor and scaling back with bicubic filtering. Caller frees.</summary>
    class function Blurred(ASource: TGPBitmap; AFactor: Integer): TGPBitmap; static;
    /// <summary>Adds +-AAmount of fixed-seed noise to every channel of a pf32bit bitmap: breaks the
    /// visible steps (banding) of dark gradients. Same seed, same pixels: a rebuild does not shimmer.</summary>
    class procedure Dither(ABitmap: TBitmap; AAmount: Integer); static;
    /// <summary>Separable box blur of a pf32bit bitmap, APasses times (3 passes approximate a gaussian).</summary>
    class procedure BoxBlur(ABitmap: TBitmap; ARadius, APasses: Integer); static;
    /// <summary>Frosted backdrop: downscale by AFactor, box blur, scale back, dither. Caller frees.</summary>
    class function Frosted(ASource: TBitmap; AFactor, ARadius: Integer): TBitmap; static;
    /// <summary>Stretches ASmall over the whole of ATarget with bicubic filtering.</summary>
    class procedure ScaleUp(ASmall, ATarget: TBitmap); static;
    /// <summary>Anti-aliased, ClearType text, half-pixel offset.</summary>
    class procedure Prepare(G: TGPGraphics); static;
  end;

// ===== rad.desktop.skin =====
(* DevExpress skin colors for the ERP desktop. '@Primary', '@Danger'... resolve through the active
   skin palette the same way DevExpress controls resolve them, so a group or widget colored
   '@Danger' is the skin's own red, and follows the user when the skin or palette changes. *)

type
  /// <summary>One colour of a skin palette: its name ('Key Paint') and value.</summary>
  TRadDeskSkinColor = record
    Name: string;
    Color: TColor;
  end;

  TRadDeskSkin = class abstract
  public
    /// <summary>'@Primary'-style DevExpress names, '#RRGGBB', '#AARRGGBB' or 'clRed' to ARGB.
    /// False for '', 'clDefault' and unknown names: the caller keeps its own color.</summary>
    class function TryResolve(const AName: string; out AArgb: Cardinal): Boolean; static;
    /// <summary>ARGB of AName, or AFallback when it does not resolve.</summary>
    class function ColorOf(const AName: string; AFallback: Cardinal): Cardinal; static;
    /// <summary>Theme from the active skin and palette: wallpaper and title strip as its cxGroupBox
    /// paints body and caption, boxes and text from its content colours, groups and focus in one neutral
    /// grey (no accent). Without a skin, from the standard painter.</summary>
    class function Theme: TRadDeskTheme; overload; static;
    /// <summary>The same from a given painter.</summary>
    class function Theme(APainter: TcxCustomLookAndFeelPainter): TRadDeskTheme; overload; static;
    /// <summary>The active palette of the application skin, in palette order. Empty without a skin
    /// and for raster skins, which have no palette.</summary>
    class function PaletteColors: TArray<TRadDeskSkinColor>; overload; static;
    /// <summary>The same for any skin's painter, active or not.</summary>
    class function PaletteColors(APainter: TcxCustomLookAndFeelPainter): TArray<TRadDeskSkinColor>;
      overload; static;
    /// <summary>Fills a DevExpress Office colour gallery set with the skin's colours. Theme row (shown with
    /// lighter and darker shades): content, text, group box caption, wallpaper, selection and the five
    /// named colours. Standard row: the active palette's own colours, distinct ones first.</summary>
    class procedure FillGallery(var ASet: dxCore.TColors); static;
    /// <summary>'@Primary'... when AColor is exactly what that name shows in the current skin, else ''.</summary>
    class function NameOf(AColor: TColor): string; static;
  end;

  /// <summary>Calls OnChanged when the application skin, its palette or native style changes.</summary>
  TRadDeskSkinWatcher = class(TObject, IInterface, IcxLookAndFeelNotificationListener)
  private
    FOnChanged: TNotifyEvent;
    FRegistered: Boolean;
    function QueryInterface(const IID: TGUID; out Obj): HResult; stdcall;
    function _AddRef: Integer; stdcall;
    function _Release: Integer; stdcall;
    function GetObject: TObject;
    procedure MasterLookAndFeelChanged(Sender: TcxLookAndFeel; AChangedValues: TcxLookAndFeelValues);
    procedure MasterLookAndFeelDestroying(Sender: TcxLookAndFeel);
  public
    constructor Create(AOnChanged: TNotifyEvent);
    destructor Destroy; override;
  end;

// ===== rad.desktop.palette =====
(* The ERP desktop's colours as properties. A palette is a set of overrides on top of the theme:
   clDefault means "the theme decides", so an empty palette changes nothing. Colours only: the alpha
   of each role stays the theme's (hover stays see-through), except the box opacity and the title
   strip, which a custom colour makes solid. One role table drives the properties, the JSON and the
   editor rows. *)

type
  /// <summary>The order is the storage order of a saved template (ToValues): add new roles at the end
  /// only, or every saved template shifts by one.</summary>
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
    /// <summary>Compact form for templates: one TColor per role in role order, then the box opacity;
    /// -1 = the theme decides. [2132,45435,...,216]</summary>
    function ToValues: TArray<Integer>;
    /// <summary>Reads ToValues; a shorter array (saved before a role was added) leaves the rest to the theme.</summary>
    procedure FromValues(const AValues: TArray<Integer>);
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

// ===== rad.desktop.picture =====
(* Wallpaper and theme pictures of the ERP desktop. Raster files go through TWICImage (jpg, png, bmp,
   gif, tif, ico and whatever WIC codecs the machine has, e.g. webp); .svg goes through DevExpress
   TdxSmartImage, which renders the vector at the target size, so an SVG wallpaper is sharp at any
   resolution. A file that cannot be read gives nil, never an exception: the desktop falls back to its
   theme. Video (webm, mp4) is deliberately not supported: on a shared RDS server every frame of every
   user's desktop would travel over the network. *)

type
  TRadDeskPicture = class abstract
  public
    /// <summary>Caller frees; nil when the file is missing, unknown or broken.</summary>
    class function Load(const AFileName: string): TGraphic; static;
    /// <summary>True for an extension this unit can load.</summary>
    class function IsSupported(const AFileName: string): Boolean; static;
    /// <summary>Destination of a AWidth x AHeight picture in ATarget for AMode (pmTile: the first tile).</summary>
    class function Place(AWidth, AHeight: Integer; const ATarget: TRect; AMode: TRadDeskPictureMode): TRect; static;
    /// <summary>Draws AGraphic into ATarget of ACanvas by AMode; pmTile repeats it.</summary>
    class procedure Draw(ACanvas: TCanvas; AGraphic: TGraphic; const ATarget: TRect; AMode: TRadDeskPictureMode); static;
    /// <summary>Filter for an open dialog.</summary>
    class function DialogFilter: string; static;
  end;

implementation

uses
  System.Math,
  System.Generics.Collections,
  dxCoreGraphics,
  mormot.core.base,
  mormot.core.unicode,
  mormot.core.variants,
  dxGDIPlusClasses,
  dxSVGImage,
  dxSkinInfo,
  dxSkinsCore,
  cxGraphics,
  cxGeometry;

// ===== rad.desktop.paint =====

const
  CShadowSteps = 6;
  CMonogramFontRatio = 0.48;
  // Share of the font size a last text line may stick out below its rectangle and still be drawn.
  CLastLineSlack = 0.4;

{ TRadDeskTheme }

class function TRadDeskTheme.Dark: TRadDeskTheme;
begin
  Result := Default(TRadDeskTheme);
  Result.Kind := tkDark;
  Result.WallTop := $FF0B1E33;
  Result.WallBottom := $FF123A4E;
  Result.WallGlow1 := $802E7DD7;
  Result.WallGlow2 := $6024B39B;
  Result.GlassTint := $26FFFFFF;
  Result.GlassBorder := $40FFFFFF;
  Result.GlassHighlight := $30FFFFFF;
  Result.Shadow := $24000000;
  Result.Title := $FFF4F7FB;
  Result.Text := $FFEFF3F8;
  Result.SubText := $B0E2E8F0;
  Result.Hover := $2EFFFFFF;
  Result.Pressed := $46FFFFFF;
  Result.Focus := $FF7CC4FF;
  Result.DropTarget := $5A7CC4FF;
  Result.Broken := $FFFFB86B;
  Result.Up := $FF5BD69A;
  Result.Down := $FFFF7A85;
  Result.Accents := [$FF3B82F6, $FF10B981, $FFF59E0B, $FFEF4444, $FF8B5CF6, $FFEC4899,
    $FF14B8A6, $FF64748B];
end;

class function TRadDeskTheme.Light: TRadDeskTheme;
begin
  Result := Dark;
  Result.Kind := tkLight;
  Result.WallTop := $FFE8EFF8;
  Result.WallBottom := $FFD5E2F0;
  Result.WallGlow1 := $70A5C8FF;
  Result.WallGlow2 := $60B5F0DD;
  Result.GlassTint := $8CFFFFFF;
  Result.GlassBorder := $B0FFFFFF;
  Result.GlassHighlight := $C0FFFFFF;
  Result.Shadow := $161E3A5F;
  Result.Title := $FF16243A;
  Result.Text := $FF1B2A41;
  Result.SubText := $B0475569;
  Result.Hover := $1E1E3A5F;
  Result.Pressed := $301E3A5F;
  Result.Focus := $FF2563EB;
  Result.DropTarget := $402563EB;
  Result.Broken := $FFB45309;
  Result.Up := $FF15803D;
  Result.Down := $FFB91C1C;
end;

class function TRadDeskTheme.ForKind(AKind: TRadDeskThemeKind): TRadDeskTheme;
begin
  if AKind = tkLight then
    Result := Light
  else
    Result := Dark;
end;

function TRadDeskTheme.Accent(AColor: Cardinal; AIndex: Integer): Cardinal;
begin
  if (AColor <> 0) or (Length(Accents) = 0) then
    Result := AColor
  else
    Result := Accents[Abs(AIndex) mod Length(Accents)];
end;

{ TRadDeskDraw }

class function TRadDeskDraw.Argb(A, R, G, B: Byte): Cardinal;
begin
  Result := (Cardinal(A) shl 24) or (Cardinal(R) shl 16) or (Cardinal(G) shl 8) or B;
end;

class function TRadDeskDraw.WithAlpha(AColor: Cardinal; AAlpha: Byte): Cardinal;
begin
  Result := (AColor and $00FFFFFF) or (Cardinal(AAlpha) shl 24);
end;

class function TRadDeskDraw.Shade(AColor: Cardinal; AAmount: Single): Cardinal;

  function Mix(AChannel: Byte): Byte;
  begin
    if AAmount >= 0 then
      Result := Round(AChannel + (255 - AChannel) * Min(AAmount, 1))
    else
      Result := Round(AChannel * (1 + Max(AAmount, -1)));
  end;

begin
  Result := Argb(AColor shr 24, Mix(Byte(AColor shr 16)), Mix(Byte(AColor shr 8)), Mix(Byte(AColor)));
end;

class function TRadDeskDraw.FromColor(AColor: TColor; AAlpha: Byte): Cardinal;
var
  LRgb: Cardinal;
begin
  LRgb := Cardinal(ColorToRGB(AColor));
  Result := Argb(AAlpha, GetRValue(LRgb), GetGValue(LRgb), GetBValue(LRgb));
end;

class function TRadDeskDraw.ToColor(AArgb: Cardinal): TColor;
begin
  Result := TColor(RGB(Byte(AArgb shr 16), Byte(AArgb shr 8), Byte(AArgb)));
end;

class function TRadDeskDraw.RectF(const ARect: TRect): TGPRectF;
begin
  Result := MakeRect(Single(ARect.Left), ARect.Top, ARect.Width, ARect.Height);
end;

class function TRadDeskDraw.RoundPath(const ARect: TGPRectF; ARadius: Single): TGPGraphicsPath;
var
  D: Single;
begin
  Result := TGPGraphicsPath.Create;
  D := Min(ARadius * 2, Min(ARect.Width, ARect.Height));
  if D <= 1 then
  begin
    Result.AddRectangle(ARect);
    Exit;
  end;
  Result.AddArc(ARect.X, ARect.Y, D, D, 180, 90);
  Result.AddArc(ARect.X + ARect.Width - D, ARect.Y, D, D, 270, 90);
  Result.AddArc(ARect.X + ARect.Width - D, ARect.Y + ARect.Height - D, D, D, 0, 90);
  Result.AddArc(ARect.X, ARect.Y + ARect.Height - D, D, D, 90, 90);
  Result.CloseFigure;
end;

class procedure TRadDeskDraw.FillRound(G: TGPGraphics; const ARect: TGPRectF; ARadius: Single; AColor: Cardinal);
var
  LPath: TGPGraphicsPath;
  LBrush: TGPSolidBrush;
begin
  LPath := RoundPath(ARect, ARadius);
  try
    LBrush := TGPSolidBrush.Create(AColor);
    try
      G.FillPath(LBrush, LPath);
    finally
      LBrush.Free;
    end;
  finally
    LPath.Free;
  end;
end;

class procedure TRadDeskDraw.StrokeRound(G: TGPGraphics; const ARect: TGPRectF; ARadius, AWidth: Single;
  AColor: Cardinal);
var
  LPath: TGPGraphicsPath;
  LPen: TGPPen;
begin
  LPath := RoundPath(ARect, ARadius);
  try
    LPen := TGPPen.Create(AColor, AWidth);
    try
      G.DrawPath(LPen, LPath);
    finally
      LPen.Free;
    end;
  finally
    LPath.Free;
  end;
end;

class procedure TRadDeskDraw.Shadow(G: TGPGraphics; const ARect: TGPRectF; ARadius, ASize: Single;
  AColor: Cardinal);
var
  I: Integer;
  LStep: Single;
  LRect: TGPRectF;
begin
  LStep := ASize / CShadowSteps;
  for I := CShadowSteps downto 1 do
  begin
    LRect := MakeRect(ARect.X - I * LStep * 0.6, ARect.Y - I * LStep * 0.3 + ASize * 0.35,
      ARect.Width + I * LStep * 1.2, ARect.Height + I * LStep * 1.2);
    FillRound(G, LRect, ARadius + I * LStep, WithAlpha(AColor, Round((AColor shr 24) / I)));
  end;
end;

class procedure TRadDeskDraw.Glass(G: TGPGraphics; ABackdrop: TGPBitmap; const ARect: TGPRectF;
  ARadius: Single; const ATheme: TRadDeskTheme; ATint: Cardinal);
var
  LPath: TGPGraphicsPath;
  LTexture: TGPTextureBrush;
  LTop: TGPRectF;
begin
  LPath := RoundPath(ARect, ARadius);
  try
    if Assigned(ABackdrop) then
    begin
      LTexture := TGPTextureBrush.Create(ABackdrop, WrapModeClamp);
      try
        G.FillPath(LTexture, LPath);
      finally
        LTexture.Free;
      end;
    end;
  finally
    LPath.Free;
  end;
  FillRound(G, ARect, ARadius, ATint);
  LTop := MakeRect(ARect.X, ARect.Y, ARect.Width, Min(ARect.Height, ARadius * 3));
  FillRound(G, LTop, ARadius, WithAlpha(ATheme.GlassHighlight, (ATheme.GlassHighlight shr 24) div 3));
  StrokeRound(G, ARect, ARadius, 1, ATheme.GlassBorder);
end;

class procedure TRadDeskDraw.Folder(G: TGPGraphics; const ARect: TGPRectF; AColor: Cardinal);
var
  LTab, LBody: TGPRectF;
  LPath: TGPGraphicsPath;
  LBrush: TGPLinearGradientBrush;
  R: Single;
begin
  R := ARect.Width * 0.08;
  LTab := MakeRect(ARect.X, ARect.Y + ARect.Height * 0.10, ARect.Width * 0.46, ARect.Height * 0.30);
  FillRound(G, LTab, R, Shade(AColor, -0.25));
  FillRound(G, MakeRect(ARect.X, ARect.Y + ARect.Height * 0.20, ARect.Width, ARect.Height * 0.72), R,
    Shade(AColor, -0.18));
  LBody := MakeRect(ARect.X, ARect.Y + ARect.Height * 0.30, ARect.Width, ARect.Height * 0.62);
  LPath := RoundPath(LBody, R);
  try
    LBrush := TGPLinearGradientBrush.Create(LBody, Shade(AColor, 0.25), AColor, LinearGradientModeVertical);
    try
      G.FillPath(LBrush, LPath);
    finally
      LBrush.Free;
    end;
  finally
    LPath.Free;
  end;
  StrokeRound(G, LBody, R, 1, WithAlpha($FFFFFFFF, 70));
end;

class procedure TRadDeskDraw.Monogram(G: TGPGraphics; const ARect: TGPRectF; const ACaption: string;
  AColor: Cardinal; const AFontName: string);
var
  LPath: TGPGraphicsPath;
  LBrush: TGPLinearGradientBrush;
  LLetter: string;
begin
  LPath := RoundPath(ARect, ARect.Width * 0.24);
  try
    LBrush := TGPLinearGradientBrush.Create(ARect, Shade(AColor, 0.18), Shade(AColor, -0.12),
      LinearGradientModeForwardDiagonal);
    try
      G.FillPath(LBrush, LPath);
    finally
      LBrush.Free;
    end;
  finally
    LPath.Free;
  end;
  StrokeRound(G, ARect, ARect.Width * 0.24, 1, WithAlpha($FFFFFFFF, 60));
  LLetter := ACaption.Replace('&', '').Trim;
  if LLetter <> '' then
    LLetter := LLetter.Substring(0, 1).ToUpper;
  Text(G, LLetter, AFontName, ARect.Height * CMonogramFontRatio, Winapi.GDIPAPI.FontStyleBold, ARect, $FFFFFFFF,
    Winapi.GDIPAPI.StringAlignmentCenter, Winapi.GDIPAPI.StringAlignmentCenter, False);
end;

class procedure TRadDeskDraw.Bars(G: TGPGraphics; const ARect: TGPRectF; AColor: Cardinal);
var
  W: Single;
  I: Integer;
const
  CHeights: array[0..2] of Single = (0.45, 0.70, 1.0);
begin
  W := ARect.Width / 4;
  for I := 0 to 2 do
    FillRound(G, MakeRect(ARect.X + I * W * 1.4, ARect.Y + ARect.Height * (1 - CHeights[I]), W,
      ARect.Height * CHeights[I]), W * 0.25, Shade(AColor, 0.1 * I));
end;

class procedure TRadDeskDraw.Triangle(G: TGPGraphics; const ARect: TGPRectF; AUp: Boolean; AColor: Cardinal);
var
  LPoints: array[0..2] of TGPPointF;
  LBrush: TGPSolidBrush;
begin
  if AUp then
  begin
    LPoints[0] := MakePoint(ARect.X + ARect.Width / 2, ARect.Y);
    LPoints[1] := MakePoint(ARect.X + ARect.Width, ARect.Y + ARect.Height);
    LPoints[2] := MakePoint(ARect.X, ARect.Y + ARect.Height);
  end
  else
  begin
    LPoints[0] := MakePoint(ARect.X, ARect.Y);
    LPoints[1] := MakePoint(ARect.X + ARect.Width, ARect.Y);
    LPoints[2] := MakePoint(ARect.X + ARect.Width / 2, ARect.Y + ARect.Height);
  end;
  LBrush := TGPSolidBrush.Create(AColor);
  try
    G.FillPolygon(LBrush, PGPPointF(@LPoints[0]), 3);
  finally
    LBrush.Free;
  end;
end;

class procedure TRadDeskDraw.Sparkline(G: TGPGraphics; const ARect: TGPRectF; const AValues: TArray<Double>;
  AColor: Cardinal);
var
  LPoints: TArray<TGPPointF>;
  LLow, LHigh, LSpan: Double;
  I, N: Integer;
  LPen: TGPPen;
  LArea: TGPGraphicsPath;
  LBrush: TGPLinearGradientBrush;
begin
  N := Length(AValues);
  if N < 2 then
    Exit;
  LLow := MinValue(AValues);
  LHigh := MaxValue(AValues);
  LSpan := Max(LHigh - LLow, 1E-9);
  SetLength(LPoints, N);
  for I := 0 to N - 1 do
    LPoints[I] := MakePoint(ARect.X + ARect.Width * I / (N - 1),
      ARect.Y + ARect.Height * (1 - (AValues[I] - LLow) / LSpan));
  LArea := TGPGraphicsPath.Create;
  try
    LArea.AddLines(PGPPointF(@LPoints[0]), N);
    LArea.AddLine(LPoints[N - 1], MakePoint(ARect.X + ARect.Width, ARect.Y + ARect.Height));
    LArea.AddLine(MakePoint(ARect.X + ARect.Width, ARect.Y + ARect.Height), MakePoint(ARect.X, ARect.Y + ARect.Height));
    LArea.CloseFigure;
    LBrush := TGPLinearGradientBrush.Create(ARect, WithAlpha(AColor, 110), WithAlpha(AColor, 0),
      LinearGradientModeVertical);
    try
      G.FillPath(LBrush, LArea);
    finally
      LBrush.Free;
    end;
  finally
    LArea.Free;
  end;
  LPen := TGPPen.Create(AColor, 2);
  try
    G.DrawLines(LPen, PGPPointF(@LPoints[0]), N);
  finally
    LPen.Free;
  end;
end;

class procedure TRadDeskDraw.Text(G: TGPGraphics; const AText, AFontName: string; ASize: Single;
  AStyle: Integer; const ARect: TGPRectF; AColor: Cardinal; AAlign, ALineAlign: TStringAlignment;
  AWrap: Boolean);
var
  LFont: TGPFont;
  LFormat: TGPStringFormat;
  LBrush: TGPSolidBrush;
  LRect: TGPRectF;
begin
  if (AText = '') or (ASize <= 0) then
    Exit;
  // With whole lines only, a last line that is mostly inside still shows (it did before, a few pixels
  // cut); a line mostly outside is left out. Top-aligned text only: centring would shift.
  LRect := ARect;
  if AWrap and (ALineAlign = StringAlignmentNear) then
    LRect.Height := LRect.Height + ASize * CLastLineSlack;
  LFont := TGPFont.Create(AFontName, ASize, AStyle, UnitPixel);
  try
    // Whole lines only: a line that does not fit was drawn with its top half showing (48 px icons,
    // 14 px bold captions, 2026-11-19); the last whole line ends in an ellipsis instead.
    if AWrap then
      LFormat := TGPStringFormat.Create(StringFormatFlagsLineLimit)
    else
      LFormat := TGPStringFormat.Create(StringFormatFlagsNoWrap);
    try
      LFormat.SetAlignment(AAlign);
      LFormat.SetLineAlignment(ALineAlign);
      LFormat.SetTrimming(StringTrimmingEllipsisCharacter);
      LBrush := TGPSolidBrush.Create(AColor);
      try
        G.DrawString(AText, Length(AText), LFont, LRect, LFormat, LBrush);
      finally
        LBrush.Free;
      end;
    finally
      LFormat.Free;
    end;
  finally
    LFont.Free;
  end;
end;

class function TRadDeskDraw.TextBounds(G: TGPGraphics; const AText, AFontName: string; ASize: Single;
  AStyle: Integer; const ARect: TGPRectF): TGPRectF;
var
  LFont: TGPFont;
  LFormat: TGPStringFormat;
begin
  Result := MakeRect(ARect.X, ARect.Y, 0, 0);
  if (AText = '') or (ASize <= 0) then
    Exit;
  LFont := TGPFont.Create(AFontName, ASize, AStyle, UnitPixel);
  try
    LFormat := TGPStringFormat.Create(0);
    try
      LFormat.SetAlignment(StringAlignmentCenter);
      LFormat.SetLineAlignment(StringAlignmentNear);
      LFormat.SetTrimming(StringTrimmingEllipsisCharacter);
      G.MeasureString(AText, Length(AText), LFont, ARect, LFormat, Result);
    finally
      LFormat.Free;
    end;
  finally
    LFont.Free;
  end;
end;

class function TRadDeskDraw.Luma(AArgb: Cardinal): Integer;
begin
  Result := (299 * Integer((AArgb shr 16) and $FF) + 587 * Integer((AArgb shr 8) and $FF) +
    114 * Integer(AArgb and $FF)) div 1000;
end;

class function TRadDeskDraw.TextWidth(G: TGPGraphics; const AText, AFontName: string; ASize: Single;
  AStyle: Integer): Single;
var
  LFont: TGPFont;
  LBox: TGPRectF;
begin
  LFont := TGPFont.Create(AFontName, ASize, AStyle, UnitPixel);
  try
    G.MeasureString(AText, Length(AText), LFont, MakePoint(0.0, 0.0), LBox);
    Result := LBox.Width;
  finally
    LFont.Free;
  end;
end;

class function TRadDeskDraw.FitWrapped(G: TGPGraphics; const AText, AFontName: string; AMax, AMin: Single;
  AStyle: Integer; AWidth, AHeight: Single): Single;
var
  LFont: TGPFont;
  LFormat: TGPStringFormat;
  LBox: TGPRectF;
begin
  Result := AMax;
  LFormat := TGPStringFormat.Create(0);
  try
    while Result > AMin do
    begin
      LFont := TGPFont.Create(AFontName, Result, AStyle, UnitPixel);
      try
        G.MeasureString(AText, Length(AText), LFont, MakeRect(0.0, 0, AWidth, 10000), LFormat, LBox);
      finally
        LFont.Free;
      end;
      if LBox.Height <= AHeight then
        Exit;
      Result := Result - 0.5;
    end;
  finally
    LFormat.Free;
  end;
  Result := AMin;
end;

class function TRadDeskDraw.FitSize(G: TGPGraphics; const AText, AFontName: string; AMax, AMin: Single;
  AStyle: Integer; AWidth: Single): Single;
begin
  Result := AMax;
  while Result > AMin do
  begin
    if TextWidth(G, AText, AFontName, Result, AStyle) <= AWidth then
      Exit;
    Result := Result - 1;
  end;
  Result := AMin;
end;

procedure Glow(G: TGPGraphics; CX, CY, R: Single; AColor: Cardinal);
var
  LPath: TGPGraphicsPath;
  LBrush: TGPPathGradientBrush;
  LCount: Integer;
  LSurround: TGPColor;
begin
  LPath := TGPGraphicsPath.Create;
  try
    LPath.AddEllipse(CX - R, CY - R, R * 2, R * 2);
    LBrush := TGPPathGradientBrush.Create(LPath);
    try
      LBrush.SetCenterColor(AColor);
      LSurround := TRadDeskDraw.WithAlpha(AColor, 0);
      LCount := 1;
      LBrush.SetSurroundColors(@LSurround, LCount);
      G.FillPath(LBrush, LPath);
    finally
      LBrush.Free;
    end;
  finally
    LPath.Free;
  end;
end;

class procedure TRadDeskDraw.Wallpaper(G: TGPGraphics; const ARect: TGPRectF; const ATheme: TRadDeskTheme);
var
  LBrush: TGPLinearGradientBrush;
  LSide: Single;
begin
  LBrush := TGPLinearGradientBrush.Create(MakeRect(ARect.X, ARect.Y - 1, ARect.Width, ARect.Height + 2),
    ATheme.WallTop, ATheme.WallBottom, LinearGradientModeVertical);
  try
    G.FillRectangle(LBrush, ARect);
  finally
    LBrush.Free;
  end;
  LSide := Max(ARect.Width, ARect.Height);
  Glow(G, ARect.X + ARect.Width * 0.78, ARect.Y + ARect.Height * 0.18, LSide * 0.55, ATheme.WallGlow1);
  Glow(G, ARect.X + ARect.Width * 0.12, ARect.Y + ARect.Height * 0.95, LSide * 0.45, ATheme.WallGlow2);
end;

class procedure TRadDeskDraw.Gradient(G: TGPGraphics; const ARect: TGPRectF; AColor1, AColor2: Cardinal);
var
  LBrush: TGPLinearGradientBrush;
begin
  LBrush := TGPLinearGradientBrush.Create(MakeRect(ARect.X, ARect.Y - 1, ARect.Width, ARect.Height + 2),
    WithAlpha(AColor1, 255), WithAlpha(AColor2, 255), LinearGradientModeVertical);
  try
    G.FillRectangle(LBrush, ARect);
  finally
    LBrush.Free;
  end;
  Glow(G, ARect.X + ARect.Width * 0.8, ARect.Y + ARect.Height * 0.15, Max(ARect.Width, ARect.Height) * 0.5,
    WithAlpha(Shade(AColor1, 0.35), 70));
end;

class function TRadDeskDraw.Blurred(ASource: TGPBitmap; AFactor: Integer): TGPBitmap;
var
  LSmall: TGPBitmap;
  G: TGPGraphics;
  W, H: Integer;
begin
  W := Max(1, Integer(ASource.GetWidth) div Max(1, AFactor));
  H := Max(1, Integer(ASource.GetHeight) div Max(1, AFactor));
  LSmall := TGPBitmap.Create(W, H, PixelFormat32bppARGB);
  try
    G := TGPGraphics.Create(LSmall);
    try
      G.SetInterpolationMode(InterpolationModeHighQualityBilinear);
      G.DrawImage(ASource, 0, 0, W, H);
    finally
      G.Free;
    end;
    Result := TGPBitmap.Create(Integer(ASource.GetWidth), Integer(ASource.GetHeight), PixelFormat32bppARGB);
    G := TGPGraphics.Create(Result);
    try
      G.SetInterpolationMode(InterpolationModeHighQualityBicubic);
      G.SetPixelOffsetMode(PixelOffsetModeHalf);
      G.DrawImage(LSmall, MakeRect(-1.0, -1.0, ASource.GetWidth + 2, ASource.GetHeight + 2),
        0, 0, W, H, UnitPixel);
    finally
      G.Free;
    end;
  finally
    LSmall.Free;
  end;
end;

type
  TBgra = packed record
    B, G, R, A: Byte;
  end;
  PBgra = ^TBgra;

class procedure TRadDeskDraw.Dither(ABitmap: TBitmap; AAmount: Integer);
var
  X, Y, LNoise: Integer;
  LSeed: Cardinal;
  P: PBgra;

  function Clip(AValue: Integer): Byte; inline;
  begin
    if AValue < 0 then
      Result := 0
    else if AValue > 255 then
      Result := 255
    else
      Result := AValue;
  end;

begin
  if (AAmount <= 0) or (ABitmap.PixelFormat <> pf32bit) then
    Exit;
  LSeed := $2545F491;
  for Y := 0 to ABitmap.Height - 1 do
  begin
    P := ABitmap.ScanLine[Y];
    for X := 0 to ABitmap.Width - 1 do
    begin
      // Two uniform draws make a triangular distribution: noise the eye does not see as grain.
      // Wraps mod 2^32 in 64-bit math: hosts build with overflow checks ({$Q+}).
      LSeed := Cardinal((UInt64(LSeed) * 1664525 + 1013904223) and $FFFFFFFF);
      LNoise := Integer((LSeed shr 24) mod Cardinal(AAmount + 1)) + Integer((LSeed shr 16) and $FF) mod (AAmount + 1)
        - AAmount;
      P^.B := Clip(P^.B + LNoise);
      P^.G := Clip(P^.G + LNoise);
      P^.R := Clip(P^.R + LNoise);
      Inc(P);
    end;
  end;
end;

procedure BlurLine(ASrc, ADst: PBgra; ACount, AStride, ARadius: Integer);
var
  I, LLeft, LRight, LWidth: Integer;
  SB, SG, SR: Integer;

  function At(AIndex: Integer): PBgra;
  begin
    Result := PBgra(NativeInt(ASrc) + NativeInt(EnsureRange(AIndex, 0, ACount - 1)) * AStride);
  end;

begin
  SB := 0;
  SG := 0;
  SR := 0;
  for I := -ARadius to ARadius do
  begin
    Inc(SB, At(I)^.B);
    Inc(SG, At(I)^.G);
    Inc(SR, At(I)^.R);
  end;
  LWidth := 2 * ARadius + 1;
  for I := 0 to ACount - 1 do
  begin
    PBgra(NativeInt(ADst) + NativeInt(I) * AStride)^.B := SB div LWidth;
    PBgra(NativeInt(ADst) + NativeInt(I) * AStride)^.G := SG div LWidth;
    PBgra(NativeInt(ADst) + NativeInt(I) * AStride)^.R := SR div LWidth;
    PBgra(NativeInt(ADst) + NativeInt(I) * AStride)^.A := 255;
    LLeft := I - ARadius;
    LRight := I + ARadius + 1;
    Inc(SB, At(LRight)^.B - At(LLeft)^.B);
    Inc(SG, At(LRight)^.G - At(LLeft)^.G);
    Inc(SR, At(LRight)^.R - At(LLeft)^.R);
  end;
end;

class procedure TRadDeskDraw.BoxBlur(ABitmap: TBitmap; ARadius, APasses: Integer);
var
  LTemp: TArray<TBgra>;
  LPass, X, Y, W, H, LStride: Integer;
  LBase: PBgra;
begin
  W := ABitmap.Width;
  H := ABitmap.Height;
  if (ARadius <= 0) or (W < 2) or (H < 2) or (ABitmap.PixelFormat <> pf32bit) then
    Exit;
  // ScanLine[H-1] is the lowest address of a bottom-up DIB; rows are W*4 bytes apart, no padding at 32 bpp.
  LBase := ABitmap.ScanLine[H - 1];
  LStride := W * SizeOf(TBgra);
  SetLength(LTemp, W * H);
  for LPass := 1 to APasses do
  begin
    for Y := 0 to H - 1 do
      BlurLine(PBgra(NativeInt(LBase) + NativeInt(Y) * LStride), @LTemp[Y * W], W, SizeOf(TBgra), ARadius);
    for X := 0 to W - 1 do
      BlurLine(@LTemp[X], PBgra(NativeInt(LBase) + NativeInt(X) * SizeOf(TBgra)), H, LStride, ARadius);
  end;
end;

class function TRadDeskDraw.Frosted(ASource: TBitmap; AFactor, ARadius: Integer): TBitmap;
var
  LSmall: TBitmap;
  W, H: Integer;
begin
  AFactor := Max(1, AFactor);
  W := Max(2, ASource.Width div AFactor);
  H := Max(2, ASource.Height div AFactor);
  LSmall := TBitmap.Create;
  try
    LSmall.PixelFormat := pf32bit;
    LSmall.SetSize(W, H);
    SetStretchBltMode(LSmall.Canvas.Handle, HALFTONE);
    StretchBlt(LSmall.Canvas.Handle, 0, 0, W, H, ASource.Canvas.Handle, 0, 0, ASource.Width, ASource.Height, SRCCOPY);
    BoxBlur(LSmall, ARadius, 3);
    Result := TBitmap.Create;
    try
      Result.PixelFormat := pf32bit;
      Result.SetSize(ASource.Width, ASource.Height);
      ScaleUp(LSmall, Result);
      Dither(Result, 2);
    except
      Result.Free;
      raise;
    end;
  finally
    LSmall.Free;
  end;
end;

class procedure TRadDeskDraw.ScaleUp(ASmall, ATarget: TBitmap);
var
  G: TGPGraphics;
  LImage: TGPBitmap;
begin
  // GDI+ bicubic up-scaling keeps the blurred colours smooth; GDI HALFTONE would show blocks.
  LImage := TGPBitmap.Create(ASmall.Handle, 0);
  try
    G := TGPGraphics.Create(ATarget.Canvas.Handle);
    try
      G.SetInterpolationMode(InterpolationModeHighQualityBicubic);
      G.SetPixelOffsetMode(PixelOffsetModeHalf);
      G.DrawImage(LImage, MakeRect(0.0, 0, ATarget.Width, ATarget.Height), -0.5, -0.5, ASmall.Width,
        ASmall.Height, UnitPixel);
    finally
      G.Free;
    end;
  finally
    LImage.Free;
  end;
end;

class procedure TRadDeskDraw.Prepare(G: TGPGraphics);
begin
  G.SetSmoothingMode(SmoothingModeAntiAlias);
  G.SetTextRenderingHint(TextRenderingHintClearTypeGridFit);
  G.SetPixelOffsetMode(PixelOffsetModeHalf);
  G.SetCompositingQuality(CompositingQualityHighQuality);
end;

// ===== rad.desktop.skin =====

const
  CDarkLuma = 128;
  // As many group colours as the palette has rows (CAccentCount further down).
  CSkinGroupColors = 8;
  CGlow1Alpha = $44;
  CGlow2Alpha = $2C;
  CHexRgb = 6;
  CHexArgb = 8;

function Luma(AArgb: Cardinal): Integer;
begin
  Result := (299 * Integer((AArgb shr 16) and $FF) + 587 * Integer((AArgb shr 8) and $FF) +
    114 * Integer(AArgb and $FF)) div 1000;
end;

// TdxColorDataHelper/TdxColorData are marked "for internal use", but they are what DevExpress's own
// color editor uses, so '@Warning' looks the same here as in a cxLabel. A change shows as a compile error.
function TryNamed(const APalette: IdxColorPalette; const AName: string; out AArgb: Cardinal): Boolean;
var
  LKind: TdxNamedColorKind;
  LColor: TdxAlphaColor;
begin
  for LKind := Succ(Low(TdxNamedColorKind)) to High(TdxNamedColorKind) do
    if SameText(TdxColorDataHelper.Names[LKind], AName) then
    begin
      LColor := TdxColorData.Create(LKind).GetDisplayAlphaColor(APalette);
      Result := TdxAlphaColors.IsValid(LColor);
      // Not ToArgb: measured, it swaps red and blue for GDI+ (clRed came out $FF0000FF).
      if Result then
        AArgb := TRadDeskDraw.FromColor(TdxAlphaColors.ToColor(LColor), TdxAlphaColors.Alpha(LColor));
      Exit;
    end;
  Result := False;
end;

function TryHex(const AHex: string; out AArgb: Cardinal): Boolean;
var
  LValue: Integer;
begin
  Result := ((Length(AHex) = CHexRgb) or (Length(AHex) = CHexArgb)) and TryStrToInt('$' + AHex, LValue);
  if not Result then
    Exit;
  AArgb := Cardinal(LValue);
  if Length(AHex) = CHexRgb then
    AArgb := AArgb or $FF000000;
end;

function TryIdent(const AName: string; out AArgb: Cardinal): Boolean;
var
  LColor: Integer;
begin
  Result := IdentToColor(AName, LColor) and (TColor(LColor) <> clDefault) and (TColor(LColor) <> clNone);
  if Result then
    AArgb := TRadDeskDraw.FromColor(ColorToRGB(TColor(LColor)));
end;

{ TRadDeskSkin }

class function TRadDeskSkin.TryResolve(const AName: string; out AArgb: Cardinal): Boolean;
var
  LName: string;
begin
  AArgb := 0;
  LName := Trim(AName);
  if (LName = '') or SameText(LName, RAD_DESK_COLOR_DEFAULT) then
    Exit(False);
  case LName[1] of
    '@': Result := TryNamed(RootLookAndFeel.Painter.ActiveColorPalette, Copy(LName, 2, MaxInt), AArgb);
    '#': Result := TryHex(Copy(LName, 2, MaxInt), AArgb);
  else
    Result := TryIdent(LName, AArgb);
  end;
end;

class function TRadDeskSkin.ColorOf(const AName: string; AFallback: Cardinal): Cardinal;
begin
  if not TryResolve(AName, Result) then
    Result := AFallback;
end;

// The colour APainter paints in the middle of a group box caption (ACaption) or body, 0 when it paints
// nothing there (a skinless painter leaves the box to its parent). Measured: WXI's DefaultHeaderColor is
// $AFAFAF while its caption on screen is $FAFAFA, so the colour is read from the drawing.
function GroupBoxColor(APainter: TcxCustomLookAndFeelPainter; ACaption: Boolean): Cardinal;
const
  CWidth = 200;
  CHeight = 40;
  CEmpty = clFuchsia;
var
  LBmp: TcxBitmap;
  LColor: TColor;
begin
  LBmp := TcxBitmap.CreateSize(CWidth, CHeight, pf24bit);
  try
    LBmp.cxCanvas.FillRect(Rect(0, 0, CWidth, CHeight), CEmpty);
    if ACaption then
      APainter.DrawGroupBoxCaption(LBmp.cxCanvas, Rect(0, 0, CWidth, CHeight), cxNullRect, cxgpTop)
    else
      APainter.DrawGroupBoxContent(LBmp.cxCanvas, Rect(0, 0, CWidth, CHeight), cxgpTop);
    LColor := LBmp.Canvas.Pixels[CWidth div 2, CHeight div 2];
  finally
    LBmp.Free;
  end;
  if LColor = CEmpty then
    Result := 0
  else
    Result := TRadDeskDraw.FromColor(ColorToRGB(LColor));
end;

// A painter colour as ARGB; AFallback when the painter has none.
function PainterColor(AColor: TColor; AFallback: Cardinal): Cardinal;
begin
  if (AColor = clDefault) or (AColor = clNone) then
    Result := AFallback
  else
    Result := TRadDeskDraw.FromColor(ColorToRGB(AColor));
end;

// Where the skin's colours go: group box body -> wallpaper; content colour -> boxes; content text ->
// hover and press, darkened or lightened. No accent is mixed into a surface: with TheBezier's
// "Blackberry Shake" palette (@Primary $F95959) that made the whole desktop pink.
procedure SkinSurfaces(var ATheme: TRadDeskTheme; ASurface, AContent, AText: Cardinal; ADark: Boolean);
begin
  ATheme.WallTop := ASurface;
  if ADark then
  begin
    ATheme.WallBottom := TRadDeskDraw.Shade(ASurface, -0.3);
    ATheme.GlassTint := TRadDeskDraw.WithAlpha(TRadDeskDraw.Shade(AContent, 0.1), $E0);
    ATheme.GlassBorder := TRadDeskDraw.WithAlpha(AText, $38);
    ATheme.GlassHighlight := TRadDeskDraw.WithAlpha(AText, $20);
  end
  else
  begin
    // Near-opaque boxes and a firmer shadow: on a white skin the groups must stand off the wallpaper.
    ATheme.WallBottom := TRadDeskDraw.Shade(ASurface, -0.06);
    ATheme.GlassTint := TRadDeskDraw.WithAlpha(AContent, $E8);
    ATheme.GlassBorder := TRadDeskDraw.WithAlpha(TRadDeskDraw.Shade(AContent, -0.22), $E0);
    ATheme.GlassHighlight := TRadDeskDraw.WithAlpha(AContent, $F0);
    ATheme.Shadow := $34000000;
  end;
  // Neutral glows: a lighter and a darker patch of the wallpaper itself. A user palette can colour them.
  ATheme.WallGlow1 := TRadDeskDraw.WithAlpha(TRadDeskDraw.Shade(ASurface, 0.5), CGlow1Alpha);
  ATheme.WallGlow2 := TRadDeskDraw.WithAlpha(TRadDeskDraw.Shade(ASurface, -0.15), CGlow2Alpha);
  ATheme.Hover := TRadDeskDraw.WithAlpha(AText, $18);
  ATheme.Pressed := TRadDeskDraw.WithAlpha(AText, $30);
  ATheme.DropTarget := TRadDeskDraw.WithAlpha(AText, $28);
end;

// A named colour as APainter's skin shows it, whether or not that skin is the active one.
function NamedIn(APainter: TcxCustomLookAndFeelPainter; const AName: string; AFallback: Cardinal): Cardinal;
begin
  if not TryNamed(APainter.ActiveColorPalette, Copy(AName, 2, MaxInt), Result) then
    Result := AFallback;
end;

class function TRadDeskSkin.Theme: TRadDeskTheme;
begin
  Result := Theme(RootLookAndFeel.Painter);
end;

class function TRadDeskSkin.PaletteColors: TArray<TRadDeskSkinColor>;
begin
  Result := PaletteColors(RootLookAndFeel.Painter);
end;

// GetPainterData sits in a "for internal use" region, but DevExpress's own how-to (docs 150044) reads
// skin data through it. A change shows as a compile error.
class function TRadDeskSkin.PaletteColors(APainter: TcxCustomLookAndFeelPainter): TArray<TRadDeskSkinColor>;
var
  LInfo: TdxSkinInfo;
  LPalette: TdxSkinColorPalette;
  I: Integer;
begin
  Result := nil;
  if (APainter = nil) or not APainter.GetPainterData(LInfo) then
    Exit;
  LPalette := LInfo.Skin.ActiveColorPalette;
  if LPalette = nil then
    Exit;
  SetLength(Result, LPalette.Count);
  for I := 0 to LPalette.Count - 1 do
  begin
    Result[I].Name := LPalette[I].Name;
    Result[I].Color := LPalette[I].Value;
  end;
end;

// Group colour and focus ring of the skin theme: one neutral grey, the text colour on a light skin and a
// lightened content colour on a dark one (dark text would vanish there). User decision 2026-11-15: no
// accent on the desktop by default; @Primary tinted tiles pink under "Blackberry Shake". A group gets a
// colour only when the user gives it one; the trend colours keep their meaning.
procedure SkinStates(var ATheme: TRadDeskTheme; APainter: TcxCustomLookAndFeelPainter;
  AContent, AText: Cardinal; ADark: Boolean);
var
  LNeutral: Cardinal;
  I: Integer;
begin
  if ADark then
    LNeutral := TRadDeskDraw.Shade(AContent, 0.35)
  else
    LNeutral := AText;
  ATheme.Focus := LNeutral;
  ATheme.Up := NamedIn(APainter, '@Success', ATheme.Up);
  ATheme.Down := NamedIn(APainter, '@Danger', ATheme.Down);
  ATheme.Broken := NamedIn(APainter, '@Warning', ATheme.Broken);
  SetLength(ATheme.Accents, CSkinGroupColors);
  for I := 0 to CSkinGroupColors - 1 do
    ATheme.Accents[I] := LNeutral;
end;

class function TRadDeskSkin.Theme(APainter: TcxCustomLookAndFeelPainter): TRadDeskTheme;
var
  LContent, LText, LSurface, LCaption: Cardinal;
  LDark: Boolean;
begin
  LContent := PainterColor(APainter.DefaultContentColor, $FFFFFFFF);
  LText := PainterColor(APainter.DefaultContentTextColor, $FF000000);
  LDark := Luma(LContent) < CDarkLuma;
  if LDark then
    Result := TRadDeskTheme.Dark
  else
    Result := TRadDeskTheme.Light;
  Result.Kind := tkSkin;
  LSurface := GroupBoxColor(APainter, False);
  if LSurface = 0 then
    LSurface := PainterColor(APainter.DefaultHeaderColor, LContent);
  LCaption := GroupBoxColor(APainter, True);
  if LCaption = 0 then
    LCaption := LSurface;
  SkinSurfaces(Result, LSurface, LContent, LText, LDark);
  // The group title strip as the program's cxGroupBox draws its caption.
  Result.TitleBand := LCaption;
  Result.GroupTitle := PainterColor(APainter.GroupBoxTextColor(True, cxgpTop), LText);
  Result.Title := LText;
  Result.Text := LText;
  Result.SubText := TRadDeskDraw.WithAlpha(LText, $B0);
  SkinStates(Result, APainter, LContent, LText, LDark);
end;

// A colour that differs clearly from every colour already in ASet[0..ACount-1].
function IsNewColor(const ASet: dxCore.TColors; ACount: Integer; AColor: TColor): Boolean;
const
  CMinDistance = 24;
var
  I: Integer;
  LA, LB: Cardinal;
begin
  LA := ColorToRGB(AColor);
  for I := 0 to ACount - 1 do
  begin
    LB := ColorToRGB(ASet[I]);
    if Abs(Integer(LA and $FF) - Integer(LB and $FF)) + Abs(Integer((LA shr 8) and $FF) - Integer((LB shr 8) and $FF)) +
      Abs(Integer((LA shr 16) and $FF) - Integer((LB shr 16) and $FF)) < CMinDistance then
      Exit(False);
  end;
  Result := True;
end;

class procedure TRadDeskSkin.FillGallery(var ASet: dxCore.TColors);
const
  CGalleryThemeCount = 10;
var
  LPainter: TcxCustomLookAndFeelPainter;
  LTheme: TRadDeskTheme;
  LColor: TRadDeskSkinColor;
  I, LNext: Integer;
begin
  if Length(ASet) < CGalleryThemeCount then
    Exit;
  LPainter := RootLookAndFeel.Painter;
  LTheme := Theme(LPainter);
  ASet[0] := ColorToRGB(LPainter.DefaultContentColor);
  ASet[1] := ColorToRGB(LPainter.DefaultContentTextColor);
  ASet[2] := TRadDeskDraw.ToColor(LTheme.TitleBand);
  ASet[3] := TRadDeskDraw.ToColor(LTheme.WallTop);
  ASet[4] := ColorToRGB(LPainter.DefaultSelectionColor);
  for I := 0 to High(RAD_DESK_SKIN_COLORS) do
    ASet[5 + I] := TRadDeskDraw.ToColor(ColorOf(RAD_DESK_SKIN_COLORS[I], 0));
  // Standard row: the palette's colours in palette order; a near copy of one already shown is skipped.
  LNext := CGalleryThemeCount;
  for LColor in PaletteColors do
    if (LNext < Length(ASet)) and IsNewColor(ASet, LNext, LColor.Color) then
    begin
      ASet[LNext] := ColorToRGB(LColor.Color);
      Inc(LNext);
    end;
end;

class function TRadDeskSkin.NameOf(AColor: TColor): string;
var
  LName: string;
  LArgb: Cardinal;
begin
  for LName in RAD_DESK_SKIN_COLORS do
    if TryResolve(LName, LArgb) and (TRadDeskDraw.ToColor(LArgb) = ColorToRGB(AColor)) then
      Exit(LName);
  Result := '';
end;

{ TRadDeskSkinWatcher }

constructor TRadDeskSkinWatcher.Create(AOnChanged: TNotifyEvent);
begin
  inherited Create;
  FOnChanged := AOnChanged;
  RootLookAndFeel.AddChangeListener(Self);
  FRegistered := True;
end;

destructor TRadDeskSkinWatcher.Destroy;
begin
  FOnChanged := nil;
  if FRegistered then
    RootLookAndFeel.RemoveChangeListener(Self);
  inherited Destroy;
end;

function TRadDeskSkinWatcher.QueryInterface(const IID: TGUID; out Obj): HResult;
begin
  if GetInterface(IID, Obj) then
    Result := S_OK
  else
    Result := E_NOINTERFACE;
end;

// Not reference counted: the look-and-feel queries the interface with Supports, and the owner frees it.
function TRadDeskSkinWatcher._AddRef: Integer;
begin
  Result := -1;
end;

function TRadDeskSkinWatcher._Release: Integer;
begin
  Result := -1;
end;

function TRadDeskSkinWatcher.GetObject: TObject;
begin
  Result := Self;
end;

procedure TRadDeskSkinWatcher.MasterLookAndFeelChanged(Sender: TcxLookAndFeel;
  AChangedValues: TcxLookAndFeelValues);
begin
  if Assigned(FOnChanged) then
    FOnChanged(Self);
end;

procedure TRadDeskSkinWatcher.MasterLookAndFeelDestroying(Sender: TcxLookAndFeel);
begin
  FRegistered := False;
end;

// ===== rad.desktop.palette =====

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

function TRadDeskPalette.ToValues: TArray<Integer>;
var
  LRole: TRadDeskPaletteRole;
begin
  SetLength(Result, Ord(High(TRadDeskPaletteRole)) + 2);
  for LRole := Low(TRadDeskPaletteRole) to High(TRadDeskPaletteRole) do
    if FColors[LRole] = clDefault then
      Result[Ord(LRole)] := -1
    else
      Result[Ord(LRole)] := ColorToRGB(FColors[LRole]);
  Result[High(Result)] := FGroupOpacity;
end;

procedure TRadDeskPalette.FromValues(const AValues: TArray<Integer>);
var
  LRole: TRadDeskPaletteRole;
begin
  Reset;
  // Every value but the last is a role colour; the last is the opacity.
  for LRole := Low(TRadDeskPaletteRole) to High(TRadDeskPaletteRole) do
    if (Ord(LRole) < Length(AValues) - 1) and InRange(AValues[Ord(LRole)], 0, $FFFFFF) then
      FColors[LRole] := TColor(AValues[Ord(LRole)]);
  // Opacity is always the last value, so an older, shorter template still finds it.
  if Length(AValues) > 0 then
    FGroupOpacity := EnsureRange(AValues[High(AValues)], -1, CSolid);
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

// ===== rad.desktop.picture =====

const
  CRaster: array[0..9] of string = ('.jpg', '.jpeg', '.png', '.bmp', '.gif', '.tif', '.tiff', '.ico', '.webp',
    '.jxr');
  CSvg = '.svg';

class function TRadDeskPicture.IsSupported(const AFileName: string): Boolean;
var
  LExt, LKnown: string;
begin
  LExt := LowerCase(ExtractFileExt(AFileName));
  if LExt = CSvg then
    Exit(True);
  for LKnown in CRaster do
    if LExt = LKnown then
      Exit(True);
  Result := False;
end;

class function TRadDeskPicture.Load(const AFileName: string): TGraphic;
begin
  Result := nil;
  if (AFileName = '') or not FileExists(AFileName) or not IsSupported(AFileName) then
    Exit;
  if SameText(ExtractFileExt(AFileName), CSvg) then
    Result := TdxSmartImage.Create
  else
    Result := TWICImage.Create;
  try
    Result.LoadFromFile(AFileName);
    if Result.Empty or (Result.Width <= 0) or (Result.Height <= 0) then
      FreeAndNil(Result);
  except
    // A broken or unsupported file must not take the desktop down; the theme is drawn instead.
    on Exception do
      FreeAndNil(Result);
  end;
end;

class function TRadDeskPicture.Place(AWidth, AHeight: Integer; const ATarget: TRect;
  AMode: TRadDeskPictureMode): TRect;
var
  LScale: Double;
  W, H: Integer;
begin
  if (AWidth <= 0) or (AHeight <= 0) or (AMode = pmStretch) then
    Exit(ATarget);
  case AMode of
    pmFill: LScale := Max(ATarget.Width / AWidth, ATarget.Height / AHeight);
    pmFit: LScale := Min(ATarget.Width / AWidth, ATarget.Height / AHeight);
  else
    LScale := 1;
  end;
  W := Round(AWidth * LScale);
  H := Round(AHeight * LScale);
  if AMode = pmTile then
    Exit(Bounds(ATarget.Left, ATarget.Top, W, H));
  Result := Bounds(ATarget.Left + (ATarget.Width - W) div 2, ATarget.Top + (ATarget.Height - H) div 2, W, H);
end;

class procedure TRadDeskPicture.Draw(ACanvas: TCanvas; AGraphic: TGraphic; const ATarget: TRect;
  AMode: TRadDeskPictureMode);
var
  R: TRect;
  X, Y: Integer;
begin
  if not Assigned(AGraphic) then
    Exit;
  R := Place(AGraphic.Width, AGraphic.Height, ATarget, AMode);
  if AMode <> pmTile then
  begin
    ACanvas.StretchDraw(R, AGraphic);
    Exit;
  end;
  Y := ATarget.Top;
  while Y < ATarget.Bottom do
  begin
    X := ATarget.Left;
    while X < ATarget.Right do
    begin
      ACanvas.Draw(X, Y, AGraphic);
      Inc(X, Max(1, R.Width));
    end;
    Inc(Y, Max(1, R.Height));
  end;
end;

class function TRadDeskPicture.DialogFilter: string;
begin
  Result := 'Resimler (*.jpg;*.png;*.bmp;*.gif;*.webp;*.svg)|*.jpg;*.jpeg;*.png;*.bmp;*.gif;*.tif;*.tiff;*.webp;*.svg' +
    '|SVG (*.svg)|*.svg|Tüm dosyalar (*.*)|*.*';
end;

end.
