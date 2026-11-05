unit rad.desktop.skin;

(* DevExpress skin colors for the ERP desktop. '@Primary', '@Danger'... resolve through the active
   skin palette the same way DevExpress controls resolve them, so a group or widget colored
   '@Danger' is the skin's own red, and follows the user when the skin or palette changes. *)

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Graphics,
  dxCore,
  cxLookAndFeels,
  rad.desktop.paint;

type
  TRadDeskSkin = class abstract
  public
    /// <summary>'@Primary'-style DevExpress names, '#RRGGBB', '#AARRGGBB' or 'clRed' to ARGB.
    /// False for '', 'clDefault' and unknown names: the caller keeps its own color.</summary>
    class function TryResolve(const AName: string; out AArgb: Cardinal): Boolean; static;
    /// <summary>ARGB of AName, or AFallback when it does not resolve.</summary>
    class function ColorOf(const AName: string; AFallback: Cardinal): Cardinal; static;
    /// <summary>Theme from the active skin: light or dark from its content color, accents and
    /// trend colors from its named colors. Without a skin, from the standard painter.</summary>
    class function Theme: TRadDeskTheme; static;
    /// <summary>Puts the skin's colors in the first 10 slots (the theme row) of a DevExpress Office
    /// color gallery set: content, text, the five named colors, purple, pink, teal.</summary>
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

implementation

uses
  System.UITypes,
  cxLookAndFeelPainters,
  dxCoreGraphics,
  rad.desktop.core;

const
  CDarkLuma = 128;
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
function TryNamed(const AName: string; out AArgb: Cardinal): Boolean;
var
  LKind: TdxNamedColorKind;
  LColor: TdxAlphaColor;
begin
  for LKind := Succ(Low(TdxNamedColorKind)) to High(TdxNamedColorKind) do
    if SameText(TdxColorDataHelper.Names[LKind], AName) then
    begin
      LColor := TdxColorData.Create(LKind).GetDisplayAlphaColor(RootLookAndFeel.Painter.ActiveColorPalette);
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
    '@': Result := TryNamed(Copy(LName, 2, MaxInt), AArgb);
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

// Linear blend of two ARGB colours; alpha comes from A.
function Mix(A, B: Cardinal; AAmount: Single): Cardinal;

  function Channel(AShift: Integer): Byte;
  var
    LA, LB: Integer;
  begin
    LA := Integer((A shr AShift) and $FF);
    LB := Integer((B shr AShift) and $FF);
    Result := Byte(Round(LA + (LB - LA) * AAmount));
  end;

begin
  Result := TRadDeskDraw.Argb(Byte(A shr 24), Channel(16), Channel(8), Channel(0));
end;

// Where the skin's colours go: content colour -> wallpaper base and glass panels; content text -> all
// text; @Primary -> wallpaper tint, first glow, focus, hover, press; @Success -> second glow and
// rising trends; @Danger -> falling trends; @Warning -> broken commands; all five -> group colours.
procedure SkinWall(var ATheme: TRadDeskTheme; AContent, AText, APrimary: Cardinal; ADark: Boolean);
begin
  if ADark then
  begin
    ATheme.WallTop := TRadDeskDraw.Shade(AContent, -0.5);
    ATheme.WallBottom := Mix(TRadDeskDraw.Shade(AContent, -0.2), APrimary, 0.28);
    ATheme.GlassTint := TRadDeskDraw.WithAlpha(TRadDeskDraw.Shade(AContent, 0.1), $B8);
    ATheme.GlassBorder := TRadDeskDraw.WithAlpha(AText, $38);
    ATheme.GlassHighlight := TRadDeskDraw.WithAlpha(AText, $20);
  end
  else
  begin
    // Tinted wallpaper, near-opaque panels and a firmer shadow: on a white skin the groups must
    // stand off the background, not dissolve into it.
    ATheme.WallTop := Mix(AContent, APrimary, 0.08);
    ATheme.WallBottom := Mix(TRadDeskDraw.Shade(AContent, -0.08), APrimary, 0.3);
    ATheme.GlassTint := TRadDeskDraw.WithAlpha(AContent, $D8);
    ATheme.GlassBorder := TRadDeskDraw.WithAlpha(TRadDeskDraw.Shade(AContent, -0.22), $E0);
    ATheme.GlassHighlight := TRadDeskDraw.WithAlpha(AContent, $F0);
    ATheme.Shadow := $34000000;
  end;
  ATheme.Hover := TRadDeskDraw.WithAlpha(APrimary, $30);
  ATheme.Pressed := TRadDeskDraw.WithAlpha(APrimary, $50);
end;

class function TRadDeskSkin.Theme: TRadDeskTheme;
var
  LPainter: TcxCustomLookAndFeelPainter;
  LContent, LText, LPrimary, LSuccess: Cardinal;
  LDark: Boolean;
  LBase: TArray<Cardinal>;
begin
  LPainter := RootLookAndFeel.Painter;
  LContent := TRadDeskDraw.FromColor(ColorToRGB(LPainter.DefaultContentColor));
  LText := TRadDeskDraw.FromColor(ColorToRGB(LPainter.DefaultContentTextColor));
  LDark := Luma(LContent) < CDarkLuma;
  if LDark then
    Result := TRadDeskTheme.Dark
  else
    Result := TRadDeskTheme.Light;
  LBase := Result.Accents;
  Result.Kind := tkSkin;
  LPrimary := ColorOf('@Primary', Result.Focus);
  LSuccess := ColorOf('@Success', Result.Up);
  SkinWall(Result, LContent, LText, LPrimary, LDark);
  // Skin colors are saturated: full-strength glows drown the groups and band on dark skins.
  Result.WallGlow1 := TRadDeskDraw.WithAlpha(LPrimary, CGlow1Alpha);
  Result.WallGlow2 := TRadDeskDraw.WithAlpha(LSuccess, CGlow2Alpha);
  Result.Title := LText;
  Result.Text := LText;
  Result.SubText := TRadDeskDraw.WithAlpha(LText, $B0);
  Result.Focus := LPrimary;
  Result.DropTarget := TRadDeskDraw.WithAlpha(LPrimary, $50);
  Result.Up := LSuccess;
  Result.Down := ColorOf('@Danger', Result.Down);
  Result.Broken := ColorOf('@Warning', Result.Broken);
  // Skin colors first; the theme's purple, pink, teal and gray keep many groups apart.
  Result.Accents := [LPrimary, LSuccess, Result.Broken, Result.Down, ColorOf('@Question', LBase[0]),
    LBase[4], LBase[5], LBase[6], LBase[7]];
end;

class procedure TRadDeskSkin.FillGallery(var ASet: dxCore.TColors);
const
  CGalleryThemeCount = 10;
var
  LPainter: TcxCustomLookAndFeelPainter;
  LExtra: TArray<Cardinal>;
  I: Integer;
begin
  if Length(ASet) < CGalleryThemeCount then
    Exit;
  LPainter := RootLookAndFeel.Painter;
  ASet[0] := ColorToRGB(LPainter.DefaultContentColor);
  ASet[1] := ColorToRGB(LPainter.DefaultContentTextColor);
  for I := 0 to High(RAD_DESK_SKIN_COLORS) do
    ASet[2 + I] := TRadDeskDraw.ToColor(ColorOf(RAD_DESK_SKIN_COLORS[I], 0));
  LExtra := TRadDeskTheme.Dark.Accents;
  ASet[7] := TRadDeskDraw.ToColor(LExtra[4]);
  ASet[8] := TRadDeskDraw.ToColor(LExtra[5]);
  ASet[9] := TRadDeskDraw.ToColor(LExtra[6]);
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

end.
