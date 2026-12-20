
unit Rad.Register;

interface
uses System.Classes,System.Variants,Vcl.Controls,vcl.forms,Vcl.ActnList,System.Actions
,cxEditRepositoryEditor
//, cxEdit,cxFilterControlUtils ,cxDropDownEdit,

;

procedure Register;


implementation
 uses SqlClassesUni
 ,rad.rtl, rad.vcl, rad.formstate.store, rad.formstate.component, rad.formstate.customizer
 ,rad.db, Permission.Edit
 ,Rad.Dev
 ,rad.tms.formtabs
 ,rad.desktop.view, rad.commands, rad.search, rad.svgimagelist, rad.stilkatalog, rad.dev.numara
,rad.ebelge
 //,Aksa.Collections,Aksa.BoundLabel
 //,Aksa.Vcl

 //,Aksa.Dev,Aksa.Dev.Extra,Aksa.Dev.FilterLookupEdit
 //,Rad.TMS

 //Aksa.DB,Aksa.Filtre, Aksa.Vcl,Aksa.Secure ,Vcl.BoundLabel
 //DevExpress
 //,sDBCreatorU,sDBMsSqlU, sEventCollectionU, sFieldCollectionU,sTableCollectionU
 ;


  procedure Register;
  begin

  //RegisterClass(TAksaForm);
  //RegisterNoIcon([TBase_DataModul,TAksaForm]);
  //RegisterCustomModule(TAksaForm, TCustomModule);
  //RegisterCustomModule(TBase_DataModul, TDataModuleCustomModule);

  RegisterComponents('RadKon',[
  TRadAppStorage,TRadPropertiesStore,TRadFormCustomizer,TRadActionList
  ,TRadPermission//TAksaPropertiesStore,TAksaActionList,TAksaCmdList
  ,TRadConnection,TRadQuery,TRadEventHandler,TRadUnitOfWork
  ,TRadLookupComboBox,TRadDBLookupComboBox,TRadComboBox,TRadDBComboBox
  ,TRadComboBoxLite,TRadDBComboBoxLite,TRadLookupComboBoxLite,TRadDBLookupComboBoxLite
  ,TRadFieldCascade
  ,TRadCheckComboBox,TRadDBCheckComboBox
  ,TRadCheckListBox,TRadDBCheckListBox
  ,TRadButtonEdit,TRadDBButtonEdit,TRadImageComboBox,TRadDBImageComboBox
  ,TRadExtLookupComboBox,TRadDBExtLookupComboBox,TRadPopupEdit,TRadDBPopupEdit
  ,TRadFormTabs
  ,TRADDesktopView, TRADCommands, TRadSearchBox, TRadSvgImageList, TRadStilKatalogu
  ,TRadEBelge
  {
  TDepoValue,TStickyLabel
  //TCommadList,
  ,TAksaActionList


  //TSecureManager,TUSersForm,

  ,TaDBNavigator
  //,TFiltreTable

  }
  ]); //TUSersForm,TUserManager TSecurityManager,TSecurityForms

  RegisterActions('RadKon', [TRadAction, TRadDataSetPost, TRadDataSetCancel], nil);

  //RegisterComponents('SDK DB', [TsDBMsSql, TsDBCreator]);
  end;



initialization

  //RegisterEditRepositoryItem(TEditRepositoryFilterLookupEditItem, 'TEditRepositoryFilterLookupEditItem');//   ayraç |
  RegisterEditRepositoryItem(TRadComboBoxRepository, 'Rad ComboBox');//   ayraç |
  RegisterEditRepositoryItem(TRadCheckComboBoxRepository, 'Rad CheckComboBox');
  RegisterEditRepositoryItem(TRadButtonEditRepository, 'Rad ButtonEdit');
  RegisterEditRepositoryItem(TRadImageComboBoxRepository, 'Rad ImageComboBox');
  RegisterEditRepositoryItem(TRadExtLookupComboBoxRepository, 'Rad ExtLookupComboBox');
  RegisterEditRepositoryItem(TRadPopupEditRepository, 'Rad PopupEdit');
  RegisterEditRepositoryItem(TRadLookupComboBoxRepository, 'Rad LookupComboBox');//   ayraç |
  RegisterEditRepositoryItem(TRadComboBoxRepositoryLite, 'Rad ComboBox Lite');
  RegisterEditRepositoryItem(TRadLookupComboBoxRepositoryLite, 'Rad LookupComboBox Lite');
  RegisterEditRepositoryItem(TRadNumaraRepositoryItem, 'Rad Numara (telefon, IBAN, VKN)');

  //GetRegisteredEditProperties.Register(TAkComboBoxDBProperties, 'TcxEditRepositoryComboBoxDBItem');
  //FilterEditsController.Register(TAkComboBoxDBProperties, TcxFilterComboBoxHelper);
  //dxUnitsLoader.AddUnit(SysInit.HInstance, dxThisUnitName, nil, TcxInplaceComboBoxCustomDrawHelper.Finalize);

finalization

  //UnRegisterEditRepositoryItem(TEditRepositoryFilterLookupEditItem);
  UnRegisterEditRepositoryItem(TRadComboBoxRepository);
  UnRegisterEditRepositoryItem(TRadLookupComboBoxRepository);
  UnRegisterEditRepositoryItem(TRadComboBoxRepositoryLite);
  UnRegisterEditRepositoryItem(TRadLookupComboBoxRepositoryLite);
  UnRegisterEditRepositoryItem(TRadCheckComboBoxRepository);
  UnRegisterEditRepositoryItem(TRadButtonEditRepository);
  UnRegisterEditRepositoryItem(TRadImageComboBoxRepository);
  UnRegisterEditRepositoryItem(TRadExtLookupComboBoxRepository);
  UnRegisterEditRepositoryItem(TRadPopupEditRepository);

  //FilterEditsController.Unregister(TcxComboBoxProperties, TcxFilterComboBoxHelper);
  //dxUnitsLoader.RemoveUnit(SysInit.HInstance, dxThisUnitName, TcxInplaceComboBoxCustomDrawHelper.Finalize);

end.
