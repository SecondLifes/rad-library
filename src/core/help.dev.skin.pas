unit help.dev.skin;

interface

uses
  System.SysUtils, System.Classes, System.UITypes, System.Rtti, System.TypInfo,
  Vcl.Controls, Vcl.Graphics, Vcl.Forms, Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.Clipbrd,
  cxLookAndFeels, cxLookAndFeelPainters, dxSkinsCore, dxSkinInfo;

type
  TSkinColorViewer = class(TComponent)
  private
    FFlow: TFlowPanel;
    FCopyTexts: TStringList;
    procedure AddSwatch(const ACopyText, ACaption: string; AColor: TColor);
    procedure ItemClick(Sender: TObject);
    function AddPainterColorsByRtti(P: TcxCustomLookAndFeelPainter): Integer;
    procedure AddPainterColorsManual(P: TcxCustomLookAndFeelPainter);
    procedure AddSkinColors(P: TcxCustomLookAndFeelPainter);
    procedure AddGroupElements(ASkin: TdxSkin; const AGroupName: string);
  public
    constructor Create(AHost: TWinControl); reintroduce;
    destructor Destroy; override;
    procedure Refresh;
  end;


 TdxSkinInfoHelp = class
  class function SkinColor(const AName: string; ADefault: TColor = clDefault): TColor;
  class function SkinElementColor(const AGroup, AElement: string; ADefault: TColor = clDefault): TColor;
  class function SkinElementTextColor(const AGroup, AElement: string; ADefault: TColor = clDefault): TColor;
  class function SkinElementPixel(const AGroup, AElement: string; ADefault: TColor = clDefault): TColor;
 end;



implementation

function SampleElement(E: TdxSkinElement): TColor;
var
  B: TBitmap;
begin
  B := TBitmap.Create;
  try
    B.PixelFormat := pf24bit;
    B.SetSize(48, 48);
    B.Canvas.Brush.Color := clFuchsia;            // şeffaflık işareti
    B.Canvas.FillRect(Rect(0, 0, 48, 48));
    E.Draw(B.Canvas.Handle, Rect(0, 0, 48, 48));  // imza sürüme göre değişebilir
    Result := B.Canvas.Pixels[24, 24];
    if Result = clFuchsia then
      Result := clNone;                           // element o noktada şeffaf
  finally
    B.Free;
  end;
end;


function ActiveSkin: TdxSkin;
var
  Info: TdxSkinInfo;
begin
  Info := nil;
  RootLookAndFeel.Painter.GetPainterData(Info);
  if Info <> nil then
    Result := Info.Skin
  else
    Result := nil;
end;

function FindElement(const AGroup, AElement: string): TdxSkinElement;
var
  S: TdxSkin;
  G: TdxSkinControlGroup;
begin
  Result := nil;
  S := ActiveSkin;
  if S = nil then
    Exit;
  G := S.GetGroupByName(AGroup);
  if G <> nil then
    Result := G.GetElementByName(AElement);
end;

constructor TSkinColorViewer.Create(AHost: TWinControl);
var
  Box: TScrollBox;
begin
  inherited Create(AHost);
  FCopyTexts := TStringList.Create;

  Box := TScrollBox.Create(Self);
  Box.Parent := AHost;
  Box.Align := alClient;
  Box.BorderStyle := bsNone;

  FFlow := TFlowPanel.Create(Self);
  FFlow.Parent := Box;
  FFlow.Align := alTop;
  FFlow.AutoSize := True;
  FFlow.AutoWrap := True;
  FFlow.BevelOuter := bvNone;

  Refresh;
end;

destructor TSkinColorViewer.Destroy;
begin
  FCopyTexts.Free;
  inherited;
end;

procedure TSkinColorViewer.Refresh;
var
  P: TcxCustomLookAndFeelPainter;
begin
  P := RootLookAndFeel.Painter;
  FFlow.DisableAlign;
  try
    while FFlow.ControlCount > 0 do
      FFlow.Controls[0].Free;
    FCopyTexts.Clear;

    // RTTI bir şey bulamazsa (DevExpress unit'lerinde RTTI kapalıysa) elle listeye düş
    if AddPainterColorsByRtti(P) = 0 then
      AddPainterColorsManual(P);
    AddSkinColors(P);
  finally
    FFlow.EnableAlign;
  end;
end;


procedure TSkinColorViewer.AddGroupElements(ASkin: TdxSkin; const AGroupName: string);
var
  G: TdxSkinControlGroup;
  E: TdxSkinElement;
  I: Integer;
  Path: string;

  function IsReal(C: TColor): Boolean;
  begin
    Result := (C <> clDefault) and (C <> clNone);
  end;

begin
  G := ASkin.GetGroupByName(AGroupName);
  if G = nil then
    Exit;
  for I := 0 to G.Count - 1 do
  begin
    E := G.Elements[I];
    Path := AGroupName + '.' + E.Name;
    if IsReal(E.Color) then
      AddSwatch(Format('SkinElementColor(''%s'', ''%s'')', [AGroupName, E.Name]),
        Path + '.Color', E.Color)
    else
      AddSwatch(Format('SkinElementPixel(''%s'', ''%s'')', [AGroupName, E.Name]),
        Path + ' (px)', SampleElement(E));
    if IsReal(E.TextColor) then
      AddSwatch(Format('SkinElementTextColor(''%s'', ''%s'')', [AGroupName, E.Name]),
        Path + '.TextColor', E.TextColor);
  end;
end;

procedure TSkinColorViewer.AddSwatch(const ACopyText, ACaption: string; AColor: TColor);
var
  Item: TPanel;
  Shape: TShape;
  Lbl: TLabel;
  Info: string;
begin
  if (AColor = clDefault) or (AColor = clNone) then
    Info := ColorToString(AColor)
  else
    Info := Format('$%.6x', [ColorToRGB(AColor)]);   // BGR sırası (TColor)

  Item := TPanel.Create(FFlow);
  Item.Parent := FFlow;
  Item.SetBounds(0, 0, 260, 22);
  Item.BevelOuter := bvNone;
  Item.Caption := '';
  Item.ShowHint := True;
  Item.Hint := ACopyText + '  =  ' + Info;
  Item.Tag := FCopyTexts.Add(ACopyText);
  Item.OnClick := ItemClick;


  Shape := TShape.Create(Item);
  Shape.Parent := Item;
  Shape.Align := alLeft;
  Shape.Width := 26;
  Shape.AlignWithMargins := True;
  Shape.Enabled := False;                 // tıklama panele düşsün
  Shape.Pen.Color := clGray;
  if (AColor = clDefault) or (AColor = clNone) then
    Shape.Brush.Style := bsDiagCross      // gerçek renk yok
  else
    Shape.Brush.Color := AColor;

  Lbl := TLabel.Create(Item);
  Lbl.Parent := Item;
  Lbl.Align := alClient;
  Lbl.Layout := tlCenter;
  Lbl.Caption := ACaption;
  Lbl.Tag := Item.Tag;
  Lbl.OnClick := ItemClick;
end;

procedure TSkinColorViewer.ItemClick(Sender: TObject);
begin
  Clipboard.AsText := FCopyTexts[(Sender as TControl).Tag];
end;

function TSkinColorViewer.AddPainterColorsByRtti(P: TcxCustomLookAndFeelPainter): Integer;
var
  Ctx: TRttiContext;
  M: TRttiMethod;
  Found: TStringList;
  I: Integer;
begin
  Found := TStringList.Create;
  try
    Found.Sorted := True;
    for M in Ctx.GetType(P.ClassType).GetMethods do
      if (M.MethodKind = mkFunction) and not M.IsClassMethod and
         (M.Visibility >= mvPublic) and (M.ReturnType <> nil) and
         (M.ReturnType.Handle = TypeInfo(TColor)) and
         (Length(M.GetParameters) = 0) and (Found.IndexOf(M.Name) < 0) then
      try
        Found.AddObject(M.Name, TObject(NativeInt(M.Invoke(P, []).AsOrdinal)));
      except
        // çağrılamayan metodu atla
      end;

    for I := 0 to Found.Count - 1 do
      AddSwatch('RootLookAndFeel.Painter.' + Found[I], 'P.' + Found[I],
        TColor(NativeInt(Found.Objects[I])));
    Result := Found.Count;
  finally
    Found.Free;
  end;
end;

procedure TSkinColorViewer.AddPainterColorsManual(P: TcxCustomLookAndFeelPainter);

  procedure Add(const AName: string; AColor: TColor);
  begin
    AddSwatch('RootLookAndFeel.Painter.' + AName, 'P.' + AName, AColor);
  end;

begin
  // Derlenmeyen satır = senin sürümünde o fonksiyon yok/parametreli; sil.

  Add('DefaultContentColor', P.DefaultContentColor);
  Add('DefaultContentTextColor', P.DefaultContentTextColor);
  Add('DefaultContentEvenColor', P.DefaultContentEvenColor);
  Add('DefaultContentOddColor', P.DefaultContentOddColor);
  Add('DefaultSelectionColor', P.DefaultSelectionColor);
  Add('DefaultSelectionTextColor', P.DefaultSelectionTextColor);
  Add('DefaultInactiveColor', P.DefaultInactiveColor);
  Add('DefaultInactiveTextColor', P.DefaultInactiveTextColor);
  Add('DefaultHeaderColor', P.DefaultHeaderColor);
  Add('DefaultHeaderTextColor', P.DefaultHeaderTextColor);
  Add('DefaultHeaderBackgroundColor', P.DefaultHeaderBackgroundColor);
  Add('DefaultHeaderBackgroundTextColor', P.DefaultHeaderBackgroundTextColor);
  Add('DefaultFooterColor', P.DefaultFooterColor);
  Add('DefaultFooterTextColor', P.DefaultFooterTextColor);
  Add('DefaultGroupColor', P.DefaultGroupColor);
  Add('DefaultGroupTextColor', P.DefaultGroupTextColor);
  Add('DefaultGroupByBoxColor', P.DefaultGroupByBoxColor);
  Add('DefaultGroupByBoxTextColor', P.DefaultGroupByBoxTextColor);
  Add('DefaultGridLineColor', P.DefaultGridLineColor);
  Add('DefaultPreviewTextColor', P.DefaultPreviewTextColor);
  Add('DefaultFilterBoxColor', P.DefaultFilterBoxColor);
  Add('DefaultFilterBoxTextColor', P.DefaultFilterBoxTextColor);
  Add('DefaultHyperlinkTextColor', P.DefaultHyperlinkTextColor);
  Add('DefaultEditorBackgroundColor(False)', P.DefaultEditorBackgroundColor(False));
  Add('DefaultEditorBackgroundColor(True)', P.DefaultEditorBackgroundColor(True));
  Add('DefaultEditorTextColor(False)', P.DefaultEditorTextColor(False));
  Add('DefaultEditorTextColor(True)', P.DefaultEditorTextColor(True));
end;

procedure TSkinColorViewer.AddSkinColors(P: TcxCustomLookAndFeelPainter);
var
  Info: TdxSkinInfo;
  I: Integer;
begin
  Info := nil;
  P.GetPainterData(Info);                 // skin aktif değilse Info nil kalır
  if (Info = nil) or (Info.Skin = nil) then
    Exit;
  for I := 0 to Info.Skin.ColorCount - 1 do
   AddSwatch(Format('SkinColor(''%s'')', [Info.Skin.Colors[I].Name]),
      'S.' + Info.Skin.Colors[I].Name, Info.Skin.Colors[I].Value);

  AddGroupElements(Info.Skin, 'Form');
  AddGroupElements(Info.Skin, 'Ribbon');
end;

{ TdxSkinInfoHelp }

class function TdxSkinInfoHelp.SkinColor(const AName: string; ADefault: TColor): TColor;
var
  S: TdxSkin;
  C: TdxSkinColor;
begin
  Result := ADefault;
  S := ActiveSkin;
  if S = nil then
    Exit;
  C := S.GetColorByName(AName);
  if C <> nil then
    Result := C.Value;
end;

class function TdxSkinInfoHelp.SkinElementColor(const AGroup, AElement: string; ADefault: TColor): TColor;
var
  E: TdxSkinElement;
begin
  E := FindElement(AGroup, AElement);
  if E <> nil then Result := E.Color else Result := ADefault;

end;

class function TdxSkinInfoHelp.SkinElementPixel(const AGroup, AElement: string; ADefault: TColor): TColor;
var
  E: TdxSkinElement;
begin
  E := FindElement(AGroup, AElement);
  // Bu ikisinin govdeleri yer degistirmisti: Pixel TextColor, TextColor ornek piksel donuyordu.
  if E <> nil then Result := SampleElement(E) else Result := ADefault;

end;

class function TdxSkinInfoHelp.SkinElementTextColor(const AGroup, AElement: string; ADefault: TColor): TColor;
var
  E: TdxSkinElement;
begin
  E := FindElement(AGroup, AElement);
  if E <> nil then Result := E.TextColor else Result := ADefault;

end;

end.
