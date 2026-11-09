unit rad.formstate;

{ Entry unit of the form-state system (docs/specs/rad.formstate.md).
  Setup is two components, no code: a TRadAppStorage on the main data module (Folder, User after login,
  OnLoad/OnSave/OnDelete for a database) and a TRadPropertiesStore on each form. Components that keep
  their own state (TRadFormCustomizer, TRADDesktopView, TRadActionList) are listed in the store's Items. }

interface

uses
  System.Classes,
  rad.formstate.core,
  rad.formstate.store,
  rad.formstate.component,
  rad.formstate.dev,
  rad.formstate.customizer,
  rad.formstate.rules,
  Vcl.Forms;

type
  TRadAppStorage = rad.formstate.store.TRadAppStorage;
  TRadAppStorageLoadEvent = rad.formstate.store.TRadAppStorageLoadEvent;
  TRadAppStorageSaveEvent = rad.formstate.store.TRadAppStorageSaveEvent;
  TRadAppStorageDeleteEvent = rad.formstate.store.TRadAppStorageDeleteEvent;
  TRadPropertiesStore = rad.formstate.component.TRadPropertiesStore;
  TRadStateItem = rad.formstate.component.TRadStateItem;
  TRadStoredValue = rad.formstate.component.TRadStoredValue;
  TRadStoredValueType = rad.formstate.component.TRadStoredValueType;
  TRadStateOption = rad.formstate.component.TRadStateOption;
  TRadStateOptions = rad.formstate.component.TRadStateOptions;
  TRadStateEvent = rad.formstate.component.TRadStateEvent;
  TRadStateKeyEvent = rad.formstate.component.TRadStateKeyEvent;
  TRadStateKey = rad.formstate.core.TRadStateKey;
  IRadStateful = rad.formstate.core.IRadStateful;
  IRadStateVersion = rad.formstate.core.IRadStateVersion;
  IRadStateAlways = rad.formstate.core.IRadStateAlways;
  IRadStateProvider = rad.formstate.core.IRadStateProvider;
  IRadStateDesignBound = rad.formstate.core.IRadStateDesignBound;
  TRadGridStateProvider = rad.formstate.dev.TRadGridStateProvider;
  TRadLayoutStateProvider = rad.formstate.dev.TRadLayoutStateProvider;
  TRadFormCustomizer = rad.formstate.customizer.TRadFormCustomizer;
  TRadCustomizeSession = rad.formstate.customizer.TRadCustomizeSession;
  TRadCustomizeRules = rad.formstate.rules.TRadCustomizeRules;
  TRadPermissionMode = rad.formstate.customizer.TRadPermissionMode;
  ERadFormState = rad.formstate.store.ERadFormState;

const
  RAD_CUSTOMIZE_APPEARANCE = rad.formstate.rules.RAD_CUSTOMIZE_APPEARANCE;
  rpRulesAndAllowed = rad.formstate.customizer.rpRulesAndAllowed;
  rpAllowedOnly = rad.formstate.customizer.rpAllowedOnly;
  soPlacement = rad.formstate.component.soPlacement;
  soActiveControl = rad.formstate.component.soActiveControl;
  soProps = rad.formstate.component.soProps;
  soValues = rad.formstate.component.soValues;
  soCustom = rad.formstate.component.soCustom;
  svtVariant = rad.formstate.component.svtVariant;
  svtString = rad.formstate.component.svtString;
  svtInteger = rad.formstate.component.svtInteger;
  svtFloat = rad.formstate.component.svtFloat;
  svtDateTime = rad.formstate.component.svtDateTime;
  svtBoolean = rad.formstate.component.svtBoolean;
  RAD_STATE_FOLDER = rad.formstate.store.RAD_STATE_FOLDER;

type
  TRadReopenProc = reference to procedure(AForm: TCustomForm);

  /// <summary>Actions on saved form states. There is nothing to set up: see the unit header.</summary>
  TRadFormState = class abstract
  private
    class function GetCustomizeRules: string; static;
    class procedure SetCustomizeRules(const AValue: string); static;
  public
    /// <summary>Host hook for ResetForm: close AForm and open it again the same way.</summary>
    class var Reopen: TRadReopenProc;
    /// <summary>Deletes the form's saved state and reopens it through Reopen, so DFM, company layout
    /// and host code apply in their own order. Without Reopen the form closes with a notice.</summary>
    class procedure ResetForm(AForm: TCustomForm); static;
    /// <summary>Puts the user's layers back on top after a layer applied later (the company layout).</summary>
    class procedure Reapply(AOwner: TComponent); static;
    /// <summary>Customizer rules for every form, before each form's own Rules; e.g. RAD_CUSTOMIZE_APPEARANCE.</summary>
    class property CustomizeRules: string read GetCustomizeRules write SetCustomizeRules;
  end;

implementation

uses
  System.UITypes,
  Vcl.Dialogs;

resourcestring
  SResetReopen = 'Formun ayarları sıfırlandı. Form yeniden açıldığında varsayılan görünüm gelir.';

class function TRadFormState.GetCustomizeRules: string;
begin
  Result := TRadFormCustomizer.DefaultRules;
end;

class procedure TRadFormState.SetCustomizeRules(const AValue: string);
begin
  TRadFormCustomizer.DefaultRules := AValue;
end;

class procedure TRadFormState.Reapply(AOwner: TComponent);
begin
  TRadPropertiesStore.ReapplyOwner(AOwner);
end;

class procedure TRadFormState.ResetForm(AForm: TCustomForm);
var
  I: Integer;
begin
  for I := 0 to AForm.ComponentCount - 1 do
    if AForm.Components[I] is TRadPropertiesStore then
      TRadPropertiesStore(AForm.Components[I]).ResetSaved;
  if Assigned(Reopen) then
    Reopen(AForm)
  else
  begin
    MessageDlg(SResetReopen, mtInformation, [mbOK], 0);
    AForm.Close;
  end;
end;

end.
