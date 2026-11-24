program EdmFaturaGonder;

(* Örnek: TRadEBelge ile EDM test ortamına bir e-Fatura göndermek, baştan sona.
  Akış: ayar -> alıcı sorgusu (PK etiketi) -> fatura kurma -> Validate -> Send -> Status -> Render (PDF).
  Hesap koda yazılmaz: JSON dosyasından okunur, ekrana basılmaz. Dosya ilk parametre; verilmezse
  src\Bilgiler\test.json. Biçim: {"efatura":{"edm":{"username":"..","password":"..","vkn":"..",
  "url":"..","receiver":".."}}}; receiver yoksa fatura hesabın kendi VKN'sine kesilir (test ortamı).
  Derleme ve çalıştırma: build_and_run.bat (test ortamına gerçek istek gönderir). *)

{$APPTYPE CONSOLE}

uses
  System.SysUtils, System.IOUtils, System.JSON, System.TypInfo,
  rad.ebelge in '..\..\component\rad.ebelge.pas';

type
  TOrnek = class
  private
    FHesap: TJSONObject;
    FBelge: TRadEBelge;
    FVkn, FAlici: string;
    function Deger(const AAd: string): string;
    procedure AyarVer(Sender: TObject; const AVkn: string; var ASettings: TEBelgeSettings; var AFound: Boolean);
    function PkEtiketi: string;
    function FaturaKur: TUblInvoice;
    function Gonder(AFatura: TUblInvoice): Boolean;
    procedure DurumSor(const AEttn: string);
    procedure PdfAl(const AEttn: string);
  public
    constructor Create(const AHesapDosyasi: string);
    destructor Destroy; override;
    procedure Calistir;
  end;

constructor TOrnek.Create(const AHesapDosyasi: string);
var
  LKok: TJSONValue;
begin
  inherited Create;
  LKok := TJSONObject.ParseJSONValue(TFile.ReadAllText(AHesapDosyasi, TEncoding.UTF8));
  try
    if (LKok = nil) or not (LKok.FindValue('efatura.edm') is TJSONObject) then
      raise Exception.Create(AHesapDosyasi + ': efatura.edm bulunamadı');
    FHesap := TJSONObject(LKok.FindValue('efatura.edm').Clone);
  finally
    LKok.Free;
  end;
  FVkn := Deger('vkn');
  FAlici := Deger('receiver');
  if FAlici = '' then
    FAlici := FVkn;
  FBelge := TRadEBelge.Create(nil);
  FBelge.ApplicationName := 'rad-library-ornek';
  FBelge.OnGetSettings := AyarVer;
end;

destructor TOrnek.Destroy;
begin
  FBelge.Free;   // oturumu da kapatır
  FHesap.Free;
  inherited;
end;

function TOrnek.Deger(const AAd: string): string;
begin
  Result := FHesap.GetValue<string>(AAd, '');
end;

procedure TOrnek.AyarVer(Sender: TObject; const AVkn: string; var ASettings: TEBelgeSettings;
  var AFound: Boolean);
begin
  // Gerçek uygulamada şirket kaydından okunur; AVkn hangi şirketin ayarı istendiğini söyler.
  ASettings.Provider := 'edm';
  ASettings.UserName := Deger('username');
  ASettings.Password := Deger('password');
  ASettings.Url := Deger('url');
  ASettings.Test := True;
  ASettings.ChannelName := 'rad-library örnek';
  AFound := (ASettings.UserName <> '') and (ASettings.Password <> '');
end;

function TOrnek.PkEtiketi: string;
var
  LKullanici: TEBelgeUserResult;
  LEtiket: TEBelgeAlias;
begin
  // EDM e-Fatura alıcının posta kutusu (PK) etiketini ister; Send sorgulamaz, host verir.
  Result := '';
  LKullanici := FBelge.CheckUser(FVkn, FAlici);
  if not LKullanici.IsSuccess then
    raise Exception.Create('CheckUser: ' + LKullanici.ErrorMsg);
  if not LKullanici.Value.Registered then
    raise Exception.Create(FAlici + ' e-Fatura mükellefi değil: e-Arşiv kesilmeli');
  for LEtiket in LKullanici.Value.Aliases do
    if LEtiket.AliasType = 'PK' then
      Exit(LEtiket.Alias);
end;

function TOrnek.FaturaKur: TUblInvoice;
begin
  Result := TUblInvoice.Create;
  try
    Result.ProfileID := TUblProfile.TemelFatura;
    Result.InvoiceTypeCode := TUblInvoiceType.Satis;
    Result.UUID := TRadEBelge.NewUuid;   // gerçek uygulamada gönderimden ÖNCE kaydedilir
    Result.IssueDate := Date;            // ID boş: numarayı EDM atar
    Result.AccountingSupplierParty.Vkn(FVkn).Name('Örnek Satıcı A.Ş.').TaxOffice('Kadıköy')
      .Address('Moda Cd. 1', 'Kadıköy', 'İstanbul', 'Türkiye');
    Result.AccountingCustomerParty.Vkn(FAlici).Name('Örnek Alıcı Ltd.').TaxOffice('Maltepe')
      .Address('Bağdat Cd. 2', 'Maltepe', 'İstanbul', 'Türkiye');
    Result.AddLine('Danışmanlık hizmeti', 2, 'C62', 500).AddTax(TUblTaxType.Kdv, 20, 'KDV');
    Result.CalculateTotals;
  except
    Result.Free;
    raise;
  end;
end;

function TOrnek.Gonder(AFatura: TUblInvoice): Boolean;
var
  LSecenek: TEBelgeSendOptions;
  LSonuc: TEBelgeSentResult;
begin
  LSecenek := Default(TEBelgeSendOptions);
  LSecenek.ReceiverAlias := PkEtiketi;
  LSonuc := FBelge.Send(FVkn, AFatura, LSecenek);   // önce AFatura.Validate; hata varsa istek gitmez
  Result := LSonuc.IsSuccess;
  if Result then
    Writeln('Gönderildi: ETTN=', AFatura.UUID, ' No=', LSonuc.Value.No)
  else if LSonuc.ErrorCode = TEBelgeErr.Uncertain then
    Writeln('Sonuç belirsiz: YENİDEN GÖNDERMEYİN, aynı ETTN ile Status sorun. ', LSonuc.ErrorMsg)
  else
    Writeln('Gönderilmedi (', LSonuc.ErrorCode, '): ', LSonuc.ErrorMsg);
end;

procedure TOrnek.DurumSor(const AEttn: string);
var
  LDurum: TEBelgeStatusResult;
  LDeneme: Integer;
begin
  for LDeneme := 1 to 3 do
  begin
    LDurum := FBelge.Status(FVkn, ekEFatura, AEttn);
    if not LDurum.IsSuccess then
    begin
      Writeln('Durum alınamadı (', LDurum.ErrorCode, '): ', LDurum.ErrorMsg);
      Exit;
    end;
    Writeln('Durum: ', GetEnumName(TypeInfo(TEBelgeState), Ord(LDurum.Value.State)), ' No=',
      LDurum.Value.No, ' (', LDurum.Value.Code, ')');
    if LDurum.Value.Final then
      Exit;
    Sleep(3000);   // örnek için; gerçek uygulama durumu zamanlayıcıyla, seyrek sorar
  end;
end;

procedure TOrnek.PdfAl(const AEttn: string);
var
  LPdf: TEBelgeBytesResult;
  LDosya: string;
begin
  LPdf := FBelge.Render(FVkn, ekEFatura, AEttn, efPdf);
  if not LPdf.IsSuccess then
  begin
    Writeln('PDF alınamadı (', LPdf.ErrorCode, '): ', LPdf.ErrorMsg);
    Exit;
  end;
  LDosya := TPath.Combine(ExtractFilePath(ParamStr(0)), AEttn + '.pdf');
  TFile.WriteAllBytes(LDosya, LPdf.Value);
  Writeln('PDF: ', LDosya);
end;

procedure TOrnek.Calistir;
var
  LFatura: TUblInvoice;
begin
  LFatura := FaturaKur;
  try
    if Gonder(LFatura) then
    begin
      DurumSor(LFatura.UUID);
      PdfAl(LFatura.UUID);
    end;
  finally
    LFatura.Free;
  end;
end;

var
  LDosya: string;
  LOrnek: TOrnek;
begin
  try
    LDosya := ParamStr(1);
    if LDosya = '' then
      LDosya := TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\..\Bilgiler\test.json');
    LOrnek := TOrnek.Create(LDosya);
    try
      LOrnek.Calistir;
    finally
      LOrnek.Free;
    end;
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
