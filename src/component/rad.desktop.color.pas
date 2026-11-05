unit rad.desktop.color;

(* "Grup rengi" dialog of the ERP desktop: the DevExpress Office colour gallery whose top row is the
   current skin's colours. Picking one of the skin's named colours stores its name ('@Danger'), so the
   group follows the user's skin; any other colour, or "Diğer renkler...", stores a fixed colour.
   Layout lives in the DFM; only the dialog height is fitted to the gallery in code. *)

interface

uses
  System.SysUtils,
  System.Classes,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.ExtCtrls,
  dxCore,
  cxGraphics,
  cxControls,
  cxLookAndFeels,
  cxLookAndFeelPainters,
  cxContainer,
  cxEdit,
  cxLabel,
  cxButtons,
  dxGalleryControl,
  dxColorGallery;

type
  TRadDeskColorForm = class(TForm)
    lblInfo: TcxLabel;
    glColors: TdxColorGallery;
    pnlButtons: TPanel;
    btnAuto: TcxButton;
    btnMore: TcxButton;
    btnCancel: TcxButton;
    procedure FormShow(Sender: TObject);
    procedure SkinColorSet(Sender: TObject; var ASet: dxCore.TColors);
    procedure glColorsChange(Sender: TObject);
    procedure btnAutoClick(Sender: TObject);
    procedure btnMoreClick(Sender: TObject);
  private
    FLoading: Boolean;
    FName: string;
    FColor: Cardinal;
    procedure Pick(AColor: TColor);
  public
    /// <summary>Selects AName (or AColor when AName is empty) without closing.</summary>
    procedure Load(const AName: string; AColor: Cardinal);
    /// <summary>Picks AColor as a click on the gallery would; for tests.</summary>
    procedure PickColor(AColor: TColor);
    /// <summary>'' and 0 mean automatic: the theme picks.</summary>
    property ChosenName: string read FName;
    property ChosenColor: Cardinal read FColor;
    /// <summary>True with the chosen name or colour; ('', 0) is "Otomatik".</summary>
    class function Execute(const AName: string; AColor: Cardinal; out ANewName: string;
      out ANewColor: Cardinal): Boolean; static;
  end;

implementation

{$R *.dfm}

uses
  System.Math,
  dxColorDialog,
  rad.desktop.paint,
  rad.desktop.skin;

class function TRadDeskColorForm.Execute(const AName: string; AColor: Cardinal; out ANewName: string;
  out ANewColor: Cardinal): Boolean;
var
  LForm: TRadDeskColorForm;
begin
  LForm := TRadDeskColorForm.Create(nil);
  try
    LForm.Load(AName, AColor);
    Result := LForm.ShowModal = mrOk;
    ANewName := LForm.ChosenName;
    ANewColor := LForm.ChosenColor;
  finally
    LForm.Free;
  end;
end;

procedure TRadDeskColorForm.FormShow(Sender: TObject);
begin
  // The gallery sizes itself to the palette once it has a window; the dialog follows it, never narrower
  // than the buttons. Measured: at OnCreate the height is not final and the standard colours were cut.
  glColors.HandleNeeded;
  ClientWidth := Max(glColors.Left * 2 + glColors.Width, btnCancel.Left + btnCancel.Width + glColors.Left);
  pnlButtons.SetBounds(0, glColors.Top + glColors.Height + glColors.Left, ClientWidth, pnlButtons.Height);
  ClientHeight := pnlButtons.Top + pnlButtons.Height;
end;

procedure TRadDeskColorForm.Load(const AName: string; AColor: Cardinal);
begin
  FLoading := True;
  try
    FName := AName;
    FColor := AColor;
    if AName <> '' then
      glColors.ColorValue := TRadDeskDraw.ToColor(TRadDeskSkin.ColorOf(AName, AColor))
    else if AColor <> 0 then
      glColors.ColorValue := TRadDeskDraw.ToColor(AColor)
    else
      glColors.ColorValue := clNone;
  finally
    FLoading := False;
  end;
end;

procedure TRadDeskColorForm.Pick(AColor: TColor);
begin
  FName := TRadDeskSkin.NameOf(AColor);
  if FName <> '' then
    FColor := 0
  else
    FColor := TRadDeskDraw.FromColor(AColor);
end;

procedure TRadDeskColorForm.PickColor(AColor: TColor);
begin
  glColors.ColorValue := AColor;
  glColorsChange(glColors);
end;

procedure TRadDeskColorForm.SkinColorSet(Sender: TObject; var ASet: dxCore.TColors);
begin
  TRadDeskSkin.FillGallery(ASet);
end;

procedure TRadDeskColorForm.glColorsChange(Sender: TObject);
begin
  if FLoading or (glColors.ColorValue = clNone) then
    Exit;
  Pick(glColors.ColorValue);
  ModalResult := mrOk;
end;

procedure TRadDeskColorForm.btnAutoClick(Sender: TObject);
begin
  FName := '';
  FColor := 0;
  ModalResult := mrOk;
end;

procedure TRadDeskColorForm.btnMoreClick(Sender: TObject);
var
  LColor: TColor;
begin
  LColor := glColors.ColorValue;
  if LColor = clNone then
    LColor := clWhite;
  if not TdxGlobalColorDialog.Execute(LColor, Handle) then
    Exit;
  // "More colours" is always a fixed colour, even if it happens to match a skin colour.
  FName := '';
  FColor := TRadDeskDraw.FromColor(LColor);
  ModalResult := mrOk;
end;

end.
