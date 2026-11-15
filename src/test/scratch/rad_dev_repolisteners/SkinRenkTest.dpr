program SkinRenkTest;

{$APPTYPE CONSOLE}

(* TSkinRenk (help.Dev): colours come from the active painter, the header from the painted
   cxGroupBox caption, and a skin/palette change refreshes them and fires OnChanged, so the
   focused-editor colour that dm.dev applies follows the skin. Also TdxSkinHelp's two element
   readers, whose bodies were swapped. *)

uses
  System.SysUtils, System.Classes, Winapi.Windows, Vcl.Forms, Vcl.Graphics, Vcl.Controls,
  cxLookAndFeels, cxLookAndFeelPainters, dxSkinsCore, dxSkinsForm, dxSkinsLookAndFeelPainter,
  cxEdit, cxTextEdit,
  dxSkinTheBezier, dxSkinWXI,
  help.Dev;

type
  TApply = class
    Calls: Integer;
    Style: TcxDefaultEditStyleController;
    procedure Run(Sender: TObject);
    procedure OnExc(Sender: TObject; E: Exception);
  end;

var
  GFail, GPass: Integer;
  GExc: string;

procedure TApply.Run(Sender: TObject);
begin
  Inc(Calls);
  // Same two lines as Tdm_dev.SkinRenkUygula.
  Style.StyleFocused.Color := SkinRenk.Focus;
  Style.StyleFocused.TextColor := SkinRenk.FocusText;
end;

procedure TApply.OnExc(Sender: TObject; E: Exception);
begin
  GExc := GExc + E.ClassName + ': ' + E.Message + '; ';
end;

procedure Check(const AId: string; ACond: Boolean; const AInfo: string = '');
begin
  if ACond then
  begin
    Inc(GPass);
    Writeln('  OK   ', AId);
  end
  else
  begin
    Inc(GFail);
    Writeln('  FAIL ', AId, '  ', AInfo);
  end;
end;

function H(C: TColor): string;
begin
  Result := Format('$%.6x', [C]);
end;

function IsPlainRgb(C: TColor): Boolean;
begin
  Result := (C >= 0) and (C <= $FFFFFF);
end;

function AllPlain: Boolean;
begin
  Result := IsPlainRgb(SkinRenk.HeaderFill) and IsPlainRgb(SkinRenk.HeaderText) and
    IsPlainRgb(SkinRenk.HeaderBorder) and IsPlainRgb(SkinRenk.Content) and
    IsPlainRgb(SkinRenk.ContentText) and IsPlainRgb(SkinRenk.Selection) and
    IsPlainRgb(SkinRenk.SelectionText) and IsPlainRgb(SkinRenk.SearchHighlight) and
    IsPlainRgb(SkinRenk.SearchHighlightText) and IsPlainRgb(SkinRenk.Focus) and
    IsPlainRgb(SkinRenk.FocusText);
end;

function FirstTextElement(out AGroup, AName: string; out AText: TColor): Boolean;
var
  LSkin: TdxSkin;
  G, I: Integer;
begin
  Result := False;
  LSkin := TdxSkinLookAndFeelPainter(RootLookAndFeel.Painter).SkinInfo.Skin;
  for G := 0 to LSkin.GroupCount - 1 do
    for I := 0 to LSkin.Groups[G].Count - 1 do
      if (LSkin.Groups[G].Elements[I].TextColor <> clDefault) and
         (LSkin.Groups[G].Elements[I].TextColor <> clNone) then
      begin
        AGroup := LSkin.Groups[G].Name;
        AName := LSkin.Groups[G].Elements[I].Name;
        AText := LSkin.Groups[G].Elements[I].TextColor;
        Exit(True);
      end;
end;

var
  LForm: TForm;
  LEdit, LOther: TcxTextEdit;
  LSkin: TdxSkinController;
  LApply: TApply;
  LCalls: Integer;
  LOld: TColor;
  LGroup, LName: string;
  LText: TColor;
  LFound: Boolean;

procedure SetSkin(const ASkin, APalette: string);
begin
  LSkin.SkinName := ASkin;
  LSkin.SkinPaletteName := APalette;
  Application.ProcessMessages;
  LEdit.SetFocus;
  Application.ProcessMessages;
end;

begin
  try
    Application.Initialize;
    LApply := TApply.Create;
    Application.OnException := LApply.OnExc;
    LSkin := TdxSkinController.Create(Application);
    LSkin.NativeStyle := False;
    LSkin.SkinName := 'TheBezier';
    LApply.Style := TcxDefaultEditStyleController.Create(Application);
    LForm := TForm.CreateNew(Application);
    LForm.SetBounds(100, 100, 300, 200);
    LEdit := TcxTextEdit.Create(LForm);
    LEdit.Parent := LForm;
    LEdit.SetBounds(10, 10, 200, 24);
    LOther := TcxTextEdit.Create(LForm);
    LOther.Parent := LForm;
    LOther.SetBounds(10, 50, 200, 24);
    LForm.Show;

    TSkinRenk.OnChanged := LApply.Run;
    TSkinRenk.Init;
    SetSkin('TheBezier', 'Default');
    Check('S01 Init fires OnChanged', LApply.Calls >= 1, IntToStr(LApply.Calls));
    Check('S02 every field is plain RGB', AllPlain);
    Check('S03 Selection = painter selection (TheBezier $D16B17)',
      SkinRenk.Selection = ColorToRGB(RootLookAndFeel.Painter.DefaultSelectionColor), H(SkinRenk.Selection));
    Check('S04 focused editor shows SkinRenk.Focus',
      LEdit.ViewInfo.BackgroundColor = SkinRenk.Focus, H(LEdit.ViewInfo.BackgroundColor));
    Check('S05 unfocused editor keeps the skin editor colour',
      LOther.ViewInfo.BackgroundColor = ColorToRGB(RootLookAndFeel.Painter.DefaultEditorBackgroundColorEx(esckNormal)),
      H(LOther.ViewInfo.BackgroundColor));

    SetSkin('WXI', 'Default');
    Check('S06 WXI header = painted caption $FAFAFA, not DefaultHeaderColor $AFAFAF',
      SkinRenk.HeaderFill = $FAFAFA, H(SkinRenk.HeaderFill));
    Check('S07 WXI header text = group box text $242424', SkinRenk.HeaderText = $242424, H(SkinRenk.HeaderText));
    Check('S08 WXI focus = search highlight $00D2FF', SkinRenk.Focus = $00D2FF, H(SkinRenk.Focus));

    LCalls := LApply.Calls;
    LOld := SkinRenk.Content;
    SetSkin('TheBezier', 'Fireball');
    Check('S09 palette change fires OnChanged', LApply.Calls > LCalls, IntToStr(LApply.Calls - LCalls));
    Check('S10 palette change refreshes Content ($402E23)', (SkinRenk.Content = $402E23) and (SkinRenk.Content <> LOld),
      H(SkinRenk.Content));
    Check('S11 focused editor follows the new skin', LEdit.ViewInfo.BackgroundColor = SkinRenk.Focus,
      H(LEdit.ViewInfo.BackgroundColor) + ' vs ' + H(SkinRenk.Focus));

    // The path TcxRootLookAndFeelhelp._FromVariant takes when the saved skin is loaded.
    LCalls := LApply.Calls;
    RootLookAndFeel.BeginUpdate;
    LSkin.SkinName := 'WXI';
    LSkin.SkinPaletteName := 'Darkness';
    RootLookAndFeel.EndUpdate;
    Application.ProcessMessages;
    Check('S12 BeginUpdate/EndUpdate fires OnChanged', LApply.Calls > LCalls, IntToStr(LApply.Calls - LCalls));
    Check('S13 values belong to the final skin (WXI Darkness content $2C2C2C)', SkinRenk.Content = $2C2C2C,
      H(SkinRenk.Content));

    // Found first: Delphi may build the message argument before the condition.
    LFound := FirstTextElement(LGroup, LName, LText);
    Check('S14 TdxSkinHelp.SkinElementTextColor returns the element text colour',
      LFound and (TdxSkinHelp.SkinElementTextColor(LGroup, LName) = LText),
      LGroup + '.' + LName + ' ' + H(LText) + ' got ' + H(TdxSkinHelp.SkinElementTextColor(LGroup, LName)));

    LSkin.UseSkins := False;
    Application.ProcessMessages;
    Check('S15 no skin: still plain RGB', AllPlain);
    Check('S16 no skin: search highlight falls back to yellow/black',
      (SkinRenk.SearchHighlight = ColorToRGB(clYellow)) and (SkinRenk.SearchHighlightText = ColorToRGB(clBlack)),
      H(SkinRenk.SearchHighlight));
    Check('S17 no skin: header = DefaultHeaderColor (caption is not painted)',
      SkinRenk.HeaderFill = ColorToRGB(RootLookAndFeel.Painter.DefaultHeaderColor), H(SkinRenk.HeaderFill));

    TSkinRenk.OnChanged := nil;
    Check('S18 no exception reached Application', GExc = '', GExc);
  except
    on E: Exception do
    begin
      Writeln('EXC ', E.ClassName, ': ', E.Message);
      Inc(GFail);
    end;
  end;
  Writeln(Format('SkinRenkTest: %d passed, %d failed', [GPass, GFail]));
  if GFail > 0 then
    ExitCode := 1;
end.
