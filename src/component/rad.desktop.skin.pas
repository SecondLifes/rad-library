unit rad.desktop.skin;

(* DevExpress skin colors for the ERP desktop. '@Primary', '@Danger'... resolve through the active
   skin palette the same way DevExpress controls resolve them, so a group or widget colored
   '@Danger' is the skin's own red, and follows the user when the skin or palette changes. *)

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Graphics,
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

class function TRadDeskSkin.Theme: TRadDeskTheme;
var
  LPainter: TcxCustomLookAndFeelPainter;
  LContent, LText, LPrimary, LSuccess: Cardinal;
  LBase: TArray<Cardinal>;
begin
  LPainter := RootLookAndFeel.Painter;
  LContent := TRadDeskDraw.FromColor(ColorToRGB(LPainter.DefaultContentColor));
  LText := TRadDeskDraw.FromColor(ColorToRGB(LPainter.DefaultContentTextColor));
  if Luma(LContent) < CDarkLuma then
  begin
    Result := TRadDeskTheme.Dark;
    Result.WallTop := TRadDeskDraw.Shade(LContent, -0.45);
    Result.WallBottom := TRadDeskDraw.Shade(LContent, -0.12);
  end
  else
  begin
    Result := TRadDeskTheme.Light;
    Result.WallTop := TRadDeskDraw.Shade(LContent, -0.06);
    Result.WallBottom := TRadDeskDraw.Shade(LContent, -0.16);
  end;
  LBase := Result.Accents;
  Result.Kind := tkSkin;
  LPrimary := ColorOf('@Primary', Result.Focus);
  LSuccess := ColorOf('@Success', Result.Up);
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
