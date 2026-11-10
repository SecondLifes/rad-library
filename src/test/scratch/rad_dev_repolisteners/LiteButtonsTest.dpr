program LiteButtonsTest;

(* The Lite combo editors only publish Buttons, Images and OnButtonClick of the vendor properties.
   Checks: the members are published, each editor uses its Lite properties, an added button survives a
   DFM round trip, and a repository item hands its buttons to the editor. *)

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.Classes, System.TypInfo, Vcl.Forms,
  cxEdit, cxDropDownEdit, cxDBEdit, cxLookupEdit, cxDBLookupComboBox,
  Rad.Dev;

type
  TLiteForm = class(TForm)
  end;

var
  GOk: Integer = 0;
  GFail: Integer = 0;

procedure Check(const AName: string; AOk: Boolean);
begin
  if AOk then
  begin
    Inc(GOk);
    Writeln('  [OK]   ', AName);
  end
  else
  begin
    Inc(GFail);
    Writeln('  [FAIL] ', AName);
  end;
end;

procedure CheckPublished(AClass: TClass);
const
  MEMBERS: array[0..2] of string = ('Buttons', 'Images', 'OnButtonClick');
var
  LName: string;
begin
  for LName in MEMBERS do
    Check(AClass.ClassName + '.' + LName + ' is published', IsPublishedProp(AClass, LName));
end;

procedure CheckEditors;
begin
  Check('TRadComboBoxLite uses its Lite properties',
    TRadComboBoxLite.GetPropertiesClass = TRadComboBoxPropertiesLite);
  Check('TRadDBComboBoxLite uses its Lite properties',
    TRadDBComboBoxLite.GetPropertiesClass = TRadComboBoxPropertiesLite);
  Check('TRadLookupComboBoxLite uses its Lite properties',
    TRadLookupComboBoxLite.GetPropertiesClass = TRadLookupComboBoxPropertiesLite);
  Check('TRadDBLookupComboBoxLite uses its Lite properties',
    TRadDBLookupComboBoxLite.GetPropertiesClass = TRadLookupComboBoxPropertiesLite);
  Check('Properties is published on TRadDBLookupComboBoxLite',
    GetPropInfo(TRadDBLookupComboBoxLite, 'Properties').PropType^.Name = 'TRadLookupComboBoxPropertiesLite');
end;

function BuildForm: TLiteForm;
var
  LCombo: TRadComboBoxLite;
  LLookup: TRadLookupComboBoxLite;
begin
  Result := TLiteForm.CreateNew(nil);
  Result.Name := 'Frm';
  LCombo := TRadComboBoxLite.Create(Result);
  LCombo.Name := 'cbLite';
  LCombo.Parent := Result;
  LCombo.Properties.Buttons.Add.Kind := bkEllipsis;
  LLookup := TRadLookupComboBoxLite.Create(Result);
  LLookup.Name := 'lcbLite';
  LLookup.Parent := Result;
  LLookup.Properties.Buttons.Add.Kind := bkEllipsis;
end;

procedure CheckButtons(AForm: TLiteForm; const AStage: string);
var
  LCombo: TRadComboBoxLite;
  LLookup: TRadLookupComboBoxLite;
begin
  LCombo := AForm.FindComponent('cbLite') as TRadComboBoxLite;
  LLookup := AForm.FindComponent('lcbLite') as TRadLookupComboBoxLite;
  Check(AStage + ': combo has 2 buttons', LCombo.Properties.Buttons.Count = 2);
  Check(AStage + ': combo keeps the drop-down button first', LCombo.Properties.Buttons[0].Kind = bkDown);
  Check(AStage + ': combo keeps the ellipsis button', LCombo.Properties.Buttons[1].Kind = bkEllipsis);
  Check(AStage + ': lookup has 2 buttons', LLookup.Properties.Buttons.Count = 2);
  Check(AStage + ': lookup keeps the ellipsis button', LLookup.Properties.Buttons[1].Kind = bkEllipsis);
end;

procedure CheckRoundTrip;
var
  LForm, LCopy: TLiteForm;
  LStream: TMemoryStream;
begin
  LForm := BuildForm;
  try
    CheckButtons(LForm, 'built');
    LStream := TMemoryStream.Create;
    try
      LStream.WriteComponent(LForm);
      LStream.Position := 0;
      LCopy := TLiteForm.CreateNew(nil);
      try
        LStream.ReadComponent(LCopy);
        CheckButtons(LCopy, 'read back');
      finally
        LCopy.Free;
      end;
    finally
      LStream.Free;
    end;
  finally
    LForm.Free;
  end;
end;

procedure CheckRepository;
var
  LForm: TLiteForm;
  LRepo: TcxEditRepository;
  LItem: TRadComboBoxRepositoryLite;
  LLookupItem: TRadLookupComboBoxRepositoryLite;
  LCombo: TRadComboBoxLite;
  LLookup: TRadLookupComboBoxLite;
begin
  LForm := TLiteForm.CreateNew(nil);
  try
    LRepo := TcxEditRepository.Create(LForm);
    LItem := TRadComboBoxRepositoryLite.Create(LForm);
    LItem.Repository := LRepo;
    LItem.Properties.Buttons.Add.Kind := bkEllipsis;
    LLookupItem := TRadLookupComboBoxRepositoryLite.Create(LForm);
    LLookupItem.Repository := LRepo;
    LLookupItem.Properties.Buttons.Add.Kind := bkGlyph;
    LCombo := TRadComboBoxLite.Create(LForm);
    LCombo.Parent := LForm;
    LCombo.RepositoryItem := LItem;
    LLookup := TRadLookupComboBoxLite.Create(LForm);
    LLookup.Parent := LForm;
    LLookup.RepositoryItem := LLookupItem;
    Check('repository: combo shows the item''s 2 buttons', LCombo.ActiveProperties.Buttons.Count = 2);
    Check('repository: lookup shows the item''s glyph button',
      (LLookup.ActiveProperties.Buttons.Count = 2) and (LLookup.ActiveProperties.Buttons[1].Kind = bkGlyph));
  finally
    LForm.Free;
  end;
end;

begin
  try
    Application.Initialize;
    RegisterClasses([TLiteForm, TRadComboBoxLite, TRadLookupComboBoxLite]);
    CheckPublished(TRadComboBoxPropertiesLite);
    CheckPublished(TRadLookupComboBoxPropertiesLite);
    CheckEditors;
    CheckRoundTrip;
    CheckRepository;
  except
    on E: Exception do
    begin
      Inc(GFail);
      Writeln('  [FAIL] unexpected ', E.ClassName, ': ', E.Message);
    end;
  end;
  Writeln;
  Writeln(Format('=== RESULT: %d passed, %d failed ===', [GOk, GFail]));
  if GFail > 0 then
    Halt(1);
end.
