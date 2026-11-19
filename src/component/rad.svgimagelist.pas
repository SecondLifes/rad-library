unit rad.svgimagelist;

(* TRadSvgImageList: bir TSVGIconVirtualImageList'ten (Source) dolan TcxImageList. DevExpress bileşenleri SVG'yi
   ölçekli ve skin paletiyle yalnız TcxImageList'ten çizer (cxGraphics TdxImageDrawer, cxButtons SVGOptions); sıra
   ve adlar SVG sanal listede yönetilir, bu liste onları aynı sırayla SVG TdxSmartImage olarak kopyalar.
   Kullanım: Source'u bağla; DevExpress bileşenlerini bu listeye bağla. Formda AdlariCoz(Self) eylem, menü ve resim
   numaralarını ImageName'den yeniden hesaplar (ayrıntı: docs/kullanim-kilavuzu.md "TRadSvgImageList"). *)

interface

uses
  System.Classes,
  System.UITypes,
  Vcl.ImgList,
  cxGraphics,
  SVGIconVirtualImageList;

type
  /// <summary>Source sanal listesinin SVG'lerini aynı sırayla tutan TcxImageList. Adlar her öğenin
  /// Keywords'ünde durur; GetIndexByName onlarla çalışır.</summary>
  TRadSvgImageList = class(TcxImageList)
  private
    FSource: TSVGIconVirtualImageList;
    FSourceLink: TChangeLink;
    FParmakIzi: Integer;
    procedure SetSource(const AValue: TSVGIconVirtualImageList);
    procedure SourceChanged(Sender: TObject);
    function ParmakIzi: Integer;
    function KoleksiyonIndeksi(AItem: Integer): Integer;
    procedure YazSol(AWriter: TWriter);
    procedure YazUst(AWriter: TWriter);
    procedure YazSurum(AWriter: TWriter);
  protected
    procedure DefineProperties(Filer: TFiler); override;
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Listeyi Source'tan yeniden kurar (Source yoksa boşaltır).</summary>
    procedure Yenile;
    function IsImageNameAvailable: Boolean; override;
    function GetIndexByName(const AName: TImageName): System.UITypes.TImageIndex; override;
    function GetNameByIndex(AIndex: System.UITypes.TImageIndex): TImageName; override;
    /// <summary>AOwner'ın eylem, menü öğesi ve SVG resimlerinin ImageIndex'ini ImageName'den yeniden hesaplar.
    /// Form DFM'den yüklenirken eylemler kayıtlı numarayı kullanır (liste başka modüldeyse bağ yüklemeden sonra
    /// kurulur ve VCL adı yeniden çözmez); sıra değişince doğru ikon için formun DoCreate'inde çağrılır.
    /// Adı olmayan ya da listede bulunmayan öğeye dokunmaz.</summary>
    class procedure AdlariCoz(AOwner: TComponent); static;
  published
    property Source: TSVGIconVirtualImageList read FSource write SetSource;
  end;

implementation

uses
  System.SysUtils,
  System.Hash,
  Vcl.ActnList,
  Vcl.Menus,
  dxGDIPlusClasses,
  dxSmartImage,
  dxSVGImage,          // SVG kodeki ancak bu birim bağlanınca kayıtlı olur (TdxSmartImage SVG okuyamaz)
  SVGIconImage,
  SVGIconImageCollection;

const
  // TcxCustomImageList.DXILVersion (cxImageList.pas, sınıf içi sabit; dışarıdan görünmüyor).
  CDXILVersion = 1;

{ TRadSvgImageList }

constructor TRadSvgImageList.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FSourceLink := TChangeLink.Create;
  FSourceLink.OnChange := SourceChanged;
end;

destructor TRadSvgImageList.Destroy;
begin
  Source := nil;
  FSourceLink.Free;
  inherited Destroy;
end;

procedure TRadSvgImageList.SetSource(const AValue: TSVGIconVirtualImageList);
begin
  if FSource = AValue then
    Exit;
  if FSource <> nil then
  begin
    FSource.UnRegisterChanges(FSourceLink);
    FSource.RemoveFreeNotification(Self);
  end;
  FSource := AValue;
  if FSource <> nil then
  begin
    FSource.RegisterChanges(FSourceLink);
    FSource.FreeNotification(Self);
  end;
  if not (csLoading in ComponentState) then
    Yenile;
end;

procedure TRadSvgImageList.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FSource) then
  begin
    FSource := nil;
    if not (csDestroying in ComponentState) then
      Yenile;
  end;
end;

procedure TRadSvgImageList.Loaded;
begin
  inherited Loaded;
  Yenile;
end;

procedure TRadSvgImageList.SourceChanged(Sender: TObject);
begin
  // Sanal liste boyut ya da renk değişince de bildirir; içerik aynıysa yeniden kurmaya gerek yok.
  if not (csLoading in ComponentState) and (ParmakIzi <> FParmakIzi) then
    Yenile;
end;

/// Sanal listenin AItem. öğesinin koleksiyondaki yeri. Önce koleksiyon adıyla aranır: koleksiyonun sırası değişince
/// kayıtlı CollectionIndex eski kalabilir (VCL onu ancak sanal liste kendini yenilerken onarır). Ad koleksiyonda
/// yoksa -1 (boş resim; başka bir ikonu göstermekten iyidir). Adı olmayan öğe kayıtlı numarayı kullanır.
function TRadSvgImageList.KoleksiyonIndeksi(AItem: Integer): Integer;
var
  LKoleksiyon: TSVGIconImageCollection;
begin
  LKoleksiyon := TSVGIconImageCollection(FSource.ImageCollection);
  if FSource.Images[AItem].CollectionName <> '' then
    Result := LKoleksiyon.GetIndexByName(FSource.Images[AItem].CollectionName)
  else
    Result := FSource.Images[AItem].CollectionIndex;
  if (Result < 0) or (Result >= LKoleksiyon.SVGIconItems.Count) then
    Result := -1;
end;

/// Kaynağın sırası, adları ve SVG metinleri; biri değişince farklı olur.
function TRadSvgImageList.ParmakIzi: Integer;
var
  LKoleksiyon: TSVGIconImageCollection;
  LMetin: TStringBuilder;
  I, LIdx: Integer;
begin
  if (FSource = nil) or not (FSource.ImageCollection is TSVGIconImageCollection) then
    Exit(0);
  LKoleksiyon := TSVGIconImageCollection(FSource.ImageCollection);
  LMetin := TStringBuilder.Create;
  try
    for I := 0 to FSource.Images.Count - 1 do
    begin
      LIdx := KoleksiyonIndeksi(I);
      LMetin.Append(FSource.Images[I].Name).Append('|');
      if LIdx >= 0 then
        LMetin.Append(LKoleksiyon.SVGIconItems[LIdx].SVGText);
      LMetin.Append(#0);
    end;
    Result := THashBobJenkins.GetHashValue(LMetin.ToString);
  finally
    LMetin.Free;
  end;
end;

procedure TRadSvgImageList.Yenile;
var
  LKoleksiyon: TSVGIconImageCollection;
  LSvg: TdxSmartImage;
  LAkis: TStringStream;
  I, LIdx: Integer;
begin
  BeginUpdate;
  try
    Clear;
    if (FSource <> nil) and (FSource.ImageCollection is TSVGIconImageCollection) then
    begin
      LKoleksiyon := TSVGIconImageCollection(FSource.ImageCollection);
      for I := 0 to FSource.Images.Count - 1 do
      begin
        LIdx := KoleksiyonIndeksi(I);
        LSvg := TdxSmartImage.Create;
        try
          // Sıra kaymasın: bulunamayan öğe boş resim olarak eklenir.
          if LIdx >= 0 then
          begin
            LAkis := TStringStream.Create(LKoleksiyon.SVGIconItems[LIdx].SVGText, TEncoding.UTF8);
            try
              LSvg.LoadFromStream(LAkis);
            finally
              LAkis.Free;
            end;
          end;
          Add(LSvg, FSource.Images[I].Name);
        finally
          LSvg.Free;
        end;
      end;
    end;
    FParmakIzi := ParmakIzi;
  finally
    EndUpdate;
  end;
end;

function TRadSvgImageList.IsImageNameAvailable: Boolean;
begin
  Result := FSource <> nil;
end;

function TRadSvgImageList.GetIndexByName(const AName: TImageName): System.UITypes.TImageIndex;
var
  I: Integer;
begin
  if AName <> '' then
    for I := 0 to Count - 1 do
      if SameText(GetKeywords(I), AName) then
        Exit(I);
  Result := -1;
end;

function TRadSvgImageList.GetNameByIndex(AIndex: System.UITypes.TImageIndex): TImageName;
begin
  if (AIndex >= 0) and (AIndex < Count) then
    Result := GetKeywords(AIndex)
  else
    Result := '';
end;

procedure TRadSvgImageList.DefineProperties(Filer: TFiler);
begin
  // Görüntüler Source'tan gelir: yazarken ImageInfo ve raster kopya yazılmaz (DFM'de SVG'nin ikinci kopyası olmasın).
  // Yalnız tasarımcı konumu ve biçim sürümü yazılır; okuma TcxImageList'e bırakılır.
  if (Filer is TWriter) and (FSource <> nil) then
  begin
    Filer.DefineProperty('Left', nil, YazSol, LongRec(DesignInfo).Lo <> 0);
    Filer.DefineProperty('Top', nil, YazUst, LongRec(DesignInfo).Hi <> 0);
    Filer.DefineProperty('FormatVersion', nil, YazSurum, True);
  end
  else
    inherited DefineProperties(Filer);
end;

procedure TRadSvgImageList.YazSol(AWriter: TWriter);
begin
  AWriter.WriteInteger(SmallInt(LongRec(DesignInfo).Lo));
end;

procedure TRadSvgImageList.YazUst(AWriter: TWriter);
begin
  AWriter.WriteInteger(SmallInt(LongRec(DesignInfo).Hi));
end;

procedure TRadSvgImageList.YazSurum(AWriter: TWriter);
begin
  AWriter.WriteInteger(CDXILVersion);
end;

class procedure TRadSvgImageList.AdlariCoz(AOwner: TComponent);

  function Bul(AListe: TCustomImageList; const AAd: TImageName): Integer;
  begin
    Result := -1;
    if (AListe <> nil) and (AAd <> '') and AListe.IsImageNameAvailable then
      Result := AListe.GetIndexByName(AAd);
  end;

var
  I, LIdx: Integer;
  C: TComponent;
begin
  if AOwner = nil then
    Exit;
  for I := 0 to AOwner.ComponentCount - 1 do
  begin
    C := AOwner.Components[I];
    if C is TCustomAction then
    begin
      LIdx := Bul(TCustomAction(C).Images, TCustomAction(C).ImageName);
      if (LIdx >= 0) and (LIdx <> TCustomAction(C).ImageIndex) then
        TCustomAction(C).ImageIndex := LIdx;
    end
    else if C is TMenuItem then
    begin
      // Eyleme bağlı öğe numarayı eylemden alır.
      if TMenuItem(C).Action = nil then
      begin
        LIdx := Bul(TMenuItem(C).GetImageList, TMenuItem(C).ImageName);
        if (LIdx >= 0) and (LIdx <> TMenuItem(C).ImageIndex) then
          TMenuItem(C).ImageIndex := LIdx;
      end;
    end
    else if C is TSVGIconImage then
    begin
      LIdx := Bul(TSVGIconImage(C).ImageList, TSVGIconImage(C).ImageName);
      if (LIdx >= 0) and (LIdx <> TSVGIconImage(C).ImageIndex) then
        TSVGIconImage(C).ImageIndex := LIdx;
    end;
  end;
end;

end.
