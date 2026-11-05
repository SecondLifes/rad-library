unit rad.desktop.picture;

(* Wallpaper and theme pictures of the ERP desktop. Raster files go through TWICImage (jpg, png, bmp,
   gif, tif, ico and whatever WIC codecs the machine has, e.g. webp); .svg goes through DevExpress
   TdxSmartImage, which renders the vector at the target size, so an SVG wallpaper is sharp at any
   resolution. A file that cannot be read gives nil, never an exception: the desktop falls back to its
   theme. Video (webm, mp4) is deliberately not supported: on a shared RDS server every frame of every
   user's desktop would travel over the network. *)

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  Vcl.Graphics,
  rad.desktop.core;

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
  dxGDIPlusClasses,
  dxSVGImage;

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
