unit rad.commands.Tests;

(* TRADCommands (rad.commands) and the designable TRadSearchBox (rad.search): sources from the
   collection, freed lists, permission, shared usage counts, DFM streaming, edit hooking, ribbon/bar edit
   item hooking (BarItem). *)

interface

uses
  DUnitX.TestFramework,
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  System.Actions,
  Vcl.ActnList,
  Vcl.Menus,
  Vcl.Forms,
  cxTextEdit,
  dxBar,
  cxBarEditItem,
  rad.desktop.commands,
  rad.commands,
  rad.search;

type
  [TestFixture]
  TCommandsTests = class
  private
    FForm: TForm;
    FList: TActionList;
    FMenu: TMainMenu;
    FCmds: TRADCommands;
    FRan: TStringList;
    FExecuted: TStringList;
    FDenied: string;
    FUsageChanges: Integer;
    procedure ActionRun(Sender: TObject);
    procedure MenuRun(Sender: TObject);
    procedure Allow(Sender: TObject; const AId: string; var AAllowed: Boolean);
    procedure Executed(Sender: TObject; const AId: string);
    procedure UsageChange(Sender: TObject);
    function AddAction(AList: TActionList; const AName, ACaption: string): TAction;
    function Ids: string;
  public
    [Setup] procedure Setup;
    [TearDown] procedure TearDown;
    [Test] procedure Sources_ActionListAndMenu_FillCatalog;
    [Test] procedure IdOf_MenuCommand_GroupUnnamedAndForeignGiveEmpty;
    [Test] procedure Sources_TwoListsSamePrefix_Merge;
    [Test] procedure Sources_OwnPrefix_KeepsListsApart;
    [Test] procedure FreedActionList_LeavesCatalog;
    [Test] procedure OnAllow_AskedOnResolveExecuteAndAll;
    [Test] procedure Execute_CountsUsage_SearchAndDesktopShareIt;
    [Test] procedure CountUsage_False_DoesNotCount;
    [Test] procedure Invalidate_NotifiesListeners;
    [Test] procedure Streaming_SourcesSurviveDfm;
    [Test] procedure SearchBox_HooksAtRuntime_GivesEventsBack;
    [Test] procedure SearchBox_EditFreedFirst_NoError;
    [Test] procedure SearchBox_BarItem_HooksAndGivesEventsBack;
    [Test] procedure SearchBox_BarItemFreedFirst_NoError;
    [Test] procedure SearchBox_BarItem_Odakla_FocusesInPlaceEdit;
  end;

implementation

type
  TDemoHost = class(TForm)
  published
    alMain: TActionList;
    actFatura: TAction;
    Cmds: TRADCommands;
  end;

{ TCommandsTests }

procedure TCommandsTests.ActionRun(Sender: TObject);
begin
  FRan.Add(TComponent(Sender).Name);
end;

procedure TCommandsTests.MenuRun(Sender: TObject);
begin
  FRan.Add(TComponent(Sender).Name);
end;

procedure TCommandsTests.Allow(Sender: TObject; const AId: string; var AAllowed: Boolean);
begin
  AAllowed := AId <> FDenied;
end;

procedure TCommandsTests.Executed(Sender: TObject; const AId: string);
begin
  FExecuted.Add(AId);
end;

procedure TCommandsTests.UsageChange(Sender: TObject);
begin
  Inc(FUsageChanges);
end;

function TCommandsTests.AddAction(AList: TActionList; const AName, ACaption: string): TAction;
begin
  Result := TAction.Create(FForm);
  Result.Name := AName;
  Result.Caption := ACaption;
  Result.Category := 'Satış';
  Result.OnExecute := ActionRun;
  Result.ActionList := AList;
end;

function TCommandsTests.Ids: string;
var
  LInfo: TRadDeskCommandInfo;
begin
  Result := '';
  for LInfo in FCmds.All do
    Result := Result + LInfo.Id + ';';
end;

procedure TCommandsTests.Setup;
var
  LItem: TMenuItem;
begin
  FRan := TStringList.Create;
  FExecuted := TStringList.Create;
  FDenied := '';
  FUsageChanges := 0;
  FForm := TForm.CreateNew(nil);
  FList := TActionList.Create(FForm);
  FList.Name := 'alMain';
  AddAction(FList, 'actFatura', 'Satış Faturası');
  AddAction(FList, 'actKasa', 'Kasa Hareketleri');
  FMenu := TMainMenu.Create(FForm);
  FMenu.Name := 'mmMain';
  LItem := TMenuItem.Create(FForm);
  LItem.Name := 'miDosya';
  LItem.Caption := 'Dosya';
  FMenu.Items.Add(LItem);
  LItem.Add(TMenuItem.Create(FForm));
  LItem.Items[0].Name := 'miYedek';
  LItem.Items[0].Caption := 'Yedek Al';
  LItem.Items[0].OnClick := MenuRun;
  FCmds := TRADCommands.Create(FForm);
  FCmds.OnAllow := Allow;
  FCmds.OnExecuted := Executed;
  FCmds.OnUsageChange := UsageChange;
  FCmds.Sources.Add.ActionList := FList;
  FCmds.Sources.Add.Menu := FMenu;
end;

procedure TCommandsTests.TearDown;
begin
  FForm.Free;
  FExecuted.Free;
  FRan.Free;
end;

procedure TCommandsTests.Sources_ActionListAndMenu_FillCatalog;
var
  LInfo: TRadDeskCommandInfo;
begin
  Assert.AreEqual('menu:miYedek;act:actKasa;act:actFatura;', Ids, 'sorted by category, then caption');
  Assert.IsTrue(FCmds.Resolve('act:actFatura', LInfo) = crOk);
  Assert.AreEqual('Satış Faturası', LInfo.Caption);
  Assert.IsTrue(FCmds.Execute('menu:miYedek'));
  Assert.IsTrue(FCmds.Execute('act:actKasa'));
  Assert.AreEqual('miYedek,actKasa', FRan.CommaText);
end;

procedure TCommandsTests.IdOf_MenuCommand_GroupUnnamedAndForeignGiveEmpty;
var
  LDosya, LUnnamed, LForeign: TMenuItem;
  LOther: TMainMenu;
begin
  LDosya := FMenu.Items[0];
  Assert.AreEqual('menu:miYedek', FCmds.IdOf(LDosya.Items[0]), 'the same id as the catalogue');
  Assert.AreEqual('', FCmds.IdOf(LDosya), 'a group is not a command');
  LUnnamed := TMenuItem.Create(FForm);
  LUnnamed.OnClick := MenuRun;
  LDosya.Add(LUnnamed);
  Assert.AreEqual('', FCmds.IdOf(LUnnamed), 'no Name, no id');
  LOther := TMainMenu.Create(FForm);
  LForeign := TMenuItem.Create(FForm);
  LForeign.Name := 'miYabanci';
  LForeign.OnClick := MenuRun;
  LOther.Items.Add(LForeign);
  Assert.AreEqual('', FCmds.IdOf(LForeign), 'a menu that is not a source');
  Assert.AreEqual('', FCmds.IdOf(nil));
end;

procedure TCommandsTests.Sources_TwoListsSamePrefix_Merge;
var
  LSecond: TActionList;
begin
  LSecond := TActionList.Create(FForm);
  AddAction(LSecond, 'actStok', 'Stok Kartları');
  FCmds.Sources.Add.ActionList := LSecond;
  // Like the old EkleAksiyonlar twice: every list keeps the 'act' prefix, saved shortcuts still resolve.
  Assert.IsTrue(Ids.Contains('act:actStok;'), Ids);
  Assert.IsTrue(Ids.Contains('act:actFatura;'), Ids);
end;

procedure TCommandsTests.Sources_OwnPrefix_KeepsListsApart;
var
  LSecond: TActionList;
  LItem: TRADCommandSourceItem;
begin
  LSecond := TActionList.Create(FForm);
  AddAction(LSecond, 'actStok', 'Stok Kartları');
  LItem := FCmds.Sources.Add;
  LItem.Prefix := 'stok';
  LItem.ActionList := LSecond;
  Assert.IsTrue(Ids.Contains('stok:actStok;'), Ids);
  Assert.IsFalse(Ids.Contains('act:actStok;'));
end;

procedure TCommandsTests.FreedActionList_LeavesCatalog;
var
  LInfo: TRadDeskCommandInfo;
begin
  FList.Free;
  Assert.IsNull(FCmds.Sources[0].ActionList, 'FreeNotification nils the item');
  Assert.IsTrue(FCmds.Resolve('act:actFatura', LInfo) = crMissing);
  Assert.AreEqual('menu:miYedek;', Ids);
end;

procedure TCommandsTests.OnAllow_AskedOnResolveExecuteAndAll;
var
  LInfo: TRadDeskCommandInfo;
begin
  FDenied := 'act:actKasa';
  Assert.IsTrue(FCmds.Resolve('act:actKasa', LInfo) = crDenied);
  Assert.IsFalse(FCmds.Execute('act:actKasa'));
  Assert.IsFalse(Ids.Contains('act:actKasa'));
  Assert.AreEqual(0, FRan.Count);
  Assert.AreEqual(0, FExecuted.Count);
end;

procedure TCommandsTests.Execute_CountsUsage_SearchAndDesktopShareIt;
var
  LHits: TRadSearchHits;
begin
  Assert.IsTrue(FCmds.Execute('act:actFatura'));
  Assert.AreEqual(1, FCmds.Usage.Count(TRADCommands.UsageKey('act:actFatura')));
  Assert.AreEqual(1, FUsageChanges);
  LHits := FCmds.Search('satis fat');
  Assert.IsTrue(Length(LHits) > 0, 'Turkish-folded search finds it');
  Assert.AreEqual('act:actFatura', LHits[0].Id);
  Assert.AreEqual('Komutlar', FCmds.Engine.CaptionOf(LHits[0].Provider));
  // The search box runs through the engine: same counter, OnExecuted fires too.
  Assert.IsTrue(FCmds.Engine.Execute(LHits[0]));
  Assert.AreEqual(2, FCmds.Usage.Count(TRADCommands.UsageKey('act:actFatura')));
  Assert.AreEqual('act:actFatura,act:actFatura', FExecuted.CommaText);
  LHits := FCmds.Frequent(5);
  Assert.AreEqual(1, Integer(Length(LHits)));
  Assert.AreEqual(2, LHits[0].UseCount);
end;

procedure TCommandsTests.CountUsage_False_DoesNotCount;
var
  LHits: TRadSearchHits;
begin
  FCmds.CountUsage := False;
  Assert.IsTrue(FCmds.Execute('act:actFatura'));
  LHits := FCmds.Search('fatura');
  Assert.IsTrue(FCmds.Engine.Execute(LHits[0]));
  Assert.AreEqual(0, FCmds.Usage.Count(TRADCommands.UsageKey('act:actFatura')));
  Assert.AreEqual(2, FRan.Count);
end;

procedure TCommandsTests.Invalidate_NotifiesListeners;
var
  LListener: TNotifyEvent;
  LAfterSources: Integer;
begin
  LListener := UsageChange;   // counts calls; any method of this class will do
  FCmds.AddChangeListener(LListener);
  FCmds.AddChangeListener(LListener);
  FCmds.Invalidate;
  Assert.AreEqual(1, FUsageChanges, 'one call per listener, added twice or not');
  FCmds.Sources.Add.ActionList := TActionList.Create(FForm);
  LAfterSources := FUsageChanges;
  Assert.IsTrue(LAfterSources > 1, 'a Sources change notifies');
  FCmds.RemoveChangeListener(LListener);
  FCmds.Invalidate;
  Assert.AreEqual(LAfterSources, FUsageChanges, 'removed listener is not called');
end;

procedure TCommandsTests.Streaming_SourcesSurviveDfm;
var
  LHost, LCopy: TDemoHost;
  LStream: TMemoryStream;
  LInfo: TRadDeskCommandInfo;
begin
  RegisterClasses([TActionList, TAction, TRADCommands]);
  LStream := TMemoryStream.Create;
  try
    LHost := TDemoHost.CreateNew(nil);
    try
      LHost.Name := 'DemoHost';
      LHost.alMain := TActionList.Create(LHost);
      LHost.alMain.Name := 'alMain';
      LHost.actFatura := TAction.Create(LHost);
      LHost.actFatura.Name := 'actFatura';
      LHost.actFatura.ActionList := LHost.alMain;
      LHost.Cmds := TRADCommands.Create(LHost);
      LHost.Cmds.Name := 'Cmds';
      LHost.Cmds.SearchCaption := 'Menü';
      LHost.Cmds.Sources.Add.ActionList := LHost.alMain;
      LStream.WriteComponent(LHost);
    finally
      LHost.Free;
    end;
    LStream.Position := 0;
    LCopy := TDemoHost.CreateNew(nil);
    try
      LStream.ReadComponent(LCopy);
      Assert.IsNotNull(LCopy.Cmds);
      Assert.AreEqual(1, LCopy.Cmds.Sources.Count);
      Assert.AreSame(LCopy.alMain, LCopy.Cmds.Sources[0].ActionList, 'reference fixed up on load');
      Assert.AreEqual('Menü', LCopy.Cmds.SearchCaption);
      Assert.IsTrue(LCopy.Cmds.Resolve('act:actFatura', LInfo) = crOk, 'Loaded built the sources');
    finally
      LCopy.Free;
    end;
  finally
    LStream.Free;
  end;
end;

procedure TCommandsTests.SearchBox_HooksAtRuntime_GivesEventsBack;
var
  LEdit: TcxTextEdit;
  LBox: TRadSearchBox;
begin
  LEdit := TcxTextEdit.Create(FForm);
  LEdit.Parent := FForm;
  LBox := TRadSearchBox.Create(FForm);
  LBox.Commands := FCmds;
  Assert.IsFalse(LBox.Hooked);
  LBox.Edit := LEdit;
  Assert.IsTrue(LBox.Hooked);
  Assert.IsTrue(Assigned(LEdit.OnKeyDown), 'key handling routed through the box');
  LBox.Edit := nil;
  Assert.IsFalse(LBox.Hooked);
  Assert.IsFalse(Assigned(LEdit.OnKeyDown), 'the edit gets its own (empty) handler back');
  LBox.Edit := LEdit;
  FCmds.Free;
  FCmds := nil;
  Assert.IsNull(LBox.Commands, 'FreeNotification nils Commands');
end;

procedure TCommandsTests.SearchBox_EditFreedFirst_NoError;
var
  LEdit: TcxTextEdit;
  LBox: TRadSearchBox;
begin
  LEdit := TcxTextEdit.Create(FForm);
  LEdit.Parent := FForm;
  LBox := TRadSearchBox.Create(nil);
  try
    LBox.Commands := FCmds;
    LBox.Edit := LEdit;
    LEdit.Free;
    Assert.IsNull(LBox.Edit);
    Assert.IsFalse(LBox.Hooked);
  finally
    LBox.Free;
  end;
end;

procedure TCommandsTests.SearchBox_BarItem_HooksAndGivesEventsBack;
var
  LMan: TdxBarManager;
  LItem: TcxBarEditItem;
  LEdit: TcxTextEdit;
  LBox: TRadSearchBox;
begin
  LMan := TdxBarManager.Create(FForm);
  LItem := LMan.AddItem(TcxBarEditItem) as TcxBarEditItem;
  LEdit := TcxTextEdit.Create(FForm);
  LEdit.Parent := FForm;
  LBox := TRadSearchBox.Create(FForm);
  LBox.Commands := FCmds;
  LBox.BarItem := LItem;
  Assert.IsTrue(LBox.Hooked);
  Assert.IsTrue(Assigned(LItem.OnKeyDown), 'key handling routed through the box');
  Assert.IsTrue(Assigned(LItem.OnCurChange), 'text changes routed through the box');
  LBox.BarItem := nil;
  Assert.IsFalse(LBox.Hooked);
  Assert.IsFalse(Assigned(LItem.OnKeyDown), 'the item gets its own (empty) handler back');
  Assert.IsFalse(Assigned(LItem.OnCurChange));
  // Edit ve BarItem birbirini dışlar: biri atanınca öteki bırakılır ve olaylarını geri alır.
  LBox.Edit := LEdit;
  LBox.BarItem := LItem;
  Assert.IsNull(LBox.Edit, 'BarItem releases Edit');
  Assert.IsFalse(Assigned(LEdit.OnKeyDown), 'the released edit gets its handler back');
  Assert.IsTrue(Assigned(LItem.OnKeyDown));
  LBox.Edit := LEdit;
  Assert.IsNull(LBox.BarItem, 'Edit releases BarItem');
  Assert.IsFalse(Assigned(LItem.OnKeyDown));
end;

procedure TCommandsTests.SearchBox_BarItemFreedFirst_NoError;
var
  LMan: TdxBarManager;
  LItem: TcxBarEditItem;
  LBox: TRadSearchBox;
begin
  LMan := TdxBarManager.Create(FForm);
  LItem := LMan.AddItem(TcxBarEditItem) as TcxBarEditItem;
  LBox := TRadSearchBox.Create(nil);
  try
    LBox.Commands := FCmds;
    LBox.BarItem := LItem;
    LItem.Free;
    Assert.IsNull(LBox.BarItem);
    Assert.IsFalse(LBox.Hooked);
  finally
    LBox.Free;
  end;
end;

procedure TCommandsTests.SearchBox_BarItem_Odakla_FocusesInPlaceEdit;
var
  LKey: Word;
  LMan: TdxBarManager;
  LBar: TdxBar;
  LItem: TcxBarEditItem;
  LBox: TRadSearchBox;
begin
  LMan := TdxBarManager.Create(FForm);
  LBar := LMan.AddToolBar;
  LItem := LMan.AddItem(TcxBarEditItem) as TcxBarEditItem;
  LItem.Width := 200;
  LBar.ItemLinks.Add.Item := LItem;
  LBar.Visible := True;
  LBox := TRadSearchBox.Create(FForm);
  LBox.Commands := FCmds;
  LBox.BarItem := LItem;
  FForm.Show;
  Application.ProcessMessages;
  Assert.IsNull(LBox.ActiveEdit, 'no in-place edit before focusing');
  LBox.Odakla;
  Application.ProcessMessages;
  Assert.IsNotNull(LBox.ActiveEdit, 'Odakla opens the in-place edit of the bar item');
  LBox.ActiveEdit.EditingText := 'kasa';
  Assert.AreEqual('kasa', LBox.ActiveEdit.EditingText);
  // Esc sırası: açık listeyi kapatır, sonra metni temizler (ikisinde de kutu tuşu yer, araç çubuğu
  // düzenlemeden çıkmaz), sonra düzenlemeden çıkar. Açık kalan bar düzenlemesi form kapanırken genel bar
  // durumunu askıda bırakır, bu yüzden test düzenlemeden çıkarak biter.
  LKey := VK_ESCAPE;
  LItem.OnKeyDown(LItem, LKey, []);
  Assert.AreEqual(0, Integer(LKey), 'Esc with the list open: handled by the box');
  Assert.AreEqual('kasa', LBox.ActiveEdit.EditingText, 'first Esc keeps the text');
  LKey := VK_ESCAPE;
  LItem.OnKeyDown(LItem, LKey, []);
  Assert.AreEqual(0, Integer(LKey), 'Esc with text: handled by the box');
  Assert.AreEqual('', LBox.ActiveEdit.EditingText, 'second Esc clears the text');
  SendMessage(LBox.ActiveEdit.Handle, WM_KEYDOWN, VK_ESCAPE, 0);
  Application.ProcessMessages;
  Assert.IsNull(LBox.ActiveEdit, 'second Esc leaves the bar edit');
  FForm.Hide;
end;

initialization
  TDUnitX.RegisterTestFixture(TCommandsTests);

end.
