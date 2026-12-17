unit rad.db;

{
  Smart Delphi Framework — UniDAC veritabanı katmanı
  TAksa* → TRad* migration, Aksa.*/sdk bağımlılıkları temizlendi.

  Bileşenler:
    TRadEventHandler    — paylaşılan dataset event handler component; Query ile kendini
                          sorgunun EventHandlers listesine ekler, free olunca siler
    TRadAutoValueItem   — event bazlı otomatik alan doldurma
    TRadFilterItem      — design-time filtre tanımı
    TRadUnitOfWork      — birden fazla dataset/SQL tek transaction'da
    TRadConnectionSetting — audit, DB versiyon, SQL migration
    TRadConnection      — TUniConnection + fluent API + helpers
    TRadQuery           — TUniQuery + auto-transaction + fluent API + async
    TRadFieldCascade    — bir alan DUZENLENINCE ona bagli alanlari siler
                          (AChains: 'ulke;sehir;ilce'); gezinmede dokunmaz;
                          AFills ile lookup'tan ek alanlari doldurur
    TRadFieldPairs      — 'hedef=kaynak' alan esleme metni; tasarim editoru buna bagli

  TDataSetHelper (Help.DB.pas) metodları TRadQuery üzerinde otomatik çalışır.

  Kullanım örneği:
    Conn.InTransaction(procedure begin
      Qry.Post;          // otomatik savepoint/commit
      Conn.Exec('INSERT INTO Log ...');
    end);

    Conn.QueryInt('SELECT COUNT(*) FROM Orders WHERE Status = :S', [1]);

    Qry.OpenAsync                      // kendi oturumunda açar; kontroller bitene kadar kapalı
       .OnSuccess(procedure(t) begin Grid.Refresh end)
       .Start;                          // dönen görev mutlaka başlatılmalı
}

interface

uses
  System.SysUtils,
  System.Classes,
  System.Variants,
  System.Rtti,
  System.StrUtils,
  System.Math,
  System.IOUtils,
  System.Generics.Collections,
  System.Generics.Defaults,
  Data.DB,
  Data.SqlTimSt,
  Uni,
  UniProvider,
  DBAccess,
  UniScript,
  MemDS,
  mormot.core.base,
  mormot.core.variants,
  mormot.core.unicode,
  mormot.db.core,
  Help.DB,
  rad.permission,
  rad.thread;

const
  RadFilterTypeConst: array[1..4] of string = (' AND ', ' AND NOT ', ' OR ', ' OR NOT ');

type
  { ── Enum tipler ──────────────────────────────────────────────────────────── }

  TRadFilterType = (rfAnd = 0, rfNotAnd = 1, rfOr = 2, rfNotOr = 3);

  TRadFilterOp = (
    foEqual, foNotEqual, foLess, foLessEqual, foGreater, foGreaterEqual,
    foLike, foNotLike, foBetween, foNotBetween,
    foInList, foNotInList, foBeginsWith, foEndsWith
  );

  TRadDSEventKind = (
    evLoaded,
    evBeforeOpen,  evAfterOpen,
    evBeforeInsert, evAfterInsert,
    evBeforeEdit,   evAfterEdit,
    evBeforePost,   evAfterPost,
    evBeforeDelete, evAfterDelete,
    evError,
    evBeforeScroll, evAfterScroll   // appended last so existing ordinals keep their values
  );
  TRadDSEventKinds = set of TRadDSEventKind;

  TRadDSNotifyEvent = procedure(const AEvent: TRadDSEventKind;
                                ADataSet: TDataSet;
                                const AArgs: TArray<TValue>) of object;

  TRadAuditType  = (auNone, auChange, auFull);
  TRadSQLLogType = (slNone, slLast, slFull);

  TRadWorkAction = (waInsert, waUpdate, waDelete, waExecSQL);

  TRadQueryCmd  = (rcNoInsert, rcNoEdit, rcNoDelete, rcSoftDelete,
                   rcDetailsOpen, rcDetailsPost, rcMasterEdit, rcMasterInsertID);
  TRadQueryCmds = set of TRadQueryCmd;


  { ── Forward decls ────────────────────────────────────────────────────────── }

  TRadQuery             = class;
  TRadConnection        = class;
  TRadEventHandlerItem  = class;
  TRadAutoValueItem     = class;
  TRadFilterItem        = class;


  { ── Delegate tipler ──────────────────────────────────────────────────────── }

  TRadIDGenerator  = function(const AScope: string; const AInc: Cardinal = 1): Variant of object;
  TRadCmdExecutor  = function(const ACmd: string; ADataSet: TDataSet;
                               const AArgs: TArray<TValue>): Variant of object;
  TQueryProc       = reference to procedure(q: TRadQuery);

  { ── TRadEventHandler ─────────────────────────────────────────────────────── }

  { ── TRadFieldPairs ───────────────────────────────────────────────────────── }

  /// <summary>Field mapping text: 'simge;kusurat=kucuk_birim' (target=source; a single name maps to
  /// itself). A distinct type so one design-time editor serves every component that publishes it.</summary>
  TRadFieldPairs = type string;

  TRadFieldPair = record
    Target: string;
    Source: string;
  end;

  TRadFieldPairList = class abstract
  private
    class function ParseOne(const APart: string; out APair: TRadFieldPair): Boolean; static;
  public
    class function Parse(const AText: TRadFieldPairs): TArray<TRadFieldPair>; static;
    class function ToText(const APairs: TArray<TRadFieldPair>): TRadFieldPairs; static;
  end;

  /// <summary>Implemented by a component that publishes a TRadFieldPairs property: tells the design-time
  /// editor which datasets list the target and source fields. AInstance is the object holding the property
  /// (the component itself or one of its collection items).</summary>
  IRadFieldPairsContext = interface
    ['{E0915D1E-BB7E-4063-B426-030E33588FFA}']
    function FieldPairsDataSets(AInstance: TPersistent; const APropName: string;
      out ATarget, ASource: TDataSet): Boolean;
  end;

  { ── TRadFieldCascade ─────────────────────────────────────────────────────── }

  /// <summary>One fill rule: when KeyField is edited, Fields are copied from the LookupSource record
  /// whose LookupKey matches.</summary>
  TRadFieldFillItem = class(TCollectionItem)
  private
    FKeyField: string;
    FLookupSource: TDataSource;
    FLookupKey: string;
    FFields: TRadFieldPairs;
    procedure SetKeyField(const AValue: string);
    procedure SetLookupSource(const AValue: TDataSource);
  protected
    function GetDisplayName: string; override;
  public
    procedure Assign(Source: TPersistent); override;
    /// <summary>LookupKey, or KeyField when it is empty.</summary>
    function EffectiveLookupKey: string;
  published
    /// <summary>Watched field of ADataSource (e.g. para_birimi).</summary>
    property KeyField: string read FKeyField write SetKeyField;
    /// <summary>The lookup list (may be the combo's ListSource).</summary>
    property LookupSource: TDataSource read FLookupSource write SetLookupSource;
    /// <summary>Key field of the lookup dataset; empty = same name as KeyField.</summary>
    property LookupKey: string read FLookupKey write FLookupKey;
    /// <summary>Fields to copy, target=source ('simge;kusurat=kucuk_birim').</summary>
    property Fields: TRadFieldPairs read FFields write FFields;
  end;

  TRadFieldFills = class(TOwnedCollection)
  private
    function GetItem(AIndex: Integer): TRadFieldFillItem;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    function Add: TRadFieldFillItem;
    property Items[AIndex: Integer]: TRadFieldFillItem read GetItem; default;
  end;

  /// <summary>
  ///   Bir alan DUZENLENINCE ona bagli alanlari siler. Veri modulune birakilir;
  ///   kural tek satirdir: AChains'e 'ulke;sehir;ilce' yazilirsa ulke
  ///   duzenlenince sehir ve ilce, sehir duzenlenince ilce silinir. Her satir
  ///   ayri bir zincirdir.
  /// </summary>
  /// <remarks>
  ///   Arayuzden BAGIMSIZDIR: formdaki editor, grid ya da kod - degisiklik
  ///   alana nereden gelirse gelsin calisir, cunku dataset'in kendi alan
  ///   degisikligi bildirimini dinler. Kayitta gezinme, Cancel/Post sonrasi
  ///   tazeleme ve ayni degeri yeniden yazmak HICBIR SEY silmez.
  ///   Silme kayda yazilir (Field.Clear); Cancel her seyi geri getirir.
  ///   AFills: anahtar alan duzenlenince lookup kaydindan ek alanlar yazilir
  ///   (para_birimi -> simge, kusurat); bulunamazsa ya da bosaltilirsa silinir.
  /// </remarks>
  [ComponentPlatformsAttribute(pidAllPlatforms)]
  TRadFieldCascade = class(TComponent, IRadFieldPairsContext)
  private
    FLink: TDataLink;
    FChains: TStrings;
    FFills: TRadFieldFills;
    { Ust alanlarin SON bilinen degerleri: "gercekten degisti mi" sorusu icin.
      Kayit degisince yeniden alinir. }
    FSnapshot: TDictionary<string, Variant>;
    FClearing: Boolean;
    function  GetDataSource: TDataSource;
    procedure SetDataSource(const AValue: TDataSource);
    procedure SetChains(const AValue: TStrings);
    procedure SetFills(const AValue: TRadFieldFills);
    procedure ChainsChanged(Sender: TObject);
    procedure TakeSnapshot;
    procedure Watch(const AFieldName: string);
    procedure FieldEdited(AField: TField);
    procedure ClearChains(AField: TField);
    procedure ApplyFills(AField: TField);
    procedure Fill(AItem: TRadFieldFillItem; const AKey: Variant);
    procedure WriteFill(const ATarget: string; const AValue: Variant);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { IRadFieldPairsContext }
    function FieldPairsDataSets(AInstance: TPersistent; const APropName: string;
      out ATarget, ASource: TDataSet): Boolean;
  published
    /// <summary>Izlenen kaydin veri kaynagi (ornegin dsSirket).</summary>
    property ADataSource: TDataSource read GetDataSource write SetDataSource;
    /// <summary>Her satir bir zincir: 'ulke;sehir;ilce'. Bir alan
    /// duzenlenince, AYNI satirda ondan SONRA gelen alanlar silinir.</summary>
    property AChains: TStrings read FChains write SetChains;
    /// <summary>Fill rules: editing KeyField copies Fields from the LookupSource record.</summary>
    property AFills: TRadFieldFills read FFills write SetFills;
  end;

  [ComponentPlatformsAttribute(pidAllPlatforms)]
  TRadEventHandler = class(TComponent)
  strict private
    FEnabled : Boolean;
    FEvents  : TRadDSEventKinds;
    FOnEvent : TRadDSNotifyEvent;
    FQuery   : TRadQuery;
    procedure SetQuery(const AValue: TRadQuery);
    procedure Attach;
    procedure Detach;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor  Destroy; override;
  published
    property Enabled: Boolean          read FEnabled  write FEnabled default True;
    property Events:  TRadDSEventKinds read FEvents   write FEvents;
    property OnEvent: TRadDSNotifyEvent read FOnEvent write FOnEvent;
    /// <summary>At run time the handler adds itself to this query's Setting.EventHandlers and removes
    /// itself when freed or reassigned. Nothing is added in the IDE.</summary>
    property Query:   TRadQuery        read FQuery    write SetQuery;
  end;

  TRadEventHandlerItem = class(TCollectionItem)
  strict private
    FEnabled : Boolean;
    FHandler : TRadEventHandler;
    procedure SetHandler(const AValue: TRadEventHandler);
  public
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
  published
    property Enabled: Boolean          read FEnabled write FEnabled default True;
    property Handler: TRadEventHandler read FHandler write SetHandler;
  end;

  TRadEventHandlers = class(TCollection)
  public type
    TEnumerator = record
    private
      FCol: TRadEventHandlers;
      FIdx: Integer;
      function GetCurrent: TRadEventHandlerItem;
    public
      constructor Create(ACol: TRadEventHandlers);
      function MoveNext: Boolean;
      property Current: TRadEventHandlerItem read GetCurrent;
    end;
  private
    FOwner: TPersistent;
    function GetItem(Index: Integer): TRadEventHandlerItem;
    function OwnerQuery: TRadQuery;
  public
    constructor Create(AOwner: TPersistent);
    function GetOwner: TPersistent; override;
    function Add: TRadEventHandlerItem;
    /// <summary>Index of the first item holding AHandler, or -1. Compares pointers only.</summary>
    function IndexOfHandler(AHandler: TRadEventHandler): Integer;
    /// <summary>Adds an item for AHandler; returns the existing item when there is one.</summary>
    function AddHandler(AHandler: TRadEventHandler): TRadEventHandlerItem;
    /// <summary>Deletes every item holding AHandler.</summary>
    procedure RemoveHandler(AHandler: TRadEventHandler);
    function GetEnumerator: TEnumerator;
    property Items[Index: Integer]: TRadEventHandlerItem read GetItem; default;
  end;

  { ── TRadAutoValueItem ────────────────────────────────────────────────────── }

  TRadAutoValueItem = class(TCollectionItem)
  strict private
    FEnabled   : Boolean;
    FEvents    : TRadDSEventKinds;
    FFieldName : string;
    FCommand   : string;
    FValue     : Variant;
  public
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
  published
    property Enabled:   Boolean          read FEnabled   write FEnabled default True;
    property Events:    TRadDSEventKinds read FEvents    write FEvents;
    property FieldName: string           read FFieldName write FFieldName;
    property Command:   string           read FCommand   write FCommand;
    property Value:     Variant          read FValue     write FValue;
  end;

  TRadAutoValues = class(TCollection)
  public type
    TEnumerator = record
    private
      FCol: TRadAutoValues;
      FIdx: Integer;
      function GetCurrent: TRadAutoValueItem;
    public
      constructor Create(ACol: TRadAutoValues);
      function MoveNext: Boolean;
      property Current: TRadAutoValueItem read GetCurrent;
    end;
  private
    FOwner: TPersistent;
    function GetItem(Index: Integer): TRadAutoValueItem;
  public
    constructor Create(AOwner: TPersistent);
    function GetOwner: TPersistent; override;
    function Add: TRadAutoValueItem;
    function GetEnumerator: TEnumerator;
    property Items[Index: Integer]: TRadAutoValueItem read GetItem; default;
  end;

  { ── TRadFilterItem ───────────────────────────────────────────────────────── }

  TRadFilterItem = class(TCollectionItem)
  strict private
    FAlias      : string;
    FFilterField: string;
    FFilter1    : string;
    FFilter2    : string;
    FOperation  : TRadFilterOp;
    FCaption    : string;
    FFilterType : TRadFilterType;
    FEnable     : Boolean;
    FFieldType  : TFieldType;
    function  GetDisplayName: string; override;
    procedure SetFilterField(const Value: string);
  public
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    function  ResolvedField: string;
  published
    property Alias      : string          read FAlias       write FAlias;
    property Caption    : string          read FCaption     write FCaption;
    property FilterType : TRadFilterType  read FFilterType  write FFilterType;
    property Operation  : TRadFilterOp   read FOperation   write FOperation;
    property FilterField: string          read FFilterField write SetFilterField;
    property Filter1    : string          read FFilter1     write FFilter1;
    property Filter2    : string          read FFilter2     write FFilter2;
    property Enable     : Boolean         read FEnable      write FEnable;
    property FieldType  : TFieldType      read FFieldType   write FFieldType;
  end;

  TRadFilterCollection = class(TCollection)
  public type
    TEnumerator = record
    private
      FCol: TRadFilterCollection;
      FIdx: Integer;
      function GetCurrent: TRadFilterItem;
    public
      constructor Create(ACol: TRadFilterCollection);
      function MoveNext: Boolean;
      property Current: TRadFilterItem read GetCurrent;
    end;
  private
    FOwner: TPersistent;
    function GetItem(Index: Integer): TRadFilterItem;
  public
    constructor Create(AOwner: TPersistent);
    function GetOwner: TPersistent; override;
    function Add: TRadFilterItem;
    function GetEnumerator: TEnumerator;
    property Items[Index: Integer]: TRadFilterItem read GetItem; default;
  end;

  { ── TRadQuerySetting ─────────────────────────────────────────────────────── }

  TRadQuerySetting = class(TPersistent)
  strict private
    FOwner         : TPersistent;
    FEventHandlers : TRadEventHandlers;
    FAutoValues    : TRadAutoValues;
    FFilters       : TRadFilterCollection;
    FCommands      : TRadQueryCmds;
    FDeleteConfirm : Boolean;
    procedure SetAutoValues(const Value: TRadAutoValues);
  public
    constructor Create(AOwner: TPersistent);
    destructor  Destroy; override;
    function    GetOwner: TPersistent; override;
    function    IsCommand(ACmd: TRadQueryCmd): Boolean;
    function    SetCommand(ACmd: TRadQueryCmd; AValue: Boolean): TRadQuerySetting;
    function    LoadPermission(const AScope: string; const APermission: IPermission): TRadQuerySetting;
  published
    property EventHandlers : TRadEventHandlers    read FEventHandlers write FEventHandlers;
    property AutoValues    : TRadAutoValues       read FAutoValues    write SetAutoValues;
    property Filters       : TRadFilterCollection read FFilters       write FFilters;
    property Commands      : TRadQueryCmds        read FCommands      write FCommands;
    property DeleteConfirm : Boolean              read FDeleteConfirm write FDeleteConfirm;
  end;

  { ── TRadUnitOfWork ───────────────────────────────────────────────────────── }

  TRadWorkItem = record
    DataSet: TDataSet;
    Action : TRadWorkAction;
    SQL    : string;
  end;

  [ComponentPlatformsAttribute(pidAllPlatforms)]
  TRadUnitOfWork = class(TComponent)
  strict private
    FConnection: TRadConnection;
    FItems     : TList<TRadWorkItem>;
    FInWork    : Boolean;
    FInCommit  : Boolean;
    FInRun     : Integer;
    procedure SetConnection(const Value: TRadConnection);
    function  IsBasla: string;
    procedure IsBitir(const ASavepoint: string);
    procedure IsGeriAl(const ASavepoint: string);
  public
    constructor Create(AOwner: TComponent); override;
    destructor  Destroy; override;

    class function ActionToStr(const AAction: TRadWorkAction): string;

    procedure RegisterDataSet(ADataSet: TDataSet; AAction: TRadWorkAction);
    procedure RegisterSQL(const ASQL: string);
    function  Commit: Boolean;
    procedure Rollback;
    procedure Clear;
    /// <summary>AProc'u tek işlem sınırında çalıştırır. Açık işlem yoksa açar, bitince commit eder, hatada geri
    /// alır. Açık işlem varsa savepoint ile katılır: o işlemi bitirmez, hatada yalnız kendi işini geri alır. İç içe
    /// çağrılabilir. Kayıtlı veri kümesi ve SQL işlerine dokunmaz.</summary>
    procedure Run(AProc: TProc);

    property InWork  : Boolean read FInWork;
    property InCommit: Boolean read FInCommit;
  published
    property Connection: TRadConnection read FConnection write SetConnection;
  end;

  { ── TRadConnectionSetting ────────────────────────────────────────────────── }

  TRadConnectionSetting = class(TPersistent)
  private
    FConnection   : TRadConnection;
    FSqlFileList  : TList<TPair<Cardinal, string>>;
    FDBVersion    : Integer;
    FSettingTable : string;
    FVersionField : string;
    FDBMinVersion : Cardinal;
    FAudit        : TRadAuditType;
    FSQLLogType   : TRadSQLLogType;
    function GetDBVersion: Integer;
  public
    constructor Create(AOwner: TRadConnection);
    destructor  Destroy; override;
    procedure   MigrateDBFolder(const AFolder: string);
  published
    property DBSettingTable: string          read FSettingTable write FSettingTable;
    property DBVersionField: string          read FVersionField write FVersionField;
    property DBMinVersion  : Cardinal        read FDBMinVersion write FDBMinVersion;
    property DBVersion     : Integer         read GetDBVersion;
    property Audit         : TRadAuditType   read FAudit        write FAudit;
    property SQLLogType    : TRadSQLLogType  read FSQLLogType   write FSQLLogType;
  end;

  { ── TRadConnection ───────────────────────────────────────────────────────── }

  [ComponentPlatformsAttribute(pidAllPlatforms)]
  TRadConnection = class(TUniConnection)
  strict private
    FSetting     : TRadConnectionSetting;
    FIDGenerator : TRadIDGenerator;
    FCmdExecutor : TRadCmdExecutor;
    FGlobalEvent : TRadDSNotifyEvent;
    FAuditUser   : string;
  private
    FOnConnectSetting: TNotifyEvent;
    function  CloneConnection: TUniConnection;
    function  DoGenID(const AScope: string; const AInc: Cardinal = 1): Variant;
  public
    constructor Create(AOwner: TComponent); override;
    destructor  Destroy; override;

    /// <summary>Audit kaydına yazılan kullanıcı adı (sys_audit_log.kullanici). Oturum açılınca uygulama doldurur.</summary>
    property AuditUser: string read FAuditUser write FAuditUser;



    { Bağlantı }
    function TryConnect: Boolean;
    function Ping: Boolean;

    { DB meta helpers }
    function ServerType: TSqlDBDefinition;
    procedure ServerMacroLoad;
    function TableExists(const ATableName: string): Boolean;
    function QueryScalar(const ASQL: string; const ADefault: Variant): Variant;

    { Audit }
    function AuditCapture(ADataSet: TDataSet; const AOperation: string): string;

    { Query factory & RAII }
    function NewQuery: TRadQuery; overload;
    function NewQuery(const ASQL: string): TRadQuery; overload;
    procedure WithQuery(AProc: TQueryProc); overload;
    procedure WithQuery(const ASQL: string; AProc: TQueryProc); overload;

    { Quick exec }
    function Exec(const ASQL: string): Variant; overload;
    function Exec(const ASQL: string; const AParams: array of Variant): Variant; overload;
    procedure ExecBatch(const ASQLList: array of string); overload;
    procedure ExecBatch(const ASQLList: array of string;
                        const AParamsList: array of TArray<Variant>); overload;

    { Async exec }
    function ExecAsync(const ASQL: string): TRadTask; overload;
    function ExecAsync(const ASQL: string; const AParams: array of Variant): TRadTask; overload;

    { Connection-level scalar — lifecycle tamamen yönetilir }
    function QueryInt   (const ASQL: string; const AParams: array of Variant; ADefault: Integer  = 0): Integer; overload;
    function QueryInt64 (const ASQL: string; const AParams: array of Variant; ADefault: Int64    = 0): Int64; overload;
    function QueryStr   (const ASQL: string; const AParams: array of Variant; const ADefault: string = ''): string; overload;
    function QueryFloat (const ASQL: string; const AParams: array of Variant; ADefault: Double   = 0): Double; overload;
    function QueryBool  (const ASQL: string; const AParams: array of Variant; ADefault: Boolean  = False): Boolean; overload;
    function QueryVar   (const ASQL: string; const AParams: array of Variant): Variant; overload;
    function QueryExists(const ASQL: string; const AParams: array of Variant): Boolean; overload;

    { Parametresiz overload'lar }
    function QueryInt   (const ASQL: string; ADefault: Integer  = 0): Integer; overload;
    function QueryInt64 (const ASQL: string; ADefault: Int64    = 0): Int64; overload;
    function QueryStr   (const ASQL: string; const ADefault: string = ''): string; overload;
    function QueryFloat (const ASQL: string; ADefault: Double   = 0): Double; overload;
    function QueryBool  (const ASQL: string; ADefault: Boolean  = False): Boolean; overload;
    function QueryVar   (const ASQL: string): Variant; overload;
    function QueryExists(const ASQL: string): Boolean; overload;

    { Transaction }
    procedure InTransaction(AProc: TProc); overload;
    function  InTransaction(AFunc: TFunc<Boolean>): Boolean; overload;
    procedure WithSavepoint(const AName: string; AProc: TProc);

  published
    property OnConnectSetting : TNotifyEvent          read FOnConnectSetting  write FOnConnectSetting;
    property Setting          : TRadConnectionSetting read FSetting           write FSetting;
    property IDGenerator      : TRadIDGenerator       read FIDGenerator       write FIDGenerator;
    property CmdExecutor      : TRadCmdExecutor       read FCmdExecutor       write FCmdExecutor;
    property GlobalEvent      : TRadDSNotifyEvent     read FGlobalEvent       write FGlobalEvent;
  end;

  { ── TRadQuery ────────────────────────────────────────────────────────────── }

  [ComponentPlatformsAttribute(pidWin32 or pidWin64)]
  TRadQuery = class(TUniQuery)
  strict private
    FOwnsTransactionType: Byte;
    FSavePointName      : string;
    FSQLCommands        : TList<string>;
    FLastEvent          : TRadDSEventKind;
    FLastFilter         : Variant;
  private
    FSetting   : TRadQuerySetting;
    FDetailSets: TList<TDataSet>;
    FUnitOfWork: TRadUnitOfWork;
    FAsyncSource    : TRadConnection;   // OpenAsync'in klonladığı bağlantı (FreeNotification)
    FAsyncConnection: TUniConnection;   // OpenAsync'in klonu; sorgu onda açık kalır, sorgu sahiplenir
    FAsyncBusy      : Integer;          // OpenAsync sürerken 1
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure DoEvent(const AEvent: TRadDSEventKind);
    procedure DispatchHandlers(const AEvent: TRadDSEventKind);
    procedure DoAfterDelete; override;
    procedure DoAfterEdit;   override;
    procedure DoAfterInsert; override;
    procedure DoAfterOpen;   override;
    procedure DoAfterPost;   override;
    procedure DoAfterScroll; override;
    procedure DoBeforeScroll; override;
    procedure DoBeforeDelete; override;
    procedure DoBeforeEdit;   override;
    procedure DoBeforeInsert; override;
    procedure DoBeforeOpen;   override;
    procedure DoBeforePost;   override;
    procedure Loaded; override;
    procedure ApplyUpdates; override;
    procedure Post; override;
    procedure InternalDelete; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor  Destroy; override;

    { Transaction helpers — dahili, UnitOfWork farkındalıklı }
    procedure _BeginWork;
    procedure _CommitWork;
    procedure _RollbackWork;
    procedure _ExecuteSQLCommands;
    procedure _AddWorkAction(const AAction: TRadWorkAction);
    function  _Transaction: TUniTransaction;

    { ID & kod }
    function _GenID(const AScopeName: string = ''): Variant;
    function _LastInsertId: Largeint;

    { Detail set yönetimi }
    function  _DetailSets: TList<TDataSet>;
    procedure _DetailsOpen;
    procedure _DetailsPost;

    { Fluent kurulum }
    function Text      (const ASQL: string): TRadQuery;
    function Param     (const AName: string; const AValue: Variant): TRadQuery;
    function ParamNull (const AName: string; AType: TFieldType = ftString): TRadQuery;
    function BindDoc   (const ADoc: TDocVariantData): TRadQuery;
    function CachedMode(AEnabled: Boolean = True): TRadQuery;

    { Filtre }
    procedure FiltreApply(const AValue: Variant);
    procedure FiltreClear;

    { Satır iterasyonu & çıktı }
    procedure Each(AProc: TProc);
    function  ToDocList: IDocList;
    procedure _ToList(const ALst: TStrings; const AFields: TArray<string> = [];
                      const AFormat: string = '');

    { Scalar — terminal, otomatik free }
    function ScalarInt  (ADefault: Integer  = 0): Integer;
    function ScalarInt64(ADefault: Int64    = 0): Int64;
    function ScalarStr  (const ADefault: string = ''): string;
    function ScalarFloat(ADefault: Double   = 0): Double;
    function ScalarBool (ADefault: Boolean  = False): Boolean;
    function ScalarVar: Variant;

    { Open/Exec }
    function OpenSelf: TRadQuery;
    /// <summary>Sorguyu arka planda, kaynak bağlantının ayrı bir oturumunda (klon) açar. Bağlı kontroller
    /// bitene kadar kapalıdır (DisableControls), OnFinally'de ana thread'de açılır. Dönen görev başlatılmalı;
    /// sürerken sorgu serbest bırakılmamalı ve ikinci çağrı EDatabaseError fırlatır. Before/AfterOpen
    /// olayları arka plan thread'inde çalışır.</summary>
    function OpenAsync: TRadTask;
    /// <summary>SQL ve parametrelerin anlık kopyasını kaynak bağlantının ayrı bir oturumunda çalıştırır.</summary>
    function ExecAsync: TRadTask;

    { Bağlantı cast }
    function AsCn: TRadConnection;

  published
    property Setting    : TRadQuerySetting  read FSetting    write FSetting;
    property UnitOfWork : TRadUnitOfWork    read FUnitOfWork write FUnitOfWork;
    property LastEvent  : TRadDSEventKind   read FLastEvent;
    property LastFilter : Variant           read FLastFilter;
  end;

{ Filtre SQL üretici }
type
  /// <summary>SQL text for a filter condition.</summary>
  TRadDbFilter = class abstract
  private
    class function DayRangeSql(const AFieldName: string; ANot: Boolean; const v1, v2: Variant): string; static;
  public
    class function ToSql(const AFieldType: TFieldType; AOperation: TRadFilterOp;
    const AFieldName: string; const v1, v2: Variant): string; static;
  end;

function RadFilterToSQL(const AFieldType: TFieldType; AOperation: TRadFilterOp;
                        const AFieldName: string; const v1, v2: Variant): string; deprecated 'Use TRadDbFilter.ToSql';


implementation

uses
  System.SyncObjs,
  help.uni;

resourcestring
  SRadHandlerTwice = 'Event handler "%s" is already in this query''s EventHandlers.';

{ ═══════════════════════════════════════════════════════════════════════════════
  Yardımcı
  ═══════════════════════════════════════════════════════════════════════════════}

// A date-time upper bound without a time means the whole day: [v1, v2 + 1 day). A date column needs no
// shift; adding a day to it returned the next day's rows too.
class function TRadDbFilter.DayRangeSql(const AFieldName: string; ANot: Boolean; const v1, v2: Variant): string;
const
  CNot: array[Boolean] of string = ('', 'NOT ');
begin
  Result := Format('%s(%s >= %s AND %s < %s)', [CNot[ANot], AFieldName, FieldToSqlStr(ftDateTime, v1),
    AFieldName, FieldToSqlStr(ftDateTime, v2, 1)]);
end;

class function TRadDbFilter.ToSql(const AFieldType: TFieldType; AOperation: TRadFilterOp;
                        const AFieldName: string; const v1, v2: Variant): string;
const
  CFilterFmt: array[TRadFilterOp] of string = (
    '=%s', '<>%s', '<%s', '<=%s', '>%s', '>=%s',
    'LIKE %s', 'NOT LIKE %s',
    'BETWEEN %s AND %s', 'NOT BETWEEN %s AND %s',
    'IN (%s)', 'NOT IN (%s)',
    'LIKE %s', 'LIKE %s'
  );
var
  s, Val1, Val2: string;
  Val: Variant;
begin
  Val1 := '';
  Val2 := '';

  if AOperation in [foBetween, foNotBetween] then
  begin
    if VarIsNull(v2) or VarIsEmpty(v2) then
    begin
      // One-sided range: outside [v1, open end) is below v1.
      if AOperation = foBetween then AOperation := foGreaterEqual else AOperation := foLess;
    end
    else if (AFieldType = ftDateTime) and (Frac(SQLTimeStampToDateTime(VarToSQLTimeStamp(v2))) = 0) then
      Exit(DayRangeSql(AFieldName, AOperation = foNotBetween, v1, v2))
    else
      Val2 := FieldToSqlStr(AFieldType, v2);
  end;

  s := AFieldName + ' ' + CFilterFmt[AOperation];

  case AOperation of
    foLike, foNotLike  : Val := '%' + VarToStr(v1) + '%';
    foBeginsWith       : Val := VarToStr(v1) + '%';
    foEndsWith         : Val := '%' + VarToStr(v1);
  else
    Val := v1;
  end;

  Val1 := FieldToSqlStr(AFieldType, Val);

  if Val2.IsEmpty then
    Result := Format(s, [Val1])
  else
    Result := Format(s, [Val1, Val2]);
end;

{ ═══════════════════════════════════════════════════════════════════════════════
  TRadEventHandler
  ═══════════════════════════════════════════════════════════════════════════════}

constructor TRadEventHandler.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FEnabled := True;
  FEvents  := [];
end;

destructor TRadEventHandler.Destroy;
begin
  Detach;
  inherited Destroy;
end;

procedure TRadEventHandler.SetQuery(const AValue: TRadQuery);
begin
  if AValue = FQuery then
    Exit;
  if FQuery <> nil then
  begin
    Detach;
    FQuery.RemoveFreeNotification(Self);
  end;
  FQuery := AValue;
  if FQuery = nil then
    Exit;
  FQuery.FreeNotification(Self);
  if not (csLoading in ComponentState) then
    Attach;
end;

procedure TRadEventHandler.Attach;
begin
  // Run time only: in the IDE the item would be written into the other form's DFM.
  if (FQuery <> nil) and not (csDesigning in ComponentState) then
    FQuery.Setting.EventHandlers.AddHandler(Self);
end;

procedure TRadEventHandler.Detach;
begin
  // A destroying query has already freed (or is freeing) its Setting.
  if (FQuery <> nil) and not (csDestroying in FQuery.ComponentState) then
    FQuery.Setting.EventHandlers.RemoveHandler(Self);
end;

procedure TRadEventHandler.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FQuery) then
    FQuery := nil;
end;

procedure TRadEventHandler.Loaded;
begin
  inherited Loaded;
  Attach;
end;

{ ── TRadEventHandlerItem ─────────────────────────────────────────────────────}

constructor TRadEventHandlerItem.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FEnabled := True;
  FHandler := nil;
end;

procedure TRadEventHandlerItem.Assign(Source: TPersistent);
var
  Src: TRadEventHandlerItem;
begin
  if Source is TRadEventHandlerItem then
  begin
    Src      := TRadEventHandlerItem(Source);
    FEnabled := Src.FEnabled;
    Handler  := Src.FHandler;
  end
  else
    inherited Assign(Source);
end;

procedure TRadEventHandlerItem.SetHandler(const AValue: TRadEventHandler);
var
  LHandlers: TRadEventHandlers;
  LQuery: TRadQuery;
begin
  if AValue = FHandler then
    Exit;
  LHandlers := TRadEventHandlers(Collection);
  LQuery := LHandlers.OwnerQuery;
  // Old DFMs may hold the same handler twice; loading them must not fail (dispatch calls it once).
  if (AValue <> nil) and (LHandlers.IndexOfHandler(AValue) >= 0)
    and not ((LQuery <> nil) and (csLoading in LQuery.ComponentState)) then
    raise EArgumentException.CreateFmt(SRadHandlerTwice, [AValue.Name]);
  FHandler := AValue;
  // The query deletes this handler's items in its Notification when the handler is freed.
  if (LQuery <> nil) and (AValue <> nil) then
    LQuery.FreeNotification(AValue);
end;

{ ── TRadEventHandlers ────────────────────────────────────────────────────────}

constructor TRadEventHandlers.Create(AOwner: TPersistent);
begin
  inherited Create(TRadEventHandlerItem);
  FOwner := AOwner;
end;

function TRadEventHandlers.GetOwner: TPersistent;
begin
  Result := FOwner;
end;

function TRadEventHandlers.Add: TRadEventHandlerItem;
begin
  Result := TRadEventHandlerItem(inherited Add);
end;

function TRadEventHandlers.GetItem(Index: Integer): TRadEventHandlerItem;
begin
  Result := TRadEventHandlerItem(inherited GetItem(Index));
end;

function TRadEventHandlers.OwnerQuery: TRadQuery;
begin
  Result := nil;
  if (FOwner is TRadQuerySetting) and (TRadQuerySetting(FOwner).GetOwner is TRadQuery) then
    Result := TRadQuery(TRadQuerySetting(FOwner).GetOwner);
end;

function TRadEventHandlers.IndexOfHandler(AHandler: TRadEventHandler): Integer;
begin
  for Result := 0 to Count - 1 do
    if Items[Result].Handler = AHandler then
      Exit;
  Result := -1;
end;

function TRadEventHandlers.AddHandler(AHandler: TRadEventHandler): TRadEventHandlerItem;
var
  LIdx: Integer;
begin
  LIdx := IndexOfHandler(AHandler);
  if LIdx >= 0 then
    Exit(Items[LIdx]);
  Result := Add;
  Result.Handler := AHandler;
end;

procedure TRadEventHandlers.RemoveHandler(AHandler: TRadEventHandler);
var
  I: Integer;
begin
  for I := Count - 1 downto 0 do
    if Items[I].Handler = AHandler then
      Delete(I);
end;

function TRadEventHandlers.GetEnumerator: TEnumerator;
begin
  Result := TEnumerator.Create(Self);
end;

constructor TRadEventHandlers.TEnumerator.Create(ACol: TRadEventHandlers);
begin
  FCol := ACol;
  FIdx := -1;
end;

function TRadEventHandlers.TEnumerator.MoveNext: Boolean;
begin
  Inc(FIdx);
  Result := FIdx < FCol.Count;
end;

function TRadEventHandlers.TEnumerator.GetCurrent: TRadEventHandlerItem;
begin
  Result := FCol[FIdx];
end;

{ ═══════════════════════════════════════════════════════════════════════════════
  TRadAutoValueItem / TRadAutoValues
  ═══════════════════════════════════════════════════════════════════════════════}

constructor TRadAutoValueItem.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FEnabled   := True;
  FEvents    := [];
  FFieldName := '';
  FCommand   := '';
  FValue     := Null;
end;

procedure TRadAutoValueItem.Assign(Source: TPersistent);
var
  Src: TRadAutoValueItem;
begin
  if Source is TRadAutoValueItem then
  begin
    Src        := TRadAutoValueItem(Source);
    FEnabled   := Src.FEnabled;
    FEvents    := Src.FEvents;
    FFieldName := Src.FFieldName;
    FCommand   := Src.FCommand;
    FValue     := Src.FValue;
  end
  else
    inherited Assign(Source);
end;

constructor TRadAutoValues.Create(AOwner: TPersistent);
begin
  inherited Create(TRadAutoValueItem);
  FOwner := AOwner;
end;

function TRadAutoValues.GetOwner: TPersistent; begin Result := FOwner; end;

function TRadAutoValues.Add: TRadAutoValueItem;
begin
  Result := TRadAutoValueItem(inherited Add);
end;

function TRadAutoValues.GetItem(Index: Integer): TRadAutoValueItem;
begin
  Result := TRadAutoValueItem(inherited GetItem(Index));
end;

function TRadAutoValues.GetEnumerator: TEnumerator;
begin
  Result := TEnumerator.Create(Self);
end;

constructor TRadAutoValues.TEnumerator.Create(ACol: TRadAutoValues);
begin
  FCol := ACol;
  FIdx := -1;
end;

function TRadAutoValues.TEnumerator.MoveNext: Boolean;
begin
  Inc(FIdx);
  Result := FIdx < FCol.Count;
end;

function TRadAutoValues.TEnumerator.GetCurrent: TRadAutoValueItem;
begin
  Result := FCol[FIdx];
end;

{ ═══════════════════════════════════════════════════════════════════════════════
  TRadFilterItem / TRadFilterCollection
  ═══════════════════════════════════════════════════════════════════════════════}

constructor TRadFilterItem.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FEnable    := True;
  FFieldType := TFieldType.ftUnknown;
end;

procedure TRadFilterItem.Assign(Source: TPersistent);
var
  Src: TRadFilterItem;
begin
  if Source is TRadFilterItem then
  begin
    Src         := TRadFilterItem(Source);
    FAlias      := Src.FAlias;
    FFilterField := Src.FFilterField;
    FFilter1    := Src.FFilter1;
    FFilter2    := Src.FFilter2;
    FOperation  := Src.FOperation;
    FCaption    := Src.FCaption;
    FFilterType := Src.FFilterType;
    FEnable     := Src.FEnable;
    FFieldType  := Src.FFieldType;
  end
  else
    inherited Assign(Source);
end;

function TRadFilterItem.GetDisplayName: string;
begin
  Result := FFilterField + '-' + FCaption;
end;

procedure TRadFilterItem.SetFilterField(const Value: string);
begin
  FFilterField := Value;
  if FFilter1.IsEmpty  then FFilter1  := Value;
  if FCaption.IsEmpty  then FCaption  := Value;
  inherited SetDisplayName(Value + '-' + FCaption);
end;

function TRadFilterItem.ResolvedField: string;
begin
  Result := '';
  if not FAlias.IsEmpty      then Result := FAlias + '.';
  if not FFilterField.IsEmpty then Result := Result + FFilterField
  else if not FFilter1.IsEmpty then Result := Result + FFilter1;
end;

constructor TRadFilterCollection.Create(AOwner: TPersistent);
begin
  inherited Create(TRadFilterItem);
  FOwner := AOwner;
end;

function TRadFilterCollection.GetOwner: TPersistent; begin Result := FOwner; end;

function TRadFilterCollection.Add: TRadFilterItem;
begin
  Result := TRadFilterItem(inherited Add);
end;

function TRadFilterCollection.GetItem(Index: Integer): TRadFilterItem;
begin
  Result := TRadFilterItem(inherited GetItem(Index));
end;

function TRadFilterCollection.GetEnumerator: TEnumerator;
begin
  Result := TEnumerator.Create(Self);
end;

constructor TRadFilterCollection.TEnumerator.Create(ACol: TRadFilterCollection);
begin
  FCol := ACol;
  FIdx := -1;
end;

function TRadFilterCollection.TEnumerator.MoveNext: Boolean;
begin
  Inc(FIdx);
  Result := FIdx < FCol.Count;
end;

function TRadFilterCollection.TEnumerator.GetCurrent: TRadFilterItem;
begin
  Result := FCol[FIdx];
end;

{ ═══════════════════════════════════════════════════════════════════════════════
  TRadQuerySetting
  ═══════════════════════════════════════════════════════════════════════════════}

constructor TRadQuerySetting.Create(AOwner: TPersistent);
begin
  FOwner         := AOwner;
  FEventHandlers := TRadEventHandlers.Create(Self);
  FAutoValues    := TRadAutoValues.Create(Self);
  FFilters       := TRadFilterCollection.Create(Self);
end;

destructor TRadQuerySetting.Destroy;
begin
  FEventHandlers.Free;
  FAutoValues.Free;
  FFilters.Free;
  inherited Destroy;
end;

function TRadQuerySetting.GetOwner: TPersistent;
begin
  Result := FOwner;
end;

function TRadQuerySetting.IsCommand(ACmd: TRadQueryCmd): Boolean;
begin
  Result := ACmd in FCommands;
end;

function TRadQuerySetting.SetCommand(ACmd: TRadQueryCmd; AValue: Boolean): TRadQuerySetting;
begin
  if AValue then Include(FCommands, ACmd) else Exclude(FCommands, ACmd);
  Result := Self;
end;

function TRadQuerySetting.LoadPermission(const AScope: string;
                                          const APermission: IPermission): TRadQuerySetting;
begin
  if APermission <> nil then
  begin
    SetCommand(rcNoInsert, not APermission.Get(AScope + '.add',    True));
    SetCommand(rcNoEdit,   not APermission.Get(AScope + '.edit',   True));
    SetCommand(rcNoDelete, not APermission.Get(AScope + '.delete', True));
  end;
  Result := Self;
end;

procedure TRadQuerySetting.SetAutoValues(const Value: TRadAutoValues);
begin
  FAutoValues.Assign(Value);
end;

{ ═══════════════════════════════════════════════════════════════════════════════
  TRadUnitOfWork
  ═══════════════════════════════════════════════════════════════════════════════}

constructor TRadUnitOfWork.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems  := TList<TRadWorkItem>.Create;
  FInWork := False;
end;

destructor TRadUnitOfWork.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TRadUnitOfWork.SetConnection(const Value: TRadConnection);
begin
  if FInWork or (FInRun > 0) then
    raise Exception.Create('İşlem devam ederken bağlantı değiştirilemez.');
  FConnection := Value;
end;

class function TRadUnitOfWork.ActionToStr(const AAction: TRadWorkAction): string;
begin
  case AAction of
    waInsert  : Result := 'INSERT';
    waUpdate  : Result := 'UPDATE';
    waDelete  : Result := 'DELETE';
    waExecSQL : Result := 'EXECSQL';
  else
    Result := 'NONE';
  end;
end;

procedure TRadUnitOfWork.RegisterDataSet(ADataSet: TDataSet; AAction: TRadWorkAction);
var
  Item: TRadWorkItem;
begin
  // İşlem FConnection üzerinde açılır: başka bağlantıdaki bir veri kümesi kendi başına commit eder ve
  // geri alınamaz. Bağlantısız veri kümeleri (bellek tabloları) serbest.
  if (FConnection <> nil) and (ADataSet is TCustomDADataSet) and
     (TCustomDADataSet(ADataSet).Connection <> FConnection) then
    raise EDatabaseError.CreateFmt('TRadUnitOfWork: "%s" başka bir bağlantıda; işlem "%s" üzerinde.',
      [ADataSet.Name, FConnection.Name]);
  Item.DataSet := ADataSet;
  Item.Action  := AAction;
  Item.SQL     := '';
  FItems.Add(Item);
  FInWork := True;
end;

procedure TRadUnitOfWork.RegisterSQL(const ASQL: string);
var
  Item: TRadWorkItem;
begin
  Item.DataSet := nil;
  Item.Action  := waExecSQL;
  Item.SQL     := ASQL;
  FItems.Add(Item);
  FInWork := True;
end;

// İşlem sınırı: kendi başlattığı işlemi bitirir, açık bir işleme savepoint ile katılır (TRadQuery._BeginWork gibi).
// Dönen ad boşsa işlemi bu çağrı başlattı.
function TRadUnitOfWork.IsBasla: string;
begin
  if FConnection = nil then
    raise Exception.Create('TRadUnitOfWork: Connection atanmamış.');
  if TUniConnection(FConnection).InTransaction then
  begin
    Result := 'UOW_' + Copy(GuidToString(TGuid.NewGuid), 2, 8);
    FConnection.Savepoint(Result);
  end
  else
  begin
    Result := '';
    FConnection.StartTransaction;
  end;
end;

procedure TRadUnitOfWork.IsBitir(const ASavepoint: string);
begin
  if ASavepoint = '' then
    FConnection.Commit
  else
    FConnection.ReleaseSavepoint(ASavepoint);
end;

procedure TRadUnitOfWork.IsGeriAl(const ASavepoint: string);
begin
  if ASavepoint = '' then
  begin
    if TUniConnection(FConnection).InTransaction then
      FConnection.Rollback;
  end
  else
    FConnection.RollbackToSavepoint(ASavepoint);
end;

function TRadUnitOfWork.Commit: Boolean;
var
  i      : Integer;
  Item   : TRadWorkItem;
  Updated: TList<TDataSet>;
  LSp    : string;
begin
  Result := False;
  if (FConnection = nil) or (FItems.Count = 0) then Exit;

  FInCommit := True;
  Updated   := TList<TDataSet>.Create;
  try
    LSp := IsBasla;
    try
      for i := 0 to FItems.Count - 1 do
      begin
        Item := FItems[i];
        case Item.Action of
          waInsert, waUpdate, waDelete:
            if Assigned(Item.DataSet) then
            begin
              if Item.DataSet.State in [dsInsert, dsEdit] then
                Item.DataSet.Post;
              if (Item.DataSet is TRadQuery) and TRadQuery(Item.DataSet).CachedUpdates then
              begin
                TRadQuery(Item.DataSet).ApplyUpdates;
                if not Updated.Contains(Item.DataSet) then
                  Updated.Add(Item.DataSet);
              end;
            end;
          waExecSQL:
            FConnection.ExecSQL(Item.SQL);
        end;
      end;

      for i := 0 to Updated.Count - 1 do
        TRadQuery(Updated[i])._ExecuteSQLCommands;

      IsBitir(LSp);
      Result := True;
      Clear;
    except
      IsGeriAl(LSp);
      raise;
    end;
  finally
    Updated.Free;
    FInCommit := False;
  end;
end;

// Kayıtlı işleri bırakır; bağlantının işlemine dokunmaz (UoW işlemi yalnız Commit ve Run içinde açar). Önbellekli
// sorguların bekleyen değişiklikleri iptal edilir.
procedure TRadUnitOfWork.Rollback;
var
  Item: TRadWorkItem;
begin
  for Item in FItems do
    if (Item.DataSet is TRadQuery) and TRadQuery(Item.DataSet).CachedUpdates then
      TRadQuery(Item.DataSet).CancelUpdates;
  Clear;
end;

procedure TRadUnitOfWork.Run(AProc: TProc);
var
  LSp: string;
begin
  LSp := IsBasla;
  Inc(FInRun);
  try
    try
      AProc();
      IsBitir(LSp);
    except
      IsGeriAl(LSp);
      raise;
    end;
  finally
    Dec(FInRun);
  end;
end;

procedure TRadUnitOfWork.Clear;
begin
  FItems.Clear;
  FInWork := False;
end;

{ ═══════════════════════════════════════════════════════════════════════════════
  TRadConnectionSetting
  ═══════════════════════════════════════════════════════════════════════════════}

constructor TRadConnectionSetting.Create(AOwner: TRadConnection);
begin
  inherited Create;
  FConnection := AOwner;
  FDBVersion  := -1;  // -1 = henüz okunmadı
end;

destructor TRadConnectionSetting.Destroy;
begin
  FSqlFileList.Free;
  inherited Destroy;
end;

function TRadConnectionSetting.GetDBVersion: Integer;
begin
  Result := FDBVersion;
  if FDBVersion > -1 then Exit;
  if FConnection.Connected and not FSettingTable.IsEmpty and not FVersionField.IsEmpty then
    if FConnection.TableExists(FSettingTable) then
      FDBVersion := FConnection.QueryScalar(
        'SELECT ' + FVersionField + ' FROM ' + FSettingTable, 0);
  Result := FDBVersion;
end;

procedure TRadConnectionSetting.MigrateDBFolder(const AFolder: string);
var
  i      : Integer;
  s      : string;
  ArgFile: TArray<string>;
  SqlFolder: string;
  Script : TUniScript;
begin
  SqlFolder := AFolder + PathDelim + FConnection.ProviderName + PathDelim;
  if not FConnection.Connected then Exit;
  if not TDirectory.Exists(SqlFolder) then
  begin
    ForceDirectories(SqlFolder);
    Exit;
  end;

  if not Assigned(FSqlFileList) then
  begin
    ArgFile := TDirectory.GetFiles(SqlFolder, '*.sql');
    if Length(ArgFile) > 0 then
    begin
      FSqlFileList := TList<TPair<Cardinal, string>>.Create;
      for s in ArgFile do
      begin
        i := StrToIntDef(TPath.GetFileNameWithoutExtension(s), 0);
        if i > DBVersion then
          FSqlFileList.Add(TPair<Cardinal, string>.Create(i, s));
      end;
      FSqlFileList.Sort(TComparer<TPair<Cardinal, string>>.Construct(
        function(const Left, Right: TPair<Cardinal, string>): Integer
        begin
          Result := CompareInteger(Left.Key, Right.Key);
        end
      ));
    end;
  end;

  if not Assigned(FSqlFileList) then Exit;

  Script := TUniScript.Create(nil);
  try
    Script.Connection := FConnection;
    for var SqlFile in FSqlFileList do
      Script.ExecuteFile(SqlFile.Value);
  finally
    Script.Free;
  end;
end;

{ ═══════════════════════════════════════════════════════════════════════════════
  TRadConnection
  ═══════════════════════════════════════════════════════════════════════════════}

constructor TRadConnection.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FSetting := TRadConnectionSetting.Create(Self);
end;

destructor TRadConnection.Destroy;
begin
  FSetting.Free;
  inherited Destroy;
end;

function TRadConnection.DoGenID(const AScope: string; const AInc: Cardinal): Variant;
begin
  if Assigned(FIDGenerator) then
    Result := FIDGenerator(AScope, AInc)
  else
    Result := Null;
end;

// Arka plan işi için AYRI oturum: ayarlar kopyalanır, bağlanmaz. AssignConnect kullanılmaz: UniDAC
// belgesine göre o, kaynağın bağlantısını PAYLAŞIR; arka plan işi aynı oturumu başka bir thread'den
// kullanırdı (canlı ölçüldü: pg_backend_pid aynıydı). Çağıranın thread'inde çağrılmalı.
function TRadConnection.CloneConnection: TUniConnection;
begin
  Result := TUniConnection.Create(nil);
  try
    Result.ProviderName := ProviderName;
    Result.ConnectString := ConnectString;
    Result.SpecificOptions.Assign(SpecificOptions);
    Result.LoginPrompt := False;   // arka planda diyalog açılamaz
    Result.AfterConnect := Self.OnConnectSetting;
    if Pooling then
    begin
      Result.Pooling := True;
      Result.PoolingOptions.MinPoolSize        := PoolingOptions.MinPoolSize;
      Result.PoolingOptions.MaxPoolSize        := PoolingOptions.MaxPoolSize;
      Result.PoolingOptions.ConnectionLifetime := PoolingOptions.ConnectionLifetime;
      Result.PoolingOptions.Validate           := PoolingOptions.Validate;
    end;
  except
    Result.Free;
    raise;
  end;
end;



{ Bağlantı }

function TRadConnection.TryConnect: Boolean;
begin
  Result := False;
  try
    Connect;
    Result := True;
  except
  end;
end;

function TRadConnection.Ping: Boolean;
begin
  Result := False;
  try
    inherited Ping;
    Result := True;
  except
  end;
end;

{ DB meta helpers }

function TRadConnection.ServerType: TSqlDBDefinition;
var
  pn: string;
begin
  pn := LowerCase(ProviderName);
  if pn.Contains('mssql') or pn.Contains('sqlserver') then
    Result := dMSSQL
  else if pn.Contains('postgre') then
    Result := dPostgreSQL
  else if pn.Contains('mysql') then
    Result := dMySQL
  else if pn.Contains('firebird') then
    Result := dFirebird
  else if pn.Contains('oracle') then
    Result := dOracle
  else if pn.Contains('sqlite') then
    Result := dSQLite
  else
    Result := dUnknown;
end;

procedure TRadConnection.ServerMacroLoad;
begin
  case ServerType of
    dMSSQL:
      Macros.Add('now', 'CURRENT_TIMESTAMP', 'SQLServer');
    dPostgreSQL:
      Macros.Add('now', 'CURRENT_TIMESTAMP', 'PostgreSQL');
    dMySQL:
      Macros.Add('now', 'NOW()', 'MySQL');
  end;
end;

function TRadConnection.TableExists(const ATableName: string): Boolean;
var
  q: TUniQuery;
begin
  Result := False;
  q := TUniQuery.Create(nil);
  try
    q.Connection := Self;
    case ServerType of
      dMSSQL:
        q.SQL.Text := 'SELECT 1 FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME = :N';
      dPostgreSQL:
        q.SQL.Text := 'SELECT 1 FROM information_schema.tables WHERE table_name = :N';
      dMySQL:
        q.SQL.Text := 'SELECT 1 FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME = :N AND TABLE_SCHEMA = DATABASE()';
    else
      q.SQL.Text := 'SELECT 1 FROM INFORMATION_SCHEMA.TABLES WHERE TABLE_NAME = :N';
    end;
    q.ParamByName('N').AsString := ATableName;
    q.Open;
    Result := not q.IsEmpty;
    q.Close;
  finally
    q.Free;
  end;
end;

function TRadConnection.QueryScalar(const ASQL: string; const ADefault: Variant): Variant;
var
  q: TUniQuery;
begin
  Result := ADefault;
  q := TUniQuery.Create(nil);
  try
    q.Connection := Self;
    q.SQL.Text   := ASQL;
    q.Open;
    if not q.IsEmpty then Result := q.Fields[0].Value;
    q.Close;
  finally
    q.Free;
  end;
end;

{ Audit }

function TRadConnection.AuditCapture(ADataSet: TDataSet; const AOperation: string): string;
var
  i         : Integer;
  LSnapshot : IDocDict;
  LField    : TField;
  TableName : string;
  RecID     : string;
begin
  TableName := (ADataSet as TRadQuery)._TableName;
  // GUID alanların AsString değeri süslü parantezlidir; kayit_id'ye düz uuid yazılır.
  LField    := ADataSet.FindField((ADataSet as TRadQuery).KeyFields);
  if LField <> nil then
   RecID     :=  LField.AsString.Trim(['{', '}']);

  LSnapshot := DocDict();
  for i := 0 to ADataSet.FieldCount - 1 do
  begin
    LField := ADataSet.Fields[i];
    if (AOperation = 'UPDATE') and (FSetting.Audit = auChange) then
    begin
      if LField._IsChange and not (LField.FieldKind in [fkCalculated, fkLookup]) then
        LSnapshot.SetDefault(LField.FieldName, _ArrFast([LField.OldValue, LField.Value]));
    end
    else
      LSnapshot.SetDefault(LField.FieldName, LField.Value);
  end;

  // id yazılmaz: sys_audit_log.id uuidv7() varsayılanını kendisi üretir.
  // Kullanıcı adı AuditUser'dan gelir; oturum açılmadıysa NULL kalır.

  if TableName.IsEmpty then TableName := '<Bilinmeye>';
  if RecID.IsEmpty then     RecID     := '<Bilinmeye>';
  Result :=
    'INSERT INTO sys_audit_log (tablo_adi, kayit_id, kullanici, operasyon, snapshot) ' +
    'VALUES (' + QuotedStr(TableName)           + ', ' +
               QuotedStr(RecID)                 + ', ' +
               IfThen(FAuditUser = '', 'NULL', QuotedStr(FAuditUser)) + ', ' +
               QuotedStr(AOperation)            + ', ' +
               QuotedStr(LSnapshot.Json)        + ')';
end;

{ Query factory & RAII }

function TRadConnection.NewQuery: TRadQuery;
begin
  Result := TRadQuery.Create(nil);
  Result.Connection := Self;
end;

function TRadConnection.NewQuery(const ASQL: string): TRadQuery;
begin
  Result := NewQuery;
  Result.SQL.Text := ASQL;
end;

procedure TRadConnection.WithQuery(AProc: TQueryProc);
var
  q: TRadQuery;
begin
  q := NewQuery;
  try
    AProc(q);
  finally
    q.Free;
  end;
end;

procedure TRadConnection.WithQuery(const ASQL: string; AProc: TQueryProc);
var
  q: TRadQuery;
begin
  q := NewQuery(ASQL);
  try
    AProc(q);
  finally
    q.Free;
  end;
end;

{ Quick exec }

function TRadConnection.Exec(const ASQL: string): Variant;
begin
  Result := ExecSQL(ASQL);
end;

function TRadConnection.Exec(const ASQL: string; const AParams: array of Variant): Variant;
begin
  Result := ExecSQL(ASQL, AParams);
end;

procedure TRadConnection.ExecBatch(const ASQLList: array of string);
begin
  ExecBatch(ASQLList, []);
end;

procedure TRadConnection.ExecBatch(const ASQLList: array of string;
                                   const AParamsList: array of TArray<Variant>);
var
  LSQL: TArray<string>;
  LParams: TArray<TArray<Variant>>;
  I: Integer;
begin
  // An anonymous method cannot capture an open array (E2555): copy both first.
  SetLength(LSQL, Length(ASQLList));
  for I := 0 to High(ASQLList) do
    LSQL[I] := ASQLList[I];
  SetLength(LParams, Length(AParamsList));
  for I := 0 to High(AParamsList) do
    LParams[I] := AParamsList[I];
  InTransaction(
    procedure
    var
      J: Integer;
    begin
      for J := 0 to High(LSQL) do
        if J <= High(LParams) then
          ExecSQL(LSQL[J], LParams[J])
        else
          ExecSQL(LSQL[J]);
    end);
end;

function TRadConnection.ExecAsync(const ASQL: string): TRadTask;
var
  LSQL: string;
  LConn: TUniConnection;
begin
  LSQL := ASQL;
  LConn := CloneConnection;   // ayarlar çağıranın thread'inde okunur
  Result := TRadTask.Create(procedure(t: TRadTask) begin
    try
      LConn.Connect;
      try
        LConn.ExecSQL(LSQL);
      finally
        LConn.Disconnect;
      end;
    finally
      LConn.Free;
    end;
  end);
end;

function TRadConnection.ExecAsync(const ASQL: string; const AParams: array of Variant): TRadTask;
var
  LSQL   : string;
  LParams: TArray<Variant>;
  LConn  : TUniConnection;
begin
  LSQL := ASQL;
  SetLength(LParams, Length(AParams));
  for var i := 0 to High(AParams) do LParams[i] := AParams[i];

  LConn := CloneConnection;
  Result := TRadTask.Create(procedure(t: TRadTask) begin
    try
      LConn.Connect;
      try
        LConn.ExecSQL(LSQL, LParams);
      finally
        LConn.Disconnect;
      end;
    finally
      LConn.Free;
    end;
  end);
end;

{ Connection-level scalar — private helper }

procedure BindQ(q: TRadQuery; const AParams: array of Variant);
begin
  for var i := 0 to High(AParams) do
    q.Params[i].Value := AParams[i];
end;

{ Parametreli overload'lar }

function TRadConnection.QueryInt(const ASQL: string; const AParams: array of Variant; ADefault: Integer): Integer;
var q: TRadQuery;
begin
  q := NewQuery(ASQL);
  try
    BindQ(q, AParams); q.Open;
    Result := IfThen(q.IsEmpty, ADefault, q.Fields[0].AsInteger);
  finally q.Free; end;
end;

function TRadConnection.QueryInt64(const ASQL: string; const AParams: array of Variant; ADefault: Int64): Int64;
var q: TRadQuery;
begin
  q := NewQuery(ASQL);
  try
    BindQ(q, AParams); q.Open;
    Result := IfThen(q.IsEmpty, ADefault, q.Fields[0].AsLargeInt);
  finally q.Free; end;
end;

function TRadConnection.QueryStr(const ASQL: string; const AParams: array of Variant; const ADefault: string): string;
var q: TRadQuery;
begin
  q := NewQuery(ASQL);
  try
    BindQ(q, AParams); q.Open;
    if q.IsEmpty then Result := ADefault else Result := q.Fields[0].AsString;
  finally q.Free; end;
end;

function TRadConnection.QueryFloat(const ASQL: string; const AParams: array of Variant; ADefault: Double): Double;
var q: TRadQuery;
begin
  q := NewQuery(ASQL);
  try
    BindQ(q, AParams); q.Open;
    Result := IfThen(q.IsEmpty, ADefault, q.Fields[0].AsFloat);
  finally q.Free; end;
end;

function TRadConnection.QueryBool(const ASQL: string; const AParams: array of Variant; ADefault: Boolean): Boolean;
var q: TRadQuery;
begin
  q := NewQuery(ASQL);
  try
    BindQ(q, AParams); q.Open;
    if q.IsEmpty then Result := ADefault else Result := q.Fields[0].AsBoolean;
  finally q.Free; end;
end;

function TRadConnection.QueryVar(const ASQL: string; const AParams: array of Variant): Variant;
var q: TRadQuery;
begin
  q := NewQuery(ASQL);
  try
    BindQ(q, AParams); q.Open;
    if q.IsEmpty then Result := Null else Result := q.Fields[0].Value;
  finally q.Free; end;
end;

function TRadConnection.QueryExists(const ASQL: string; const AParams: array of Variant): Boolean;
var q: TRadQuery;
begin
  q := NewQuery(ASQL);
  try
    BindQ(q, AParams); q.Open;
    Result := not q.IsEmpty;
  finally q.Free; end;
end;

{ Parametresiz overload'lar }

function TRadConnection.QueryInt   (const ASQL: string; ADefault: Integer): Integer;  begin Result := QueryInt   (ASQL, [], ADefault); end;
function TRadConnection.QueryInt64 (const ASQL: string; ADefault: Int64): Int64;      begin Result := QueryInt64 (ASQL, [], ADefault); end;
function TRadConnection.QueryStr   (const ASQL: string; const ADefault: string): string; begin Result := QueryStr(ASQL, [], ADefault); end;
function TRadConnection.QueryFloat (const ASQL: string; ADefault: Double): Double;    begin Result := QueryFloat (ASQL, [], ADefault); end;
function TRadConnection.QueryBool  (const ASQL: string; ADefault: Boolean): Boolean;  begin Result := QueryBool  (ASQL, [], ADefault); end;
function TRadConnection.QueryVar   (const ASQL: string): Variant;                     begin Result := QueryVar   (ASQL, []); end;
function TRadConnection.QueryExists(const ASQL: string): Boolean;                     begin Result := QueryExists(ASQL, []); end;

{ Transaction }

procedure TRadConnection.InTransaction(AProc: TProc);
begin
  StartTransaction;
  try
    AProc();
    Commit;
  except
    Rollback;
    raise;
  end;
end;

function TRadConnection.InTransaction(AFunc: TFunc<Boolean>): Boolean;
begin
  StartTransaction;
  try
    Result := AFunc();
    if Result then Commit else Rollback;
  except
    Rollback;
    raise;
  end;
end;

procedure TRadConnection.WithSavepoint(const AName: string; AProc: TProc);
begin
  Savepoint(AName);
  try
    AProc();
    ReleaseSavepoint(AName);
  except
    RollbackToSavepoint(AName);
    raise;
  end;
end;

{ ═══════════════════════════════════════════════════════════════════════════════
  TRadQuery
  ═══════════════════════════════════════════════════════════════════════════════}

constructor TRadQuery.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FSQLCommands := TList<string>.Create;
  FSetting     := TRadQuerySetting.Create(Self);
  FLastFilter  := Null;
end;

destructor TRadQuery.Destroy;
begin
  Destroying;   // csDestroying before FSetting goes, so handlers detaching now leave it alone
  if FAsyncConnection <> nil then
  begin
    Close;
    Connection := nil;
    FreeAndNil(FAsyncConnection);
  end;
  FSQLCommands.Free;
  FreeAndNil(FSetting);
  FDetailSets.Free;
  inherited Destroy;
end;

procedure TRadQuery.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation <> opRemove then
    Exit;
  if AComponent = FAsyncSource then
    FAsyncSource := nil;
  if (AComponent is TRadEventHandler) and (FSetting <> nil) and not (csDestroying in ComponentState) then
    FSetting.EventHandlers.RemoveHandler(TRadEventHandler(AComponent));
end;

function TRadQuery.AsCn: TRadConnection;
begin
  // OpenAsync sonrası sorgu kendi klonunda açıktır; işlem ve klonlama kaynak bağlantıda kalır.
  if (FAsyncConnection <> nil) and (Connection = FAsyncConnection) and (FAsyncSource <> nil) then
    Result := FAsyncSource
  else
    Result := TRadConnection(Connection);
end;

{ ── Internal transaction ─────────────────────────────────────────────────────}

procedure TRadQuery._BeginWork;
begin
  if Assigned(FUnitOfWork) then Exit;

  if Connection.InTransaction then
  begin
    FOwnsTransactionType := 10;
    FSavePointName := 'SP_' + Copy(GuidToString(TGuid.NewGuid), 2, 8);
    Connection.Savepoint(FSavePointName);
  end
  else
  begin
    FOwnsTransactionType := 1;
    FSavePointName := '';
    Connection.StartTransaction;
  end;
end;

procedure TRadQuery._CommitWork;
begin
  if Assigned(FUnitOfWork) then Exit;

  if FOwnsTransactionType = 1 then
    Connection.Commit
  else if FSavePointName <> '' then
    Connection.ReleaseSavepoint(FSavePointName);

  FOwnsTransactionType := 0;
  FSavePointName := '';
end;

procedure TRadQuery._RollbackWork;
begin
  if Assigned(FUnitOfWork) then Exit;

  if FOwnsTransactionType = 1 then
    Connection.Rollback
  else if FSavePointName <> '' then
    Connection.RollbackToSavepoint(FSavePointName);

  FOwnsTransactionType := 0;
  FSavePointName := '';
end;

procedure TRadQuery._ExecuteSQLCommands;
var
  s: string;
begin
  for s in FSQLCommands do
    Connection.ExecSQL(s);
  FSQLCommands.Clear;
end;

procedure TRadQuery._AddWorkAction(const AAction: TRadWorkAction);
begin
  if Assigned(FUnitOfWork) and FUnitOfWork.InCommit then Exit;

  if AsCn.Setting.Audit <> auNone then
    FSQLCommands.Add(AsCn.AuditCapture(Self, TRadUnitOfWork.ActionToStr(AAction)));

  if Assigned(FUnitOfWork) then
    FUnitOfWork.RegisterDataSet(Self, AAction);
end;

function TRadQuery._Transaction: TUniTransaction;
begin
  if (State = dsEdit) and Assigned(UpdateTransaction) then
    Result := UpdateTransaction
  else if Assigned(Transaction) then
    Result := Transaction
  else if Assigned(Connection) then
    Result := (Connection as TUniConnection).DefaultTransaction
  else
    Result := nil;
end;

{ ── ID ───────────────────────────────────────────────────────────────────────}

function TRadQuery._GenID(const AScopeName: string): Variant;
var
  Scope: string;
begin
  Scope := IfThen(AScopeName.IsEmpty, _TableName, AScopeName);
  Assert(not Scope.IsEmpty, Name + ' — kapsam adı verilmemiş');
  Result := AsCn.DoGenID(Scope);
end;

function TRadQuery._LastInsertId: Largeint;
begin
  Result := 0;
  if KeyFields.IsEmpty or (FindField(KeyFields) = nil) then Exit;
  Result := FieldByName(KeyFields).AsLargeInt;
end;

{ ── Detail setler ────────────────────────────────────────────────────────────}

function TRadQuery._DetailSets: TList<TDataSet>;
begin
  if not Assigned(FDetailSets) then
  begin
    FDetailSets := TList<TDataSet>.Create;
    GetDetailDataSets(FDetailSets);
  end;
  Result := FDetailSets;
end;

procedure TRadQuery._DetailsOpen;
begin
  if rcDetailsOpen in FSetting.Commands then
    for var i := 0 to _DetailSets.Count - 1 do
      (_DetailSets[i] as TRadQuery).Open;
end;

procedure TRadQuery._DetailsPost;
begin
  if rcDetailsPost in FSetting.Commands then
    for var i := 0 to _DetailSets.Count - 1 do
      (_DetailSets[i] as TRadQuery)._Post;
end;

{ ── Event dispatcher ─────────────────────────────────────────────────────────}

procedure TRadQuery.DoEvent(const AEvent: TRadDSEventKind);
var
  Itm : TRadAutoValueItem;
  fld : TField;
  vr  : Variant;
begin
  FLastEvent := AEvent;
  if not Active then Exit;

  if Assigned(AsCn.GlobalEvent) then
    AsCn.GlobalEvent(AEvent, Self, []);

  for Itm in FSetting.AutoValues do
    if Itm.Enabled and (AEvent in Itm.Events) then
    begin
      if Itm.Command.IsEmpty then
        _Value(Itm.FieldName, Itm.Value)
      else if Assigned(AsCn.CmdExecutor) then
      begin
        fld := _F(Itm.FieldName);
        vr  := AsCn.CmdExecutor(Itm.Command, Self, [TValue.From<TField>(fld)]);
        if vr <> Unassigned then
          fld.Value := vr;
      end;
    end;

  DispatchHandlers(AEvent);
end;

procedure TRadQuery.DispatchHandlers(const AEvent: TRadDSEventKind);
var
  LList: TList<TRadEventHandler>;
  HItm: TRadEventHandlerItem;
  LHandler: TRadEventHandler;
begin
  if FSetting.EventHandlers.Count = 0 then
    Exit;   // scroll events arrive per row: no allocation when nothing listens
  // Snapshot first: an OnEvent may free a handler, and the item list shrinks under the loop.
  LList := TList<TRadEventHandler>.Create;
  try
    for HItm in FSetting.EventHandlers do
      if HItm.Enabled and (HItm.Handler <> nil) and not LList.Contains(HItm.Handler) then
        LList.Add(HItm.Handler);
    for LHandler in LList do
      if (FSetting.EventHandlers.IndexOfHandler(LHandler) >= 0) and LHandler.Enabled
        and (AEvent in LHandler.Events) and Assigned(LHandler.OnEvent) then
        LHandler.OnEvent(AEvent, Self, []);
  finally
    LList.Free;
  end;
end;

{ ── TDataSet override'ları ───────────────────────────────────────────────────}

procedure TRadQuery.DoAfterDelete;  begin inherited DoAfterDelete;  DoEvent(evAfterDelete);  end;
procedure TRadQuery.DoAfterInsert;  begin _DetailsOpen; DoEvent(evAfterInsert); inherited DoAfterInsert; end;
procedure TRadQuery.DoAfterOpen;    begin _DetailsOpen; DoEvent(evAfterOpen);   inherited DoAfterOpen;   end;
procedure TRadQuery.DoAfterPost;    begin _DetailsPost; DoEvent(evAfterPost);   inherited DoAfterPost;   end;
procedure TRadQuery.DoAfterScroll;  begin _DetailsOpen; DoEvent(evAfterScroll); inherited DoAfterScroll; end;
procedure TRadQuery.DoBeforeScroll; begin DoEvent(evBeforeScroll); inherited DoBeforeScroll; end;

procedure TRadQuery.DoAfterEdit;
begin
  if (rcMasterEdit in FSetting.Commands) and (MasterSource <> nil) then
    MasterSource.DataSet._Edit;
  DoEvent(evAfterEdit);
  inherited DoAfterEdit;
end;

procedure TRadQuery.DoBeforeDelete;
begin
  DoEvent(evBeforeDelete);
  inherited DoBeforeDelete;
  _AddWorkAction(waDelete);
end;

procedure TRadQuery.DoBeforeEdit;
begin
  DoEvent(evBeforeEdit);
  inherited DoBeforeEdit;
end;

procedure TRadQuery.DoBeforeInsert;
begin
  DoEvent(evBeforeInsert);
  inherited DoBeforeInsert;
end;

procedure TRadQuery.DoBeforeOpen;
begin
  if Assigned(Connection) and Assigned(AsCn.GlobalEvent) then
    AsCn.GlobalEvent(evBeforeOpen, Self, []);
  inherited DoBeforeOpen;
end;

procedure TRadQuery.DoBeforePost;
begin
  if (State = dsInsert)
    and (rcMasterInsertID in FSetting.Commands)
    and Assigned(MasterSource)
    and not MasterFields.IsEmpty
    and not DetailFields.IsEmpty
  then
    _V[DetailFields] := MasterSource.DataSet._V[MasterFields];

  DoEvent(evBeforePost);
  inherited DoBeforePost;

  if State = dsInsert then
    _AddWorkAction(waInsert)
  else if State = dsEdit then
    _AddWorkAction(waUpdate);
end;

procedure TRadQuery.Loaded;
begin
  inherited Loaded;
end;

procedure TRadQuery.ApplyUpdates;
begin
  if Assigned(FUnitOfWork) then
  begin
    inherited ApplyUpdates;
    Exit;
  end;

  _BeginWork;
  try
    inherited ApplyUpdates;
    _ExecuteSQLCommands;
    _CommitWork;
    CommitUpdates;
  except
    _RollbackWork;
    RestoreUpdates;
    FSQLCommands.Clear;
    raise;
  end;
end;

procedure TRadQuery.Post;
begin
  if Assigned(FUnitOfWork) or CachedUpdates then
  begin
    inherited Post;
    Exit;
  end;

  _BeginWork;
  try
    inherited Post;
    _ExecuteSQLCommands;
    _CommitWork;
  except
    _RollbackWork;
    FSQLCommands.Clear;
    raise;
  end;
end;

procedure TRadQuery.InternalDelete;
begin
  if Assigned(FUnitOfWork) or CachedUpdates then
  begin
    inherited InternalDelete;
    Exit;
  end;

  _BeginWork;
  try
    inherited InternalDelete;
    _ExecuteSQLCommands;
    _CommitWork;
  except
    _RollbackWork;
    FSQLCommands.Clear;
    raise;
  end;
end;

{ ── Fluent kurulum ───────────────────────────────────────────────────────────}

function TRadQuery.Text(const ASQL: string): TRadQuery;
begin
  SQL.Text := ASQL;
  Result   := Self;
end;

function TRadQuery.Param(const AName: string; const AValue: Variant): TRadQuery;
begin
  ParamByName(AName).Value := AValue;
  Result := Self;
end;

function TRadQuery.ParamNull(const AName: string; AType: TFieldType): TRadQuery;
begin
  with ParamByName(AName) do
  begin
    DataType := AType;
    Clear;
  end;
  Result := Self;
end;

function TRadQuery.BindDoc(const ADoc: TDocVariantData): TRadQuery;
var
  i   : Integer;
  name: RawUtf8;
  p   : TParam;
begin
  for i := 0 to ADoc.Count - 1 do
  begin
    name := ADoc.Names[i];
    p    := ParamByName(Utf8ToString(name));
    if Assigned(p) then
      p.Value := ADoc.Values[i];
  end;
  Result := Self;
end;

function TRadQuery.CachedMode(AEnabled: Boolean): TRadQuery;
begin
  CachedUpdates := AEnabled;
  DMLRefresh    := AEnabled;
  Result := Self;
end;

{ ── Filtre ───────────────────────────────────────────────────────────────────}

function VarIsSame(const A, B: Variant): Boolean;
begin
  if TVarData(A).VType <> TVarData(B).VType then
    Result := False
  else
    Result := A = B;
end;

procedure TRadQuery.FiltreApply(const AValue: Variant);
var
  Itm    : TRadFilterItem;
  s, tmp : string;
begin
  if VarIsNull(AValue) or VarToStr(AValue).IsEmpty then
  begin
    FiltreClear;
    Exit;
  end;

  if VarIsSame(AValue, FLastFilter) then Exit;
  FLastFilter := AValue;

  s := '';
  for Itm in FSetting.Filters do
    if Itm.Enable then
    begin
      if Itm.FieldType = TFieldType.ftUnknown then
        Itm.FieldType := FieldByName(Itm.Filter1).DataType;

      tmp := TRadDbFilter.ToSql(Itm.FieldType, Itm.Operation, Itm.ResolvedField, AValue, Null);
      if not tmp.IsEmpty then
      begin
        if not s.IsEmpty then
          s := s + RadFilterTypeConst[Integer(Itm.FilterType) + 1];
        s := s + tmp;
      end;
    end;

  if s.IsEmpty then
    Filtered := False
  else
  begin
    FilterSQL := s;
    Filtered  := True;
  end;
end;

procedure TRadQuery.FiltreClear;
begin
  FilterSQL   := '';
  Filtered    := False;
  FLastFilter := Null;
end;

{ ── Iterasyon & çıktı ────────────────────────────────────────────────────────}

procedure TRadQuery.Each(AProc: TProc);
begin
  DisableControls;
  try
    First;
    while not Eof do
    begin
      AProc();
      Next;
    end;
  finally
    EnableControls;
  end;
end;

function TRadQuery.ToDocList: IDocList;
var
  list: IDocList;
begin
  list := DocList;
  DisableControls;
  try
    First;
    while not Eof do
    begin
      var dict := DocDict;
      for var i := 0 to Fields.Count - 1 do
        dict.S[StringToUtf8(Fields[i].FieldName)] := StringToUtf8(Fields[i].AsString);
      list.Append(dict.AsVariant);
      Next;
    end;
  finally
    EnableControls;
  end;
  Result := list;
end;

procedure TRadQuery._ToList(const ALst: TStrings; const AFields: TArray<string>;
                            const AFormat: string);
var
  cnt: Integer;
  fmt: Boolean;
begin
  cnt := Length(AFields);
  fmt := not AFormat.IsEmpty;
  ALst.BeginUpdate;
  ALst.Clear;
  try
    _DoEof(procedure begin
      case cnt of
        0: ALst.Add(Fields[0].AsString);
        1: if fmt then ALst.Add(Format(AFormat, [_S[AFields[0]]]))
           else ALst.Add(_S[AFields[0]]);
      end;
    end);
  finally
    ALst.EndUpdate;
  end;
end;

{ ── Scalar — terminal ────────────────────────────────────────────────────────}

function TRadQuery.ScalarInt(ADefault: Integer): Integer;
begin
  Open;
  try
    if IsEmpty then Result := ADefault else Result := Fields[0].AsInteger;
  finally
    Close; Free;
  end;
end;

function TRadQuery.ScalarInt64(ADefault: Int64): Int64;
begin
  Open;
  try
    if IsEmpty then Result := ADefault else Result := Fields[0].AsLargeInt;
  finally
    Close; Free;
  end;
end;

function TRadQuery.ScalarStr(const ADefault: string): string;
begin
  Open;
  try
    if IsEmpty then Result := ADefault else Result := Fields[0].AsString;
  finally
    Close; Free;
  end;
end;

function TRadQuery.ScalarFloat(ADefault: Double): Double;
begin
  Open;
  try
    if IsEmpty then Result := ADefault else Result := Fields[0].AsFloat;
  finally
    Close; Free;
  end;
end;

function TRadQuery.ScalarBool(ADefault: Boolean): Boolean;
begin
  Open;
  try
    if IsEmpty then Result := ADefault else Result := Fields[0].AsBoolean;
  finally
    Close; Free;
  end;
end;

function TRadQuery.ScalarVar: Variant;
begin
  Open;
  try
    if IsEmpty then Result := Null else Result := Fields[0].Value;
  finally
    Close; Free;
  end;
end;

{ ── Open / Exec ─────────────────────────────────────────────────────────────}

function TRadQuery.OpenSelf: TRadQuery;
begin
  Open;
  Result := Self;
end;

function TRadQuery.OpenAsync: TRadTask;
var
  LQry : TRadQuery;
  LConn: TUniConnection;
begin
  if TInterlocked.CompareExchange(FAsyncBusy, 1, 0) <> 0 then
    raise EDatabaseError.CreateFmt('%s: OpenAsync zaten çalışıyor.', [Name]);
  try
    if Connection is TRadConnection then
    begin
      if FAsyncSource <> TRadConnection(Connection) then
      begin
        FAsyncSource := TRadConnection(Connection);
        FAsyncSource.FreeNotification(Self);
      end;
    end
    else if (Connection = nil) or (Connection <> FAsyncConnection) or (FAsyncSource = nil) then
      raise EDatabaseError.CreateFmt('%s: OpenAsync bir TRadConnection ister.', [Name]);
    LConn := FAsyncSource.CloneConnection;
  except
    TInterlocked.Exchange(FAsyncBusy, 0);
    raise;
  end;
  // Ana thread'de: kapat, kontrolleri kapat, klona geç. Önceki klon sorgu kapandıktan sonra gider.
  Close;
  DisableControls;
  Connection := LConn;
  FreeAndNil(FAsyncConnection);
  FAsyncConnection := LConn;
  LQry := Self;
  Result := TRadTask.Create(procedure(t: TRadTask) begin
      LConn.Connect;
      LQry.Open;   // kontroller kapalı: bağlı kontrollere bu thread'den bildirim gitmez
    end)
    .OnFinally(procedure(t: TRadTask) begin   // ana thread
      LQry.EnableControls;
      TInterlocked.Exchange(LQry.FAsyncBusy, 0);
    end);
end;

function TRadQuery.ExecAsync: TRadTask;
var
  LSQL   : string;
  LParams: TParams;
  LConn  : TUniConnection;
begin
  // SQL, parametreler ve bağlantı ayarları çağıranın thread'inde kopyalanır; iş kendi oturumunda koşar.
  LSQL := SQL.Text;
  LParams := TParams.Create(nil);
  try
    LParams.Assign(Params);
    LConn := AsCn.CloneConnection;
  except
    LParams.Free;
    raise;
  end;
  Result := TRadTask.Create(procedure(t: TRadTask)
    var
      LQ: TUniQuery;
    begin
      try
        LConn.Connect;
        LQ := TUniQuery.Create(nil);
        try
          LQ.Connection := LConn;
          LQ.SQL.Text := LSQL;
          LQ.Params.Assign(LParams);
          LQ.Execute;
        finally
          LQ.Free;
          LConn.Disconnect;
        end;
      finally
        LConn.Free;
        LParams.Free;
      end;
    end);
end;

{ ── TRadFieldCascade ──────────────────────────────────────────────────────── }

type
  (* Dataset'in bildirimlerini dinleyen ic bag. Ayrim VCL'in kendisinde
     (Data.DB.pas, TDataLink.DataEvent):
       - alan duzenlenince  -> RecordChanged(o alan)          (:10799-10800)
       - gezinme/tazeleme   -> DataSetScrolled -> DataSetChanged
                               -> RecordChanged(nil)          (:10839-10847)
     Parametresiz bir olay (ornegin TcxDBDataBinding.OnDataChange) bu ikisini
     ayirt edemez; bu yuzden duz bir TDataLink. *)
  TRadFieldCascadeLink = class(TDataLink)
  private
    FOwner: TRadFieldCascade;
  protected
    procedure ActiveChanged; override;
    procedure RecordChanged(Field: TField); override;
  end;

procedure TRadFieldCascadeLink.ActiveChanged;
begin
  FOwner.TakeSnapshot;
end;

procedure TRadFieldCascadeLink.RecordChanged(Field: TField);
begin
  if Field = nil then
    FOwner.TakeSnapshot
  else
    FOwner.FieldEdited(Field);
end;

{ Iki deger "ayni" mi - Null/Unassigned birbirine esit, digerleri metin olarak. }
function CascadeSameValue(const A, B: Variant): Boolean;
var
  LBosA, LBosB: Boolean;
begin
  LBosA := VarIsNull(A) or VarIsEmpty(A);
  LBosB := VarIsNull(B) or VarIsEmpty(B);
  if LBosA or LBosB then
    Exit(LBosA and LBosB);
  Result := VarToStr(A) = VarToStr(B);
end;

constructor TRadFieldCascade.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FChains := TStringList.Create;
  TStringList(FChains).OnChange := ChainsChanged;
  FSnapshot := TDictionary<string, Variant>.Create;
  FFills := TRadFieldFills.Create(Self, TRadFieldFillItem);
  FLink := TRadFieldCascadeLink.Create;
  TRadFieldCascadeLink(FLink).FOwner := Self;
end;

destructor TRadFieldCascade.Destroy;
begin
  { Once bag: DataSource'tan cikar, sonra onun kullandigi yapilar. }
  FreeAndNil(FLink);
  FreeAndNil(FFills);
  FreeAndNil(FSnapshot);
  FreeAndNil(FChains);
  inherited Destroy;
end;

procedure TRadFieldCascade.Notification(AComponent: TComponent; Operation: TOperation);
var
  i: Integer;
begin
  inherited Notification(AComponent, Operation);
  if Operation <> opRemove then
    Exit;
  if (FLink <> nil) and (AComponent = FLink.DataSource) then
    FLink.DataSource := nil;
  { A collection item cannot receive notifications; the cascade does it for them. }
  if FFills <> nil then
    for i := 0 to FFills.Count - 1 do
      if FFills[i].FLookupSource = AComponent then
        FFills[i].FLookupSource := nil;
end;

procedure TRadFieldCascade.SetFills(const AValue: TRadFieldFills);
begin
  FFills.Assign(AValue);
end;

function TRadFieldCascade.FieldPairsDataSets(AInstance: TPersistent; const APropName: string;
  out ATarget, ASource: TDataSet): Boolean;
begin
  ATarget := nil;
  ASource := nil;
  Result := AInstance is TRadFieldFillItem;
  if not Result then
    Exit;
  ATarget := FLink.DataSet;
  if TRadFieldFillItem(AInstance).LookupSource <> nil then
    ASource := TRadFieldFillItem(AInstance).LookupSource.DataSet;
end;

function TRadFieldCascade.GetDataSource: TDataSource;
begin
  Result := FLink.DataSource;
end;

procedure TRadFieldCascade.SetDataSource(const AValue: TDataSource);
begin
  if FLink.DataSource = AValue then
    Exit;
  if FLink.DataSource <> nil then
    FLink.DataSource.RemoveFreeNotification(Self);
  FLink.DataSource := AValue;
  if AValue <> nil then
    AValue.FreeNotification(Self);
  TakeSnapshot;
end;

procedure TRadFieldCascade.SetChains(const AValue: TStrings);
begin
  FChains.Assign(AValue);
end;

procedure TRadFieldCascade.ChainsChanged(Sender: TObject);
begin
  TakeSnapshot;
end;

{ System.SysUtils ile NITELENDIRILDI: bu birim mormot.core.base/unicode kullaniyor ve onlarin RawUtf8
  Trim/LowerCase/SameText asiri yuklemeleri RTL'inkileri golgeliyor (W1057). }
procedure TRadFieldCascade.Watch(const AFieldName: string);
var
  LField: TField;
begin
  LField := FLink.DataSet.FindField(System.SysUtils.Trim(AFieldName));
  if LField <> nil then
    FSnapshot.AddOrSetValue(System.SysUtils.LowerCase(LField.FieldName), LField.Value);
end;

procedure TRadFieldCascade.TakeSnapshot;
var
  LLine: string;
  LNames: TArray<string>;
  i: Integer;
begin
  if FSnapshot = nil then
    Exit;
  FSnapshot.Clear;
  if (FLink = nil) or (FLink.DataSet = nil) or not FLink.DataSet.Active then
    Exit;
  for LLine in FChains do
  begin
    LNames := LLine.Split([';'], TStringSplitOptions.ExcludeEmpty);
    { Son alanin altinda silinecek bir sey yok; yalnizca ustler izlenir. }
    for i := 0 to High(LNames) - 1 do
      Watch(LNames[i]);
  end;
  if FFills <> nil then
    for i := 0 to FFills.Count - 1 do
      Watch(FFills[i].KeyField);
end;

procedure TRadFieldCascade.FieldEdited(AField: TField);
var
  LKey: string;
  LNew: Variant;
begin
  { Kendi silme/doldurmamizin dogurdugu bildirimler yeniden islenmez. }
  if FClearing or (csDesigning in ComponentState) or (FLink.DataSet = nil) then
    Exit;
  LKey := System.SysUtils.LowerCase(AField.FieldName);
  if not FSnapshot.ContainsKey(LKey) then
    Exit;                                   { izlenen bir alan degil }
  LNew := AField.Value;
  if CascadeSameValue(FSnapshot[LKey], LNew) then
    Exit;                                   { ayni deger yeniden yazildi }
  FSnapshot[LKey] := LNew;
  FClearing := True;
  try
    ClearChains(AField);
    ApplyFills(AField);
  finally
    FClearing := False;
  end;
end;

procedure TRadFieldCascade.ClearChains(AField: TField);
var
  LLine: string;
  LNames: TArray<string>;
  i, j: Integer;
begin
  for LLine in FChains do
  begin
    LNames := LLine.Split([';'], TStringSplitOptions.ExcludeEmpty);
    for i := 0 to High(LNames) - 1 do
      if System.SysUtils.SameText(System.SysUtils.Trim(LNames[i]), AField.FieldName) then
        for j := i + 1 to High(LNames) do
          WriteFill(LNames[j], Null);
  end;
end;

procedure TRadFieldCascade.ApplyFills(AField: TField);
var
  i: Integer;
begin
  for i := 0 to FFills.Count - 1 do
    if System.SysUtils.SameText(System.SysUtils.Trim(FFills[i].KeyField), AField.FieldName) then
      Fill(FFills[i], AField.Value);
end;

procedure TRadFieldCascade.Fill(AItem: TRadFieldFillItem; const AKey: Variant);
var
  LPairs: TArray<TRadFieldPair>;
  LSources: string;
  LValues: Variant;
  i: Integer;
begin
  LPairs := TRadFieldPairList.Parse(AItem.Fields);
  if (Length(LPairs) = 0) or (AItem.LookupSource = nil) or (AItem.LookupSource.DataSet = nil) or
     not AItem.LookupSource.DataSet.Active then
    Exit;
  LSources := LPairs[0].Source;
  for i := 1 to High(LPairs) do
    LSources := LSources + ';' + LPairs[i].Source;
  LValues := Null;
  { Lookup does not move the lookup cursor, so a combo using the same list is not disturbed. }
  if not (VarIsNull(AKey) or VarIsEmpty(AKey)) then
    LValues := AItem.LookupSource.DataSet.Lookup(AItem.EffectiveLookupKey, AKey, LSources);
  for i := 0 to High(LPairs) do
    if VarIsArray(LValues) then
      WriteFill(LPairs[i].Target, LValues[i])
    else if Length(LPairs) = 1 then
      WriteFill(LPairs[i].Target, LValues)
    else
      WriteFill(LPairs[i].Target, Null);
end;

{ Writes one dependent field (Null clears it); a written field that is itself watched gets its new value
  as the last known one. }
procedure TRadFieldCascade.WriteFill(const ATarget: string; const AValue: Variant);
var
  LField: TField;
  LKey: string;
begin
  LField := FLink.DataSet.FindField(System.SysUtils.Trim(ATarget));
  if LField = nil then
    Exit;
  if VarIsNull(AValue) or VarIsEmpty(AValue) then
  begin
    if not LField.IsNull then
      LField.Clear;
  end
  else
    LField.Value := AValue;
  LKey := System.SysUtils.LowerCase(LField.FieldName);
  if FSnapshot.ContainsKey(LKey) then
    FSnapshot[LKey] := LField.Value;
end;

{ ── TRadFieldPairList ─────────────────────────────────────────────────────── }

class function TRadFieldPairList.ParseOne(const APart: string; out APair: TRadFieldPair): Boolean;
var
  LPos: Integer;
begin
  LPos := Pos('=', APart);
  if LPos > 0 then
  begin
    APair.Target := System.SysUtils.Trim(Copy(APart, 1, LPos - 1));
    APair.Source := System.SysUtils.Trim(Copy(APart, LPos + 1, MaxInt));
  end
  else
  begin
    APair.Target := System.SysUtils.Trim(APart);
    APair.Source := APair.Target;
  end;
  Result := (APair.Target <> '') and (APair.Source <> '');
end;

class function TRadFieldPairList.Parse(const AText: TRadFieldPairs): TArray<TRadFieldPair>;
var
  LPart: string;
  LPair: TRadFieldPair;
begin
  Result := nil;
  for LPart in string(AText).Split([';']) do
    if ParseOne(LPart, LPair) then
      Result := Result + [LPair];
end;

class function TRadFieldPairList.ToText(const APairs: TArray<TRadFieldPair>): TRadFieldPairs;
var
  i: Integer;
  LText: string;
begin
  LText := '';
  for i := 0 to High(APairs) do
  begin
    if i > 0 then
      LText := LText + ';';
    LText := LText + APairs[i].Target;
    if not System.SysUtils.SameText(APairs[i].Target, APairs[i].Source) then
      LText := LText + '=' + APairs[i].Source;
  end;
  Result := TRadFieldPairs(LText);
end;

{ ── TRadFieldFillItem / TRadFieldFills ─────────────────────────────────────── }

procedure TRadFieldFillItem.Assign(Source: TPersistent);
begin
  if Source is TRadFieldFillItem then
  begin
    KeyField := TRadFieldFillItem(Source).KeyField;
    LookupSource := TRadFieldFillItem(Source).LookupSource;
    LookupKey := TRadFieldFillItem(Source).LookupKey;
    Fields := TRadFieldFillItem(Source).Fields;
  end
  else
    inherited Assign(Source);
end;

function TRadFieldFillItem.EffectiveLookupKey: string;
begin
  if System.SysUtils.Trim(FLookupKey) <> '' then
    Result := FLookupKey
  else
    Result := FKeyField;
end;

function TRadFieldFillItem.GetDisplayName: string;
begin
  if FKeyField = '' then
    Result := inherited GetDisplayName
  else
    Result := FKeyField + ' -> ' + string(FFields);
end;

procedure TRadFieldFillItem.SetKeyField(const AValue: string);
begin
  if FKeyField = AValue then
    Exit;
  FKeyField := AValue;
  Changed(False);
end;

procedure TRadFieldFillItem.SetLookupSource(const AValue: TDataSource);
begin
  if FLookupSource = AValue then
    Exit;
  FLookupSource := AValue;
  { The owning cascade receives the notification and clears this reference. }
  if (AValue <> nil) and (Collection <> nil) and (Collection.Owner is TComponent) then
    AValue.FreeNotification(TComponent(Collection.Owner));
end;

function TRadFieldFills.Add: TRadFieldFillItem;
begin
  Result := TRadFieldFillItem(inherited Add);
end;

function TRadFieldFills.GetItem(AIndex: Integer): TRadFieldFillItem;
begin
  Result := TRadFieldFillItem(inherited Items[AIndex]);
end;

procedure TRadFieldFills.Update(Item: TCollectionItem);
begin
  inherited Update(Item);
  { A new or renamed KeyField joins the watched set. }
  if Owner is TRadFieldCascade then
    TRadFieldCascade(Owner).TakeSnapshot;
end;

{ Deprecated names }

function RadFilterToSQL(const AFieldType: TFieldType; AOperation: TRadFilterOp;
                        const AFieldName: string; const v1, v2: Variant): string;
begin
  Result := TRadDbFilter.ToSql(AFieldType, AOperation, AFieldName, v1, v2);
end;

end.

