program FieldFillTest;

{$APPTYPE CONSOLE}

(* TRadFieldCascade.AFills: editing a key field copies more fields from a lookup dataset
   (para_birimi -> simge, kusurat). Also the TRadFieldPairs type its design-time editor binds to. *)

uses
  System.SysUtils, System.Classes, System.Variants, System.TypInfo, Vcl.Forms,
  Data.DB, VirtualTable,
  cxGrid, cxGridLevel, cxGridCustomTableView, cxGridTableView, cxGridDBTableView,
  cxDataUtils, cxDropDownEdit,
  rad.db,
  Rad.Editor.FieldPairs in '..\..\..\packages\Rad.Editor.FieldPairs.pas';

type
  TDfmForm = class(TForm);

var
  GOk: Integer = 0;
  GFail: Integer = 0;

procedure Check(const AName: string; AOk: Boolean; const ADetail: string = '');
begin
  if AOk then
  begin
    Inc(GOk);
    Writeln('  [OK]   ', AName);
  end
  else
  begin
    Inc(GFail);
    Writeln('  [FAIL] ', AName, '  ', ADetail);
  end;
end;

function Doviz(AOwner: TComponent): TVirtualTable;
begin
  Result := TVirtualTable.Create(AOwner);
  Result.AddField('kod', ftString, 10);
  Result.AddField('simge', ftString, 10);
  Result.AddField('kucuk_birim', ftString, 20);
  Result.Open;
  Result.AppendRecord(['TRY', 'TL', 'kurus']);
  Result.AppendRecord(['USD', '$', 'cent']);
  Result.AppendRecord(['EUR', 'E', 'cent']);
  Result.First;
end;

function Fatura(AOwner: TComponent): TVirtualTable;
begin
  Result := TVirtualTable.Create(AOwner);
  Result.AddField('para_birimi', ftString, 10);
  Result.AddField('simge', ftString, 10);
  Result.AddField('kusurat', ftString, 20);
  Result.AddField('ulke', ftString, 20);
  Result.AddField('sehir', ftString, 20);
  Result.Open;
  Result.AppendRecord(['TRY', 'TL', 'kurus', 'Turkiye', 'Istanbul']);
  Result.AppendRecord(['EUR', 'E', 'cent', 'Almanya', 'Berlin']);
  Result.First;
end;

function S(ADataSet: TDataSet; const AField: string): string;
begin
  if ADataSet.FieldByName(AField).IsNull then
    Result := '<null>'
  else
    Result := ADataSet.FieldByName(AField).AsString;
end;

function Build(AOwner: TComponent; out AFatura, ADoviz: TVirtualTable;
  out ALookup: TDataSource): TRadFieldCascade;
var
  LDs: TDataSource;
  LItem: TRadFieldFillItem;
begin
  AFatura := Fatura(AOwner);
  ADoviz := Doviz(AOwner);
  LDs := TDataSource.Create(AOwner);
  LDs.DataSet := AFatura;
  ALookup := TDataSource.Create(AOwner);
  ALookup.DataSet := ADoviz;
  Result := TRadFieldCascade.Create(AOwner);
  Result.Name := 'Cascade1';
  LItem := Result.AFills.Add;
  LItem.KeyField := 'para_birimi';
  LItem.LookupSource := ALookup;
  LItem.LookupKey := 'kod';
  LItem.Fields := 'simge;kusurat=kucuk_birim';
  Result.ADataSource := LDs;
end;

procedure Pairs;
var
  LPairs: TArray<TRadFieldPair>;
begin
  Writeln('=== TRadFieldPairs ===');
  LPairs := TRadFieldPairList.Parse('simge; kusurat = kucuk_birim ;;');
  Check('F01 two pairs parsed', Length(LPairs) = 2, IntToStr(Length(LPairs)));
  Check('F02 single name maps to itself', (LPairs[0].Target = 'simge') and (LPairs[0].Source = 'simge'));
  Check('F03 target=source with spaces', (LPairs[1].Target = 'kusurat') and (LPairs[1].Source = 'kucuk_birim'));
  Check('F04 ToText(Parse) is canonical',
    TRadFieldPairList.ToText(LPairs) = 'simge;kusurat=kucuk_birim', TRadFieldPairList.ToText(LPairs));
  Check('F05 empty text gives no pairs', Length(TRadFieldPairList.Parse('')) = 0);
  Check('F06 TRadFieldPairs has its own type info', TypeInfo(TRadFieldPairs) <> TypeInfo(string));
  Check('F07 Fields is published with that type',
    GetPropInfo(TRadFieldFillItem, 'Fields').PropType^ = TypeInfo(TRadFieldPairs));
end;

procedure Basic;
var
  LOwner: TComponent;
  LF, LD: TVirtualTable;
  LLookup: TDataSource;
  LC: TRadFieldCascade;
  LRecNo: Integer;
begin
  Writeln('=== Fill ===');
  LOwner := TComponent.Create(nil);
  try
    LC := Build(LOwner, LF, LD, LLookup);
    LD.RecNo := 3;
    LRecNo := LD.RecNo;

    LF.Edit;
    LF.FieldByName('para_birimi').AsString := 'USD';
    Check('F08 simge filled', S(LF, 'simge') = '$', S(LF, 'simge'));
    Check('F09 kusurat filled from kucuk_birim', S(LF, 'kusurat') = 'cent', S(LF, 'kusurat'));
    Check('F10 lookup cursor did not move', LD.RecNo = LRecNo, IntToStr(LD.RecNo));
    LF.Cancel;
    Check('F11 Cancel restores', S(LF, 'simge') = 'TL', S(LF, 'simge'));

    LF.Edit;
    LF.FieldByName('simge').AsString := 'TRY!';
    LF.FieldByName('para_birimi').AsString := 'TRY';
    Check('F12 same key again keeps a manual change', S(LF, 'simge') = 'TRY!', S(LF, 'simge'));
    LF.Cancel;

    LF.Next;
    LF.First;
    Check('F13 navigation writes nothing', (S(LF, 'simge') = 'TL') and (LF.State = dsBrowse));

    LF.Edit;
    LF.FieldByName('para_birimi').AsString := 'XXX';
    Check('F14 unknown key clears targets', (S(LF, 'simge') = '<null>') and (S(LF, 'kusurat') = '<null>'));
    LF.Cancel;

    LF.Edit;
    LF.FieldByName('para_birimi').Clear;
    Check('F15 cleared key clears targets', S(LF, 'simge') = '<null>', S(LF, 'simge'));
    LF.Cancel;

    LF.Append;
    LF.FieldByName('para_birimi').AsString := 'EUR';
    Check('F16 works on a new record', S(LF, 'simge') = 'E', S(LF, 'simge'));
    LF.Cancel;

    LF.First;
    LC.AChains.Text := 'ulke;sehir';
    LF.Edit;
    LF.FieldByName('ulke').AsString := 'Almanya';
    LF.FieldByName('para_birimi').AsString := 'USD';
    Check('F17 chains and fills together', (S(LF, 'sehir') = '<null>') and (S(LF, 'simge') = '$'));
    LF.Cancel;

    LD.Close;
    LF.Edit;
    LF.FieldByName('para_birimi').AsString := 'USD';
    Check('F18 closed lookup: row skipped, no error', S(LF, 'simge') = 'TL', S(LF, 'simge'));
    LF.Cancel;
  finally
    LOwner.Free;
  end;
end;

procedure Context;
var
  LOwner: TComponent;
  LF, LD: TVirtualTable;
  LLookup: TDataSource;
  LC: TRadFieldCascade;
  LContext: IRadFieldPairsContext;
  LTarget, LSource: TDataSet;
begin
  Writeln('=== Context and freed lookup ===');
  LOwner := TComponent.Create(nil);
  try
    LC := Build(LOwner, LF, LD, LLookup);
    Check('F19 cascade is a field pairs context', Supports(LC, IRadFieldPairsContext, LContext));
    Check('F20 context gives target and source',
      (LContext <> nil) and LContext.FieldPairsDataSets(LC.AFills[0], 'Fields', LTarget, LSource) and
      (LTarget = LF) and (LSource = LD));
    LContext := nil;
    LLookup.Free;
    Check('F21 freed lookup source is cleared', LC.AFills[0].LookupSource = nil);
    LF.Edit;
    LF.FieldByName('para_birimi').AsString := 'USD';
    Check('F22 edit after the lookup is gone: no error, no write', S(LF, 'simge') = 'TL');
    LF.Cancel;
  finally
    LOwner.Free;
  end;
end;

procedure Dfm;
var
  LForm, LCopy: TDfmForm;
  LF, LD: TVirtualTable;
  LLookup: TDataSource;
  LC: TRadFieldCascade;
  LBin: TMemoryStream;
begin
  Writeln('=== DFM round trip ===');
  RegisterClasses([TDfmForm, TRadFieldCascade, TDataSource, TVirtualTable]);
  LForm := TDfmForm.CreateNew(nil);
  try
    LForm.Name := 'frmFill';
    LC := Build(LForm, LF, LD, LLookup);
    LLookup.Name := 'dsDoviz';
    LBin := TMemoryStream.Create;
    try
      LBin.WriteComponent(LForm);
      LBin.Position := 0;
      LCopy := TDfmForm.CreateNew(nil);
      try
        LBin.ReadComponent(LCopy);
        LC := LCopy.FindComponent('Cascade1') as TRadFieldCascade;
        Check('F23 AFills read back',
          (LC <> nil) and (LC.AFills.Count = 1) and (LC.AFills[0].KeyField = 'para_birimi') and
          (LC.AFills[0].LookupKey = 'kod') and (LC.AFills[0].Fields = 'simge;kusurat=kucuk_birim'));
        Check('F24 LookupSource reference resolved',
          (LC <> nil) and (LC.AFills[0].LookupSource <> nil) and (LC.AFills[0].LookupSource.Name = 'dsDoviz'));
      finally
        LCopy.Free;
      end;
    finally
      LBin.Free;
    end;
  finally
    LForm.Free;
  end;
end;

procedure Grid;
var
  LForm: TForm;
  LF, LD: TVirtualTable;
  LLookup: TDataSource;
  LC: TRadFieldCascade;
  LGrid: TcxGrid;
  LView: TcxGridDBTableView;
  LCol: TcxGridDBColumn;
begin
  Writeln('=== Grid ===');
  LForm := TForm.CreateNew(nil);
  try
    LC := Build(LForm, LF, LD, LLookup);
    LGrid := TcxGrid.Create(LForm);
    LGrid.Parent := LForm;
    LView := LGrid.CreateView(TcxGridDBTableView) as TcxGridDBTableView;
    LGrid.Levels.Add.GridView := LView;
    LView.DataController.DataSource := LC.ADataSource;
    LCol := LView.CreateColumn;
    LCol.DataBinding.FieldName := 'para_birimi';
    LView.CreateColumn.DataBinding.FieldName := 'simge';
    LView.DataController.FocusedRecordIndex := 0;
    LView.DataController.Edit;
    LView.DataController.SetEditValue(LCol.Index, 'USD', evsValue);
    Check('F25 grid edit fills simge', S(LF, 'simge') = '$', S(LF, 'simge'));
    LView.DataController.Cancel;
  finally
    LForm.Free;
  end;
end;

procedure EditorForm;
var
  LOwner: TComponent;
  LF, LD: TVirtualTable;
  LLookup: TDataSource;
  LC: TRadFieldCascade;
  LTarget, LSource: TDataSet;
  LForm: TRadFieldPairsEditorForm;
  LItems: TStrings;
begin
  Writeln('=== Design-time editor form ===');
  LOwner := TComponent.Create(nil);
  try
    LC := Build(LOwner, LF, LD, LLookup);
    TRadFieldPairsEditorForm.DataSetsOf(LC.AFills[0], 'Fields', LTarget, LSource);
    Check('F26 editor finds the datasets through the item''s owner', (LTarget = LF) and (LSource = LD));
    LForm := TRadFieldPairsEditorForm.Create(nil);
    try
      LForm.Prepare(LTarget, LSource, LC.AFills[0].Fields);
      LItems := TcxComboBoxProperties(LForm.colTarget.Properties).Items;
      Check('F27 target combo lists the record fields',
        (LItems.Count = 5) and (LItems.IndexOf('kusurat') >= 0), LItems.CommaText);
      LItems := TcxComboBoxProperties(LForm.colSource.Properties).Items;
      Check('F28 source combo lists the lookup fields',
        (LItems.Count = 3) and (LItems.IndexOf('kucuk_birim') >= 0), LItems.CommaText);
      Check('F29 rows round-trip to the same text',
        LForm.PairsText = 'simge;kusurat=kucuk_birim', string(LForm.PairsText));
      LForm.GridView.DataController.RecordCount := 3;
      LForm.GridView.DataController.Values[2, LForm.colTarget.Index] := 'ulke';
      Check('F30 a row with only a target maps to the same name',
        LForm.PairsText = 'simge;kusurat=kucuk_birim;ulke', string(LForm.PairsText));
    finally
      LForm.Free;
    end;
  finally
    LOwner.Free;
  end;
end;

procedure Run(AProc: TProc; const AName: string);
begin
  try
    AProc();
  except
    on E: Exception do
    begin
      Inc(GFail);
      Writeln('  [CRASH] ', AName, ': ', E.ClassName, ': ', E.Message);
    end;
  end;
end;

begin
  Application.Initialize;
  Run(Pairs, 'Pairs');
  Run(Basic, 'Basic');
  Run(Context, 'Context');
  Run(Dfm, 'DFM');
  Run(Grid, 'Grid');
  Run(EditorForm, 'EditorForm');
  Writeln;
  Writeln(Format('=== RESULT: %d passed, %d failed ===', [GOk, GFail]));
  if GFail > 0 then
    ExitCode := 1;
end.
