unit Help.Dev;

interface

uses
Winapi.Windows,System.SysUtils,System.UITypes,System.Classes,Vcl.Graphics,Vcl.Menus, Data.DB,System.Rtti,
Vcl.Controls,Vcl.Dialogs,Generics.Collections

,rad.db, rad.sqlfilter
,dxCore, dxCoreGraphics, dxGDIPlusApi,
cxLookAndFeels,cxLookAndFeelPainters, dxSkinsCore, dxSkinsLookAndFeelPainter,
help.dev.skin,

cxNavigator, cxDBNavigator,
cxEdit, cxButtonEdit, cxMaskEdit, cxTextEdit, cxSpinEdit, cxDBEdit,
cxImageComboBox,


cxTL,cxDBTL,

cxGrid, cxVGrid, cxGridTableView, cxGridCustomView, cxGridCustomTableView, cxGridDBTableView,

cxGridDBDataDefinitions,cxGridLayoutView,cxGridDetachedEditForm,cxGridInplaceEditForm
;



type
     TcxGridDetachedEditFormAcces =class (TcxGridDetachedEditForm);

    TcxRootLookAndFeelhelp = class helper for TcxCustomLookAndFeelController
      function _AsVariant: Variant;
      (* Uc'u de FONKSIYON olarak bildirilmisti ama hicbiri Result'a bir sey
         atamiyordu (W1035) - "LSkin := X._Load;" yazan biri COP bir isaretci
         alirdi. Tek cagiran (dm.dev.pas) zaten deyim olarak kullaniyor, yani
         prosedure cevirmek hicbir kullanimi bozmuyor. *)
      procedure _FromVariant(v: variant);
      procedure _Save;
      procedure _Load;
    end;

    TcxCustomTextEditHelp = class helper for TcxCustomTextEdit
     function _DataSet:TDataSet;
     function _Field:TField;
     function _GridItem:TcxCustomGridTableItem;
     Function _ColDB:TcxGridDBColumn;
     /// <summary>Bu editorun "sahibi": gridde inplace ise ilgili KOLON,
     /// degilse editorun kendisi. Paylasilan bir RepositoryItem uzerinden
     /// calisan ortak bir olay isleyicisinin "su an kimi sunuyorum"
     /// sorusuna verdigi cevap budur.</summary>
     /// <remarks>Neden gerekli: bir RepositoryItem'a bagli TUM tuketiciler
     /// Properties'in AYNI ornegini paylasir (olculdu), dolayisiyla
     /// Sender/Properties'e bakarak tuketici ayirt edilemez.</remarks>
     function _Host: TComponent;
   end;

    (* Paylasilan bir edit repository item'ini KULLANAN bilesenleri bulur.

       Stok DevExpress item'leriyle de calisir: dinleyici listesi
       TcxEditRepositoryItem'da strict private oldugu icin okunamaz, bu yuzden
       burada bilesen agaci TARANIR. Tam ve ucuz yol torun sinifta
       (Rad.Dev'deki TRadEditRepositoryItem.ConsumerCount/Consumers) - o
       AddListener'i override ederek gercek listeyi tutar. Buradaki tarama
       o torune ihtiyac duymayan genel kullanim icindir.

       SINIR: tarama, ARoot'un bilesen agaci ile gridlerin View/Item
       agaclarini gezer. IDE'de tasarlanmis formlarda kolonlar zaten formun
       bilesenidir; calisma zamaninda uretilmis ve hicbir gride bagli olmayan
       bir kolon bulunamaz. *)
    TcxEditRepositoryItemHelp = class helper for TcxEditRepositoryItem
      /// <summary>AConsumer (editor ya da grid kolonu) bu item'i mi kullaniyor?</summary>
      function _IsUsedBy(AConsumer: TComponent): Boolean;
      /// <summary>ARoot altinda bu item'i kullanan editor ve kolonlar.
      /// ARoot bos birakilirsa item'in kendi Owner'i taranir.</summary>
      function _Consumers(ARoot: TComponent = nil): TArray<TComponent>;
      /// <summary>_Consumers'in uzunlugu.</summary>
      function _ConsumerCount(ARoot: TComponent = nil): Integer;
    end;

    TcxSpinEditHelper = class helper for TcxCustomSpinEdit
      procedure _DownButton(const BtnIndex: Integer =
        cxSpinBackwardButtonIndex);
      procedure _ValueUp;
      procedure _ValueDown;
    end;

    TcxImageComboBoxItemsHelp = class helper for TcxImageComboBoxItems
      function _Add(const AImg: Integer; const ADescription: string; const AValue: Variant; const ATag: Integer = 0): TcxImageComboBoxItem;
    end;

    TcxNavigatorControlButtonsHelper = class helper for TcxCustomNavigatorButtons
      procedure _TR;
      procedure _Visible(const AutoCmds: TRadQueryCmds);
    end;

    TcxGridTableOptionsDataHelper = class helper for TcxGridTableOptionsData

    end;

    TcxCustomGridTableViewhelper = class helper for TcxCustomGridTableView
    public
      function _EditMode(const IsEdit:Boolean; const aVisibleButton:Boolean=true) :TcxCustomGridTableView;
      //function _ID:Variant;
      function _IDS: TArray<Variant>;
      function _RecNolar: TArray<Integer>;
      procedure _EofGrid(const Proc:TProc<TcxCustomGridRecord>; const aSync:Boolean=false);
      /// <summary>AKosul True dönen veri satırlarını seçer, önceki seçimi temizler; seçilen satır sayısı döner. Çoklu
      /// seçim açık olmalı. Kapalı grubun içindeki satır seçilmez. Grid mode'da grid gezilir (odak her satırdan geçer
      /// ve son satırda kalır).</summary>
      function _Sec(const AKosul: TFunc<TcxCustomGridRecord, Boolean>): Integer;
    end;

(*  ── Tuketici erisimcileri ────────────────────────────────────────────────
    Bir zincir/ortak olay isleyicisinin elinde bir TComponent olur - ama bu
    bilesen formdaki bir EDITOR de olabilir, bir GRID KOLONU da. Asagidaki
    yordamlar ikisini de kabul eder ve ayirt etmeyi cagirandan alir.

    TDev.OwnProperties NEDEN ONEMLI: bir RepositoryItem'a bagli tum tuketiciler
    Properties'in AYNI ornegini paylasir; ama her tuketici KENDI Properties
    nesnesini de korur ve o nesne DFM'e yazilir (olculdu, DfmRoundTripTest).
    Yani "ortak davranis = item, yere ozel yuk = kendi Properties" deseni
    calisir. Bu yordam o yere ozel nesneyi verir - ActiveProperties/
    GetProperties ise PAYLASILAN olani verir, ikisi karistirilmamalidir.

    ! Grid kolonunda kendi Properties nesnesi ancak PropertiesClass (ya da
      DFM'de PropertiesClassName) atanmissa OLUSUR; atanmamissa nil doner.  *)

type
  /// <summary>DevExpress helpers that have no single type to extend.</summary>
  TDev = class abstract
  public
    /// <summary>Tuketicinin KENDI Properties nesnesi (paylasilan degil).
    /// Kolonda PropertiesClass atanmamissa nil doner.</summary>
    class function OwnProperties(AConsumer: TComponent): TcxCustomEditProperties; static;
    /// <summary>Tuketicinin ETKIN Properties'i - repository item varsa onunki.</summary>
    class function ActiveProperties(AConsumer: TComponent): TcxCustomEditProperties; static;
    /// <summary>Editorun EditValue'su; kolonda odakli kaydin degeri.</summary>
    class function ValueOf(AConsumer: TComponent): Variant; static;
    /// <summary>Kolonun Caption'i; editorde bagli kolonunki, yoksa bilesen adi.</summary>
    class function CaptionOf(AConsumer: TComponent): string; static;
    /// <summary>Bagli TDataSet; cozulemezse nil.</summary>
    class function DataSetOf(AConsumer: TComponent): TDataSet; static;
    /// <summary>Bagli TField; cozulemezse nil.</summary>
    class function FieldOf(AConsumer: TComponent): TField; static;
    /// <summary>Odagin bulundugu editor; yoksa nil. Odak editorun IC denetimindedir (TcxCustomInnerTextEdit),
    /// bu yuzden 'ActiveControl is TcxCustomEdit' her zaman False'tur; bu islev yerine kullanilir.</summary>
    class function ActiveEdit: TcxCustomEdit; static;
    /// <summary>Writes an open editor's value to its data before a Post: a cxGrid inplace editor into the
    /// grid's record, a data-bound editor into its field. Nil does nothing. RadCommitEditors (rad.rtl,
    /// TRadDataSetPost) calls it for the focused editor.</summary>
    class procedure CommitEdit(AEdit: TcxCustomEdit); static;
    /// <summary>Drops an open cxGrid inplace editor's change (RadCancelEditors). A stand-alone data-bound
    /// editor needs nothing: the dataset's Cancel reloads it.</summary>
    class procedure CancelEdit(AEdit: TcxCustomEdit); static;
    /// <summary>Editorun degerini filtre kosuluna cevirir; bos editor kosul yazmaz. TcxTextEdit, TcxMaskEdit,
    /// TcxButtonEdit: Contains (harf duyarsiz). TcxCheckComboBox: isaretli Description'lar InList. Digerleri: Equal.
    /// TcxCheckBox AllowGrayed olmali (gri = bos); yoksa isaretsiz durum False kosulu yazar.</summary>
    class procedure EditToFilter(const AFilter: IRadSqlFilter; const AField: string; AEdit: TcxCustomEdit); static;
    /// <summary>Editor degerini dilden bagimsiz saklanacak bicimde verir. TcxCheckComboBox: isaretli Description'lar
    /// JSON dizisi (["TRY","USD"]; EditValue DevExpress'e ozgu ";3:TRY3:USD" bicimindedir). Digerleri: EditValue.</summary>
    class function EditGetValue(AEdit: TcxCustomEdit): Variant; static;
    /// <summary>_EditGetValue degerini editore yazar; JSON'dan metin donen tarihi (yyyy-mm-dd...) TDate'e cevirir.</summary>
    class procedure EditSetValue(AEdit: TcxCustomEdit; const AValue: Variant); static;
    /// <summary>AOwner'ın (ve sahip olduğu frame'lerin) TreeList / VerticalGrid gibi denetimlerinde yerleşik
    /// navigator'ın fare izlemesini bitirir. Formun yok edilmesinden önce çağrılır (BeforeDestruction).
    /// Neden: DevExpress 26.2.3 TcxCustomNavigatorSiteViewInfo fare üstünden geçince BeginMouseTracking ile izlemeye
    /// girer, yok edilirken EndMouseTracking çağırmaz (cxInplaceContainer); fare navigator'ın üstündeyken form
    /// kapanırsa izleme zamanlayıcısı serbest bırakılmış nesneyi çağırır (EAccessViolation, okuma 0x0000000C,
    /// TcxNavigatorViewInfo.GetButtonCount). DevExpress düzeltince kaldırılır.</summary>
    class procedure ReleaseNavigatorTracking(AOwner: TComponent); static;
    /// <summary>APanel'i AYer'in altında açılan tek ortak popup'ta gösterir (DevExpress TdxCalloutPopup: skin ile
    /// çizilir; dışarı tıklama, Esc ya da pencere değişince kapanır). Panel kapanınca eski Parent'ına, boyutuna ve
    /// görünürlüğüne döner (dxCallOutPopup RestorePopupControlData, 26.2.3). Açık bir popup varsa önce o kapanır
    /// (AKapaninca'sı çalışır). AKapaninca her kapanışta bir kez çağrılır. ERPPlus ui-components.md 30: popup
    /// editörü olmayan her popup bu çağrıdan geçer; bileşen değişirse yalnız burası değişir.</summary>
    class procedure PopupGoster(APanel, AYer: TWinControl; const AKapaninca: TProc = nil); overload; static;
    /// <summary>Aynısı, AYer'in içindeki bir bölgenin (navigatör düğmesi, hücre; AYer'in istemci koordinatı) yanında.
    /// Bölge formun sağ yarısındaysa panel bölgenin sağ kenarına hizalanır, yoksa sol kenarına: formdan taşmaz.
    /// </summary>
    class procedure PopupGoster(APanel, AYer: TWinControl; const ABolge: TRect; const AKapaninca: TProc = nil);
      overload; static;
    /// <summary>Açık popup'ı kapatır; açık değilse bir şey yapmaz.</summary>
    class procedure PopupKapat; static;
    /// <summary>Ortak popup şu an açık mı.</summary>
    class function PopupAcik: Boolean; static;
    /// <summary>Dikkat çeken uyarı satırı (bir kaydın neden salt okunur olduğu gibi): kalın, skin'in Danger rengi.
    /// Layout öğesi başlığına yazılır (BBCode); renk yazıldığı anda skin'den okunur. Boş metin boş döner.
    /// ERPPlus ui-components.md 32.</summary>
    class function UyariMetni(const AMetin: string): string; static;
    /// <summary>Bilgi satırı "Başlık: değer", başlık kalın (BBCode). Boş değer "-" gösterilir; değerdeki köşeli
    /// parantez biçim etiketi sayılmaz.</summary>
    class function BilgiMetni(const ABaslik, ADeger: string): string; static;
    /// <summary>Adlı rengin (Success, Danger ...) etkin skindeki değeri; skin değişince yeniden okunur.</summary>
    class function AdliRenk(AKind: TdxNamedColorKind): TColor; static;
  private
    class var FPopup: TComponent;
    class procedure PopupAc(APanel, AYer: TWinControl; const ABolge: TRect; ASaga: Boolean; const AKapaninca: TProc);
      static;
    class function AdliRenkMetni(AKind: TdxNamedColorKind): string; static;
  end;

  TcxEditorRowHelp = class helper for TcxEditorRow
  public
   function _SetName(const aName:string):TcxEditorRow;
  end;

  TcxVerticalGridHelp = class helper for TcxVerticalGrid
  public
    function _Add(const ACaption:string):TcxEditorRow;
  end;


function _OwnProperties(AConsumer: TComponent): TcxCustomEditProperties; deprecated 'Use TDev.OwnProperties';
function _ActiveProperties(AConsumer: TComponent): TcxCustomEditProperties; deprecated 'Use TDev.ActiveProperties';
function _ValueOf(AConsumer: TComponent): Variant; deprecated 'Use TDev.ValueOf';
function _CaptionOf(AConsumer: TComponent): string; deprecated 'Use TDev.CaptionOf';
function _DataSetOf(AConsumer: TComponent): TDataSet; deprecated 'Use TDev.DataSetOf';
function _FieldOf(AConsumer: TComponent): TField; deprecated 'Use TDev.FieldOf';
function _ActiveEdit: TcxCustomEdit; deprecated 'Use TDev.ActiveEdit';
procedure _EditToFilter(const AFilter: IRadSqlFilter; const AField: string; AEdit: TcxCustomEdit); deprecated 'Use TDev.EditToFilter';
function _EditGetValue(AEdit: TcxCustomEdit): Variant; deprecated 'Use TDev.EditGetValue';
procedure _EditSetValue(AEdit: TcxCustomEdit; const AValue: Variant); deprecated 'Use TDev.EditSetValue';














type
  (* DevExpress skin renklerinin, DevExpress OLMAYAN bilesenler (scControls, TMS...) icin
     anlamsal karsiliklari. Bilesenler DevExpress'in renk adlarini bilmez, yalniz bu
     alanlari okur. Skin ya da palet degisince Init'in kaydettigi dinleyici alanlari
     yeniler ve OnChanged'i tetikler.

     Kullanim: acilista bir kez TSkinRenk.Init; sonra SkinRenk.Content gibi oku.

     Renkler skin renk ADLARINDAN degil, aktif boyayicidan (RootLookAndFeel.Painter) gelir: boyayici
     paleti uygular, skinde olmayan rengi kendisi tamamlar ve skin yokken de calisir. Basligin rengi
     boyayicinin DefaultHeaderColor'i degil, cxGroupBox basliginin gercekten cizilen rengidir: WXI'de
     DefaultHeaderColor $AFAFAF verirken ekrandaki baslik $FAFAFA (SkinRenkTest). Her alan duz RGB'dir
     (clDefault/clNone/sistem rengi olmaz). *)
  TSkinRenk = record
    /// <summary>cxGroupBox basligi bandi ve yazisi; kenar/cizgi rengi (grid cizgisi).</summary>
    HeaderFill, HeaderText, HeaderBorder,
    /// <summary>Editor/icerik zemini ve yazisi.</summary>
    Content, ContentText,
    /// <summary>Secili kayit (grid secili satiri) zemini ve yazisi.</summary>
    Selection, SelectionText,
    /// <summary>Arama sonucu vurgusu ve yazisi; skin vermiyorsa sari/siyah.</summary>
    SearchHighlight, SearchHighlightText,
    /// <summary>Odaktaki editorun zemini ve yazisi (dm.dev bunu uygular): arama vurgusuyla ayni cift.</summary>
    Focus, FocusText: TColor;
    /// <summary>Renkler yenilendikten sonra, ana thread'de cagrilir.</summary>
    class var OnChanged: TNotifyEvent;
    /// <summary>Renkleri ilk kez doldurur ve skin degisimine kaydolur (tekrar cagri zararsiz).</summary>
    class procedure Init; static;
    /// <summary>Renkleri boyayicidan yeniden okur ve OnChanged'i tetikler. Dinleyici kendisi cagirir.</summary>
    class procedure Yenile; static;
  end;


  TdxSkinHelp = class(help.dev.skin.TdxSkinInfoHelp);
var
  SkinRenk: TSkinRenk;

implementation
 uses
 Vcl.Forms, System.Variants, cxCheckComboBox, cxCalendar, cxGraphics, cxGeometry,cxFormats, cxControls,
 cxInplaceContainer, dxCallOutPopup,

 rad, rad.rtl,
 mormot.core.base,mormot.core.variants, mormot.core.text
 ;

 const
  SAnahtarYok = 'Seçili kayıtlar okunamıyor: listenin anahtar alanı (KeyFieldNames) tanımlı değil.';
  SGridModeSecim = 'Seçili kayıtlar grid mode açıkken bu yolla okunamaz.';
  SCokluSecimKapali = 'Satır seçimi için görünümün çoklu seçimi (OptionsSelection.MultiSelect) açık olmalı.';

type
  /// Ortak popup'ın sahibi: TdxCalloutPopup.OnHide bir nesne yöntemi ister, kapanış işini (TProc) bu taşır.
  TPopupSahibi = class(TComponent)
  public
    Popup: TdxCalloutPopup;
    Kapaninca: TProc;
    procedure Gizlendi(Sender: TObject);
  end;

procedure TPopupSahibi.Gizlendi(Sender: TObject);
var
  LIs: TProc;
begin
  LIs := Kapaninca;
  Kapaninca := nil;   // tek sefer; sıradaki PopupGoster kendi işini koyar
  if Assigned(LIs) then
    LIs();
end;

type
  (* TcxCustomEdit.Properties PROTECTED'tir (cxEdit.pas) - her somut editor
     onu kendi tipiyle yeniden bildirir. Genel bir yordam taban uzerinden
     erisemez; erisim sinifi bu dosyanin zaten kullandigi deyim
     (bkz. TcxGridDetachedEditFormAcces). *)
  TcxCustomEditAccess = class(TcxCustomEdit);
{ TcxRootLookAndFeelhelp }

function TcxRootLookAndFeelhelp._AsVariant: Variant;
begin
 ObjectToVariant(Self,Result, [woStoreStoredFalse]); //woEnumSetsAsText
 TDocVariantData(Result).Delete(['Name','Tag','OnPopupSysMenu','OnSkinControl','OnSkinForm']);
end;

procedure TcxRootLookAndFeelhelp._FromVariant( v: variant);
begin
   try
    Self.BeginUpdate;
    TcxRootLookAndFeel.Instance.BeginUpdate;
    DocVariantToObject(TDocVariantData(v),self);
  finally
    TcxRootLookAndFeel.Instance.EndUpdate;
    Self.EndUpdate;
    TdxVisualRefinements.LightStyleMode := lsmOnlyBorders;
   end;

end;



procedure TcxRootLookAndFeelhelp._Load;
begin
 _FromVariant(TRadApp.Config.GetValue('skin',varNull));
end;

procedure TcxRootLookAndFeelhelp._Save;
begin
   TRadApp.Config.SetValue('skin',_AsVariant);
end;

{ TcxNavigatorControlButtonsHelper }

procedure TcxNavigatorControlButtonsHelper._TR;
Procedure up(Btn:TcxNavigatorButton;Img:Byte;Hints:String);
begin
  Btn.ImageIndex:=Img;
  //Btn.Hint:=Hints;
end;
begin

    Up(Self.Append,0,'Kayıt Ekle');
    Up(Self.Cancel,1,'Düzenlemeyi İptal Et');
    Up(Self.Delete,2,'Aktif Kaydı Sil');
    Up(Self.Edit,3,'Kaydı Düzenle');
    Up(Self.Filter,4,'Filtre Oluştur');
    Up(Self.First,5,'İlk Kayıt');
    Up(Self.GotoBookmark,6,'Yerimi ne git');
    Up(Self.Insert,7,'Kayıt Ekle');
    Up(Self.Last,8,'Son Kayıt');
    Up(Self.Next,9,'Sonraki Kayıt');
    Up(Self.NextPage,10,'Sonraki Sayfa');
    Up(Self.Post,11,'Kaydet');
    Up(Self.Prior,12,'Önceki kayıt');
    Up(Self.PriorPage,13,'Önceki Sayfa');
    Up(Self.Refresh,14,'Yenile');
    Up(Self.SaveBookmark,15,'Yerimi Kaydet');
    Self.GotoBookmark.Visible:=False;
    Self.SaveBookmark.Visible:=False;
    Self.NextPage.Visible:=False;
    Self.PriorPage.Visible:=False;

end;

procedure TcxNavigatorControlButtonsHelper._Visible(const AutoCmds: TRadQueryCmds);
begin
      Insert.Visible:=not (rcNoInsert in AutoCmds);
      Append.Visible:=Insert.Visible;

      Delete.Visible:=not (rcNoDelete in AutoCmds);

      Edit.Visible:=not (rcNoEdit in AutoCmds);
      Post.Visible:=Edit.Visible;
      Cancel.Visible:=Edit.Visible;
end;

{ TcxSpinEditHelper }

procedure TcxSpinEditHelper._DownButton(const BtnIndex: Integer);
begin
  Self.Increment(TcxSpinEditButton(BtnIndex));
  Self.PostEditValue;

end;

procedure TcxSpinEditHelper._ValueDown;
begin
  _DownButton(0);
end;

procedure TcxSpinEditHelper._ValueUp;
begin
_DownButton(1);
end;

{ TcxImageComboBoxItemsHelp }

  function TcxImageComboBoxItemsHelp._Add(const AImg: Integer; const ADescription: string; const AValue: Variant; const ATag: Integer):
    TcxImageComboBoxItem;
  begin
    Result := Add;
    Result.ImageIndex := AImg;
    Result.Description := ADescription;
    Result.Value := AValue;
    Result.Tag := ATag;
  end;

{ TcxCustomTextEditHelp }

  function TcxCustomTextEditHelp._ColDB: TcxGridDBColumn;
  var
    LItem: TcxCustomGridTableItem;
  begin
    { Sert cast yerine denetimli: _GridItem nil de donebilir, DB OLMAYAN bir
      kolon da (TdxLayoutControl dalinda GridViewItem herhangi bir item
      olabilir). Ikisinde de nil dogru cevap. }
    Result := nil;
    LItem := _GridItem;
    if LItem is TcxGridDBColumn then
      Result := TcxGridDBColumn(LItem);
  end;

  function TcxCustomTextEditHelp._DataSet: TDataSet;
  var
    LCol: TcxGridDBColumn;
  begin
    { Eskiden: _ColDB nil oldugunda (gridde inplace OLMAYAN her editor - yani
      formdaki siradan bir combo) dogrudan nil uzerinden alan zinciri
      cozuluyor ve ERISIM IHLALI aliniyordu. Artik her adim korunuyor. }
    Result := nil;
    (* HER DB editoru: DataBinding'i TcxDBEditDataBinding olan editor (formdaki
       TcxDBComboBox, TRadDBComboBox, TcxDBButtonEdit ...). Eskiden yalnizca
       TcxDBButtonEdit taniniyordu; digerleri nil donuyordu. Ayni sinama
       GetcxDBEditDataLink'te de var (cxDBEdit.pas:1389-1395). Gridin hucre
       editoru DB editoru DEGILDIR ve asagidaki kolon yoluna duser. *)
    if TcxCustomEditAccess(Self).DataBinding is TcxDBEditDataBinding then
    begin
      if TcxDBEditDataBinding(TcxCustomEditAccess(Self).DataBinding).DataSource <> nil then
        Result := TcxDBEditDataBinding(TcxCustomEditAccess(Self).DataBinding).DataSource.DataSet;
      Exit;
    end;

    LCol := _ColDB;
    if (LCol <> nil) and (LCol.DataBinding <> nil) and
       (LCol.DataBinding.DataController <> nil) and
       (LCol.DataBinding.DataController.DataSource <> nil) then
      Result := LCol.DataBinding.DataController.DataSource.DataSet;
  end;

  function TcxCustomTextEditHelp._Field: TField;
  var
    LCol: TcxGridDBColumn;
  begin
    { Eskiden: TcxDBButtonEdit DISINDAKI her editor icin Result TANIMSIZ
      kaliyordu (W1035) - cagirana cop bir isaretci gidiyordu. Simdi hem
      baslatiliyor hem de grid kolonu yolu ekli. }
    Result := nil;
    { Her DB editoru - bkz. _DataSet'teki not. }
    if TcxCustomEditAccess(Self).DataBinding is TcxDBEditDataBinding then
      Exit(TcxDBEditDataBinding(TcxCustomEditAccess(Self).DataBinding).Field);

    LCol := _ColDB;
    if (LCol <> nil) and (LCol.DataBinding <> nil) then
      Result := LCol.DataBinding.Field;
  end;

  function TcxCustomTextEditHelp._GridItem: TcxCustomGridTableItem;
  begin
    { Result BASLATILMALI: iki dal da tutmazsa (grid disi bir editor)
      donen deger TANIMSIZ kaliyordu - W1035. Cagiran 'nil mi' diye
      baktiginda cop bir isaretci gecip erisim ihlali uretebilirdi. }
    Result := nil;
    (* OLCULDU (RuntimeTest): burasi eskiden yalnizca TcxGridDBColumn'u
       kabul ediyordu. Veri BAGLI OLMAYAN bir gorunumun kolonu
       TcxGridColumn'dur, TcxGridDBColumn degil - o durumda _GridItem nil
       donuyor, _Host da kolon yerine editorun kendisini veriyordu.
       Donus tipi zaten TcxCustomGridTableItem; taban tipe genisletmek hem
       dogru hem de DB kolonlarini kapsamaya devam ediyor. *)
    if TcxCustomEdit(self).InplaceParams.Position.Item is TcxCustomGridTableItem then
      begin
        Result :=
          TcxCustomGridTableItem(TcxCustomEdit(self).InplaceParams.Position.Item)
      end
    (* Detached edit form: DevExpress oradaki editorun Tag'ine layout item'i
       koyar (cxGridDetachedEditForm.pas:286, kendi GetLayoutItem'i). Eskiden
       HER TdxLayoutControl'deki editor boyle sayiliyordu - formdaki siradan
       bir layout control'de Tag = 0 iken nil, dolu iken rastgele bir adres
       cast ediliyordu; Parent'siz editorde de Parent.ClassName AV veriyordu
       (DxAuditTest H01/H02). Artik editorun formu gercekten o form mu diye
       bakiliyor. *)
    else if (Self.Tag <> 0) and
            (GetParentForm(Self) is TcxGridCustomDetachedEditForm) then
      Result := TcxGridDetachedEditFormLayoutItem(Self.Tag).GridViewItem;
  end;

{ Tuketici erisimcileri }

class function TDev.OwnProperties(AConsumer: TComponent): TcxCustomEditProperties;
begin
  Result := nil;
  if AConsumer is TcxCustomEdit then
    Result := TcxCustomEditAccess(AConsumer).Properties
  else if AConsumer is TcxCustomGridTableItem then
    { Kolonda published Properties = KENDI nesnesi; PropertiesClass
      atanmamissa nil'dir. Etkin olani GetProperties verir. }
    Result := TcxCustomGridTableItem(AConsumer).Properties;
end;

class function TDev.ActiveProperties(AConsumer: TComponent): TcxCustomEditProperties;
begin
  Result := nil;
  if AConsumer is TcxCustomEdit then
    Result := TcxCustomEdit(AConsumer).ActiveProperties
  else if AConsumer is TcxCustomGridTableItem then
    Result := TcxCustomGridTableItem(AConsumer).GetProperties;
end;

class function TDev.ValueOf(AConsumer: TComponent): Variant;
begin
  Result := Null;
  if AConsumer is TcxCustomEdit then
    Result := TcxCustomEdit(AConsumer).EditValue
  else if AConsumer is TcxCustomGridTableItem then
    Result := TcxCustomGridTableItem(AConsumer).EditValue;
end;

class function TDev.CaptionOf(AConsumer: TComponent): string;
var
  LItem: TcxCustomGridTableItem;
begin
  Result := '';
  if AConsumer = nil then
    Exit;
  if AConsumer is TcxCustomGridTableItem then
    Exit(TcxCustomGridTableItem(AConsumer).Caption);
  if AConsumer is TcxCustomTextEdit then
  begin
    { Editorun Caption'i yoktur; gridde inplace ise bagli kolonunki anlamli. }
    LItem := TcxCustomTextEdit(AConsumer)._GridItem;
    if LItem <> nil then
      Exit(LItem.Caption);
  end;
  Result := AConsumer.Name;
end;

class function TDev.DataSetOf(AConsumer: TComponent): TDataSet;
var
  LCol: TcxGridDBColumn;
begin
  Result := nil;
  if AConsumer is TcxCustomTextEdit then
    Exit(TcxCustomTextEdit(AConsumer)._DataSet);
  if AConsumer is TcxGridDBColumn then
  begin
    LCol := TcxGridDBColumn(AConsumer);
    if (LCol.DataBinding <> nil) and (LCol.DataBinding.DataController <> nil) and
       (LCol.DataBinding.DataController.DataSource <> nil) then
      Result := LCol.DataBinding.DataController.DataSource.DataSet;
  end;
end;

class function TDev.ActiveEdit: TcxCustomEdit;
var
  LControl: TWinControl;
begin
  LControl := Screen.ActiveControl;
  while (LControl <> nil) and not (LControl is TcxCustomEdit) do
    LControl := LControl.Parent;
  Result := TcxCustomEdit(LControl);
end;

function GridTableViewOf(AEdit: TcxCustomEdit): TcxCustomGridTableView;
var
  LControl: TWinControl;
begin
  Result := nil;
  LControl := AEdit.Parent;
  while (LControl <> nil) and not (LControl is TcxGridSite) do
    LControl := LControl.Parent;
  if (LControl <> nil) and (TcxGridSite(LControl).GridView is TcxCustomGridTableView) then
    Result := TcxCustomGridTableView(TcxGridSite(LControl).GridView);
end;

class procedure TDev.CommitEdit(AEdit: TcxCustomEdit);
var
  LView: TcxCustomGridTableView;
begin
  if AEdit = nil then
    Exit;
  if not AEdit.IsInplace then
  begin
    AEdit.PostEditValue;
    Exit;
  end;
  LView := GridTableViewOf(AEdit);
  if (LView <> nil) and LView.Controller.IsEditing then
  begin
    LView.Controller.EditingController.HideEdit(True);
    LView.DataController.PostEditingData;
  end;
end;


class procedure TDev.CancelEdit(AEdit: TcxCustomEdit);
var
  LView: TcxCustomGridTableView;
begin
  if (AEdit = nil) or not AEdit.IsInplace then
    Exit;
  LView := GridTableViewOf(AEdit);
  if (LView <> nil) and LView.Controller.IsEditing then
    LView.Controller.EditingController.HideEdit(False);
end;

procedure CommitFocusedEditor;
begin
  TDev.CommitEdit(TDev.ActiveEdit);
end;

procedure CancelFocusedEditor;
begin
  TDev.CancelEdit(TDev.ActiveEdit);
end;

function CheckedDescriptions(AEdit: TcxCustomCheckComboBox): TArray<Variant>;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to AEdit.ActiveProperties.Items.Count - 1 do
    if AEdit.States[i] = cbsChecked then
      Result := Result + [Variant(AEdit.ActiveProperties.Items[i].Description)];
end;

class procedure TDev.EditToFilter(const AFilter: IRadSqlFilter; const AField: string; AEdit: TcxCustomEdit);
begin
  if AEdit is TcxCustomCheckComboBox then
    AFilter.InList(AField, CheckedDescriptions(TcxCustomCheckComboBox(AEdit)))
  else if (AEdit is TcxTextEdit) or (AEdit is TcxMaskEdit) or (AEdit is TcxButtonEdit) then
    AFilter.Contains(AField, VarToStr(AEdit.EditValue), rcInsensitive)
  else
    AFilter.Equal(AField, AEdit.EditValue);
end;

class function TDev.EditGetValue(AEdit: TcxCustomEdit): Variant;
var
  V: Variant;
begin
  if AEdit is TcxCustomCheckComboBox then
  begin
    TDocVariant.NewFast(Result, dvArray);
    for V in CheckedDescriptions(TcxCustomCheckComboBox(AEdit)) do
      TDocVariantData(Result).AddItem(V);
  end
  else
    Result := AEdit.EditValue;
end;

procedure SetCheckedDescriptions(AEdit: TcxCustomCheckComboBox; const AValue: Variant);
var
  i, j: Integer;
  LDizi: PDocVariantData;
  LIsaretli: Boolean;
begin
  LDizi := _Safe(AValue);
  for i := 0 to AEdit.ActiveProperties.Items.Count - 1 do
  begin
    LIsaretli := False;
    for j := 0 to LDizi^.Count - 1 do
      LIsaretli := LIsaretli or (VarToStr(LDizi^.Values[j]) = AEdit.ActiveProperties.Items[i].Description);
    if LIsaretli then
      AEdit.States[i] := cbsChecked
    else
      AEdit.States[i] := cbsUnchecked;
  end;
end;

type
  TcxEditingControlAccess = class(TcxEditingControl);
  TcxExtEditingControlViewInfoAccess = class(TcxExtEditingControlViewInfo);

class procedure TDev.ReleaseNavigatorTracking(AOwner: TComponent);
var
  I: Integer;
  LInfo: TObject;
  LSite: TcxCustomNavigatorSiteViewInfo;
begin
  if AOwner = nil then
    Exit;
  for I := 0 to AOwner.ComponentCount - 1 do
  begin
    if AOwner.Components[I] is TcxEditingControl then
    begin
      LInfo := TcxEditingControlAccess(AOwner.Components[I]).ViewInfo;
      if LInfo is TcxExtEditingControlViewInfo then
      begin
        LSite := TcxExtEditingControlViewInfoAccess(LInfo).NavigatorSiteViewInfo;
        if (LSite <> nil) and IsMouseTracking(LSite) then
          EndMouseTracking(LSite);
      end;
    end;
    if AOwner.Components[I].ComponentCount > 0 then
      ReleaseNavigatorTracking(AOwner.Components[I]);
  end;
end;

class procedure TDev.EditSetValue(AEdit: TcxCustomEdit; const AValue: Variant);
var
  LFormat: TFormatSettings;
begin
  if AEdit is TcxCustomCheckComboBox then
    SetCheckedDescriptions(TcxCustomCheckComboBox(AEdit), AValue)
  else if (AEdit is TcxCustomDateEdit) and VarIsStr(AValue) then
  begin
    LFormat := TFormatSettings.Invariant;
    LFormat.DateSeparator := '-';
    LFormat.ShortDateFormat := 'yyyy-mm-dd';
    AEdit.EditValue := StrToDate(Copy(VarToStr(AValue), 1, 10), LFormat);
  end
  else
    AEdit.EditValue := AValue;
end;

class function TDev.FieldOf(AConsumer: TComponent): TField;
begin
  Result := nil;
  if AConsumer is TcxCustomTextEdit then
    Exit(TcxCustomTextEdit(AConsumer)._Field);
  if AConsumer is TcxGridDBColumn then
    if TcxGridDBColumn(AConsumer).DataBinding <> nil then
      Result := TcxGridDBColumn(AConsumer).DataBinding.Field;
end;

{ TcxCustomTextEditHelp - _Host }

function TcxCustomTextEditHelp._Host: TComponent;
begin
  Result := _GridItem;
  if Result = nil then
    Result := Self;
end;

{ TcxEditRepositoryItemHelp }

function TcxEditRepositoryItemHelp._IsUsedBy(AConsumer: TComponent): Boolean;
begin
  Result := False;
  if AConsumer = nil then
    Exit;
  if AConsumer is TcxCustomEdit then
    Result := TcxCustomEdit(AConsumer).RepositoryItem = Self
  else if AConsumer is TcxCustomGridTableItem then
    Result := TcxCustomGridTableItem(AConsumer).RepositoryItem = Self;
end;

function TcxEditRepositoryItemHelp._Consumers(ARoot: TComponent): TArray<TComponent>;
var
  LFound: TList<TComponent>;

  procedure Ekle(AComp: TComponent);
  begin
    if _IsUsedBy(AComp) and (LFound.IndexOf(AComp) < 0) then
      LFound.Add(AComp);
  end;

  procedure TaraGrid(AGrid: TcxCustomGrid);
  var
    v, i: Integer;
    LView: TcxCustomGridView;
  begin
    for v := 0 to AGrid.ViewCount - 1 do
    begin
      LView := AGrid.Views[v];
      if LView is TcxCustomGridTableView then
        for i := 0 to TcxCustomGridTableView(LView).ItemCount - 1 do
          Ekle(TcxCustomGridTableView(LView).Items[i]);
    end;
  end;

  procedure Tara(AComp: TComponent);
  var
    i: Integer;
  begin
    if AComp = nil then
      Exit;
    for i := 0 to AComp.ComponentCount - 1 do
    begin
      Ekle(AComp.Components[i]);
      { Grid kolonlari her zaman formun bileseni olmayabilir - gorunumlerin
        kendi Item listesine de bakiyoruz. }
      if AComp.Components[i] is TcxCustomGrid then
        TaraGrid(TcxCustomGrid(AComp.Components[i]));
      Tara(AComp.Components[i]);
    end;
  end;

begin
  if ARoot = nil then
    ARoot := Self.Owner;
  LFound := TList<TComponent>.Create;
  try
    Tara(ARoot);
    Result := LFound.ToArray;
  finally
    LFound.Free;
  end;
end;

function TcxEditRepositoryItemHelp._ConsumerCount(ARoot: TComponent): Integer;
begin
  Result := Length(_Consumers(ARoot));
end;

{ TSkinRenk }

type
  (* RootLookAndFeel'e AddChangeListener ile kaydolur: skin adi, palet ya da UseSkins degisince
     MasterLookAndFeelChanged gelir. Referans sayimsiz (-1): TcxLookAndFeel arayuzu Supports ile
     sorgular, sayimli olsaydi her sorgu nesneyi serbest birakirdi. *)
  TSkinRenkDinleyici = class(TObject, IcxLookAndFeelNotificationListener)
  private
    function GetObject: TObject;
    procedure MasterLookAndFeelChanged(Sender: TcxLookAndFeel; AChangedValues: TcxLookAndFeelValues);
    procedure MasterLookAndFeelDestroying(Sender: TcxLookAndFeel);
    function QueryInterface(const IID: TGUID; out Obj): HResult; stdcall;
    function _AddRef: Integer; stdcall;
    function _Release: Integer; stdcall;
  end;

var
  GDinleyici: TSkinRenkDinleyici;
  GKayitli: Boolean;

function TSkinRenkDinleyici.GetObject: TObject;
begin
  Result := Self;
end;

procedure TSkinRenkDinleyici.MasterLookAndFeelChanged(Sender: TcxLookAndFeel; AChangedValues: TcxLookAndFeelValues);
begin
  // Olcum (SkinRenkTest): bu cagri geldiginde boyayici yeni skin/paletle guncellenmis oluyor.
  TSkinRenk.Yenile;
end;

procedure TSkinRenkDinleyici.MasterLookAndFeelDestroying(Sender: TcxLookAndFeel);
begin
  GKayitli := False;
end;

function TSkinRenkDinleyici.QueryInterface(const IID: TGUID; out Obj): HResult;
begin
  if GetInterface(IID, Obj) then
    Result := S_OK
  else
    Result := E_NOINTERFACE;
end;

function TSkinRenkDinleyici._AddRef: Integer;
begin
  Result := -1;
end;

function TSkinRenkDinleyici._Release: Integer;
begin
  Result := -1;
end;


class procedure TSkinRenk.Init;
begin
  if not GKayitli then
  begin
    if GDinleyici = nil then
      GDinleyici := TSkinRenkDinleyici.Create;
    RootLookAndFeel.AddChangeListener(GDinleyici);
    GKayitli := True;
  end;
  Yenile;
end;

// Skin rengi yoksa (clDefault/clNone) yedegi verir; sistem renklerini duz RGB'ye cevirir.
function SkinRenkDuz(AColor, AYedek: TColor): TColor;
begin
  if (AColor = clDefault) or (AColor = clNone) then
    AColor := AYedek;
  Result := ColorToRGB(AColor);
end;

// cxGroupBox basliginin cizilen rengi. Skinsiz boyayici basligi boyamaz: o zaman DefaultHeaderColor.
function GrupBaslikRengi(APainter: TcxCustomLookAndFeelPainter): TColor;
const
  CGen = 200;
  CYuk = 40;
  CBos = clFuchsia;
var
  LBmp: TcxBitmap;
begin
  LBmp := TcxBitmap.CreateSize(CGen, CYuk, pf24bit);
  try
    LBmp.cxCanvas.FillRect(Rect(0, 0, CGen, CYuk), CBos);
    APainter.DrawGroupBoxCaption(LBmp.cxCanvas, Rect(0, 0, CGen, CYuk), cxNullRect, cxgpTop);
    Result := LBmp.Canvas.Pixels[CGen div 2, CYuk div 2];
  finally
    LBmp.Free;
  end;
  if Result = CBos then
    Result := APainter.DefaultHeaderColor;
end;

class procedure TSkinRenk.Yenile;
var
  P: TcxCustomLookAndFeelPainter;
begin
  P := RootLookAndFeel.Painter;
  SkinRenk.Content := SkinRenkDuz(P.DefaultContentColor, clWindow);
  SkinRenk.ContentText := SkinRenkDuz(P.DefaultContentTextColor, clWindowText);
  SkinRenk.HeaderFill := SkinRenkDuz(GrupBaslikRengi(P), clBtnFace);
  SkinRenk.HeaderText := SkinRenkDuz(P.GroupBoxTextColor(True, cxgpTop), SkinRenk.ContentText);
  SkinRenk.HeaderBorder := SkinRenkDuz(P.DefaultGridLineColor, clBtnShadow);
  SkinRenk.Selection := SkinRenkDuz(P.DefaultSelectionColor, clHighlight);
  SkinRenk.SelectionText := SkinRenkDuz(P.DefaultSelectionTextColor, clHighlightText);
  SkinRenk.SearchHighlight := SkinRenkDuz(P.DefaultSearchResultHighlightColor, clYellow);
  SkinRenk.SearchHighlightText := SkinRenkDuz(P.DefaultSearchResultHighlightTextColor, clBlack);
  // Odak = arama vurgusu: her skinde paletle gelen guclu bir cift (sari/turuncu + koyu yazi).
  // Secim rengi olmaz: editorun metin secimi clHighlight'tir, mavi zemin onu gorunmez yapar.
  SkinRenk.Focus := SkinRenk.SearchHighlight;
  SkinRenk.FocusText := SkinRenk.SearchHighlightText;
  if Assigned(TSkinRenk.OnChanged) then
    TSkinRenk.OnChanged(nil);
end;



{ TcxCustomGridTableViewhelper }

function TcxCustomGridTableViewhelper._EditMode( const IsEdit: Boolean; const aVisibleButton:Boolean): TcxCustomGridTableView;
begin
 OptionsSelection.CellSelect:=IsEdit;
 //OptionsData.Deleting:=IsEdit;
 OptionsData.Deleting:=IsEdit;
 OptionsData.Editing:=IsEdit;
 OptionsData.Inserting:=IsEdit;
 if aVisibleButton then
  begin
    NavigatorButtons.Delete.Visible:=IsEdit;
    NavigatorButtons.Edit.Visible:=IsEdit;
    NavigatorButtons.Insert.Visible:=IsEdit;
    NavigatorButtons.Post.Visible:=IsEdit;
    NavigatorButtons.Cancel.Visible:=IsEdit;
  end;
end;

{ Deprecated names }

function _OwnProperties(AConsumer: TComponent): TcxCustomEditProperties;
begin
  Result := TDev.OwnProperties(AConsumer);
end;

function _ActiveProperties(AConsumer: TComponent): TcxCustomEditProperties;
begin
  Result := TDev.ActiveProperties(AConsumer);
end;

function _ValueOf(AConsumer: TComponent): Variant;
begin
  Result := TDev.ValueOf(AConsumer);
end;

function _CaptionOf(AConsumer: TComponent): string;
begin
  Result := TDev.CaptionOf(AConsumer);
end;

function _DataSetOf(AConsumer: TComponent): TDataSet;
begin
  Result := TDev.DataSetOf(AConsumer);
end;

function _FieldOf(AConsumer: TComponent): TField;
begin
  Result := TDev.FieldOf(AConsumer);
end;

function _ActiveEdit: TcxCustomEdit;
begin
  Result := TDev.ActiveEdit;
end;

procedure _EditToFilter(const AFilter: IRadSqlFilter; const AField: string; AEdit: TcxCustomEdit);
begin
  TDev.EditToFilter(AFilter, AField, AEdit);
end;

function _EditGetValue(AEdit: TcxCustomEdit): Variant;
begin
  Result := TDev.EditGetValue(AEdit);
end;

procedure _EditSetValue(AEdit: TcxCustomEdit; const AValue: Variant);
begin
  TDev.EditSetValue(AEdit, AValue);
end;



procedure TcxCustomGridTableViewhelper._EofGrid(const Proc:TProc<TcxCustomGridRecord>; const aSync:Boolean);
var
  i :Integer;
begin
  if not Assigned(Proc) then Exit;

  for i in _RecNolar do
  begin
   //if aSync then
   // Controller.FocusRecord()
   Proc(Controller.SelectedRecords[i]);
  end;



end;

function TcxCustomGridTableViewhelper._IDS: TArray<Variant>;
var
  I, N: Integer;
  LKayit: TcxCustomGridRecord;
begin
  if TcxGridDBTableView(Self).DataController.KeyFieldNames = '' then
    raise EInvalidOperation.Create(SAnahtarYok);
  SetLength(Result, TcxGridDBTableView(Self).Controller.SelectedRecordCount);
  N := 0;
  for I := 0 to TcxGridDBTableView(Self).Controller.SelectedRecordCount - 1 do
  begin
    LKayit := TcxGridDBTableView(Self).Controller.SelectedRecords[I];
    if LKayit.IsData then   // grup satırı atlanır
    begin

      Result[N] := TcxGridDBTableView(Self).DataController.GetRecordId(LKayit.RecordIndex);
      Inc(N);
    end;
  end;
  SetLength(Result, N);
end;

function TcxCustomGridTableViewhelper._RecNolar: TArray<Integer>;
var
  I, N: Integer;
  LKayit: TcxCustomGridRecord;
begin
  if DataController.IsGridMode then
    raise EInvalidOperation.Create(SGridModeSecim);
  SetLength(Result, Controller.SelectedRecordCount);
  N := 0;
  for I := 0 to High(Result) do
  begin
    LKayit := Controller.SelectedRecords[I];
    if LKayit.IsData then   // grup satırı atlanır
    begin
      Result[N] := LKayit.RecordIndex + 1;   // grid mode dışında kayıt indeksi = veri kümesindeki sıra
      Inc(N);
    end;
  end;
  SetLength(Result, N);

end;

function TcxCustomGridTableViewhelper._Sec(const AKosul: TFunc<TcxCustomGridRecord, Boolean>): Integer;
var
  I: Integer;
  LKayit: TcxCustomGridRecord;
begin
  Result := 0;
  if not Assigned(AKosul) then
    Exit;
  if not OptionsSelection.MultiSelect then
    raise EInvalidOperation.Create(SCokluSecimKapali);
  BeginUpdate;
  try
    Controller.ClearSelection;
    if DataController.IsGridMode then begin
      // Grid mode: yalnız ekrandaki kayıtlar bellekte; grid gezilir. ASyncSelection = False, yoksa her adım seçimi
      // odaktaki satıra göre yeniden kurar.
      if Controller.GoToFirst(False) then
        repeat
          LKayit := Controller.FocusedRecord;
          if LKayit.IsData and AKosul(LKayit) then begin
            LKayit.Selected := True;
            Inc(Result);
          end;
        until not Controller.GoToNext(False, False);
    end
    else
      // Normal mod: görünen satırlar; odak ve veri kümesi kımıldamaz. Kapalı gruptaki satır listede yoktur.
      for I := 0 to ViewData.RecordCount - 1 do begin
        LKayit := ViewData.Records[I];
        if LKayit.IsData and AKosul(LKayit) then begin
          LKayit.Selected := True;
          Inc(Result);
        end;
      end;
  finally
    EndUpdate;
  end;
end;

{ TcxVerticalGridHelp }

function TcxVerticalGridHelp._Add(const ACaption: string): TcxEditorRow;
begin
 Result := Self.Add(TcxEditorRow) as TcxEditorRow;
 Result.Properties.Caption:=ACaption;
end;

{ TcxEditorRowHelp }

function TcxEditorRowHelp._SetName(const aName: string): TcxEditorRow;
begin
 Result:=Self;
 Self.Name:=aName;
end;

{ BBCode biçimli başlık (layout öğesi, düğme; DevExpress 26.2.3 layout başlığı biçimlendirmeyi her zaman uygular).
  Değer NOPARSE içinde: kullanıcı verisindeki köşeli parantez biçim etiketi sayılmaz. }

class function TDev.AdliRenk(AKind: TdxNamedColorKind): TColor;
begin
  Result := TdxAlphaColors.ToColor(
    TdxColorData.Create(AKind).GetDisplayAlphaColor(RootLookAndFeel.Painter.ActiveColorPalette));
end;

class function TDev.AdliRenkMetni(AKind: TdxNamedColorKind): string;
var
  LRgb: Integer;
begin
  LRgb := ColorToRGB(AdliRenk(AKind));
  Result := Format('#%.2X%.2X%.2X', [LRgb and $FF, (LRgb shr 8) and $FF, (LRgb shr 16) and $FF]);
end;

class function TDev.UyariMetni(const AMetin: string): string;
begin
  if AMetin = '' then
    Exit('');
  Result := '[B][COLOR=' + AdliRenkMetni(TdxNamedColorKind.Danger) + '][NOPARSE]' + AMetin +
    '[/NOPARSE][/COLOR][/B]';
end;

class function TDev.BilgiMetni(const ABaslik, ADeger: string): string;
const
  Yok = '-';
begin
  if ADeger = '' then
    Result := '[B]' + ABaslik + ':[/B] ' + Yok
  else
    Result := '[B]' + ABaslik + ':[/B] [NOPARSE]' + ADeger + '[/NOPARSE]';
end;

class procedure TDev.PopupGoster(APanel, AYer: TWinControl; const AKapaninca: TProc);
begin
  // TdxCalloutPopup.CanPopup penceresi olmayan yerde (gösterilmemiş sekmedeki denetim) sessizce açılmaz: penceresi
  // olan ilk üst denetime bağlanır.
  while (AYer <> nil) and not AYer.HandleAllocated do
    AYer := AYer.Parent;
  if (APanel <> nil) and (AYer <> nil) then
    PopupAc(APanel, AYer, AYer.ClientRect, False, AKapaninca);
end;

class procedure TDev.PopupGoster(APanel, AYer: TWinControl; const ABolge: TRect; const AKapaninca: TProc);
var
  LForm: TCustomForm;
  LOrta: TPoint;
begin
  if (AYer = nil) or not AYer.HandleAllocated or ABolge.IsEmpty then
  begin
    PopupGoster(APanel, AYer, AKapaninca);   // bölge yok ya da henüz hesaplanmadı: denetimin kendisi
    Exit;
  end;
  if APanel = nil then
    Exit;
  LForm := GetParentForm(AYer);
  LOrta := AYer.ClientToScreen(ABolge.CenterPoint);
  PopupAc(APanel, AYer, ABolge, (LForm <> nil) and (LForm.ScreenToClient(LOrta).X > LForm.ClientWidth div 2),
    AKapaninca);
end;

class procedure TDev.PopupAc(APanel, AYer: TWinControl; const ABolge: TRect; ASaga: Boolean;
  const AKapaninca: TProc);
const
  Hiza: array[Boolean] of TdxCalloutPopupAlignment = (cpaBottomLeft, cpaBottomRight);
var
  LSahip: TPopupSahibi;
begin
  PopupKapat;
  if FPopup = nil then
  begin
    LSahip := TPopupSahibi.Create(nil);
    LSahip.Popup := TdxCalloutPopup.Create(LSahip);
    LSahip.Popup.OnHide := LSahip.Gizlendi;
    FPopup := LSahip;
  end;
  LSahip := TPopupSahibi(FPopup);
  LSahip.Kapaninca := AKapaninca;
  LSahip.Popup.PopupControl := APanel;
  LSahip.Popup.Alignment := Hiza[ASaga];   // yerin altında; altta yer yoksa DevExpress üste alır
  LSahip.Popup.Popup(AYer, ABolge);
end;

class procedure TDev.PopupKapat;
begin
  if PopupAcik then
    TPopupSahibi(FPopup).Popup.Close;
end;

class function TDev.PopupAcik: Boolean;
begin
  Result := (FPopup <> nil) and TPopupSahibi(FPopup).Popup.IsVisible;
end;

initialization
  // rad.rtl stays free of DevExpress; this unit knows the editors. A host may set its own first.
  if not Assigned(RadCommitEditors) then
    RadCommitEditors := CommitFocusedEditor;
  if not Assigned(RadCancelEditors) then
    RadCancelEditors := CancelFocusedEditor;
finalization
  FreeAndNil(TDev.FPopup);
  RadCommitEditors := nil;
  RadCancelEditors := nil;
  // cxLookAndFeels bu birimden SONRA sonlanir (uses'ta), kok hala yasiyor.
  if GKayitli and (GDinleyici <> nil) then
    RootLookAndFeel.RemoveChangeListener(GDinleyici);
  GDinleyici.Free;

end.



