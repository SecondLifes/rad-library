unit Rad.Ide.TopluKaydet;

// Kullanım: IDE'de Tools > "Listedeki birimleri IDE ile kaydet". Liste, etkin projenin depo kökünde
// analysis\ide-kaydet.txt (satır başına bir birim yolu, "+" yalnız bağlam, "#" yorum); rapor yanında .rapor.txt.

interface

procedure Register;

implementation

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.IOUtils, System.Generics.Collections,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ActnList, Vcl.Menus,
  ToolsAPI;

const
  ListeDosyasi = 'analysis\ide-kaydet.txt';
  RaporDosyasi = 'analysis\ide-kaydet.rapor.txt';
  BaglamOneki = '+';
  YorumOneki = '#';
  AraclarMenusu = 'ToolsMenu';
  KomutBasligi = 'Listedeki birimleri IDE ile kaydet';

type
  /// <summary>Listedeki bir birim ve komut boyunca durumu.</summary>
  TBirim = class
  public
    Satir: string;
    Yol: string;
    Baglam: Boolean;
    Acikti: Boolean;
    Modul: IOTAModule;
    Atla: string;
    Sonuc: string;
    OncekiDfm: TBytes;
    OncekiPas: TBytes;
    function DfmYolu: string;
  end;

  /// <summary>Bir iş sürerken açılan modal pencereleri (yükleme hatası, uyarı) yakalar.</summary>
  TPencereIzci = class
  private
    class var FEtkin: TPencereIzci;
    class var FKanca: HHOOK;
    FGorulen: TList<HWND>;
    FMetinler: TStringList;
    class function CbtKanca(ACode: Integer; AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall; static;
    procedure PencereGoruldu(AHandle: HWND);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Baslat;
    function Bitir: string;
  end;

  TTopluKaydet = class
  private
    FKok: string;
    FBirimler: TObjectList<TBirim>;
    FIzci: TPencereIzci;
    procedure ListeOku;
    procedure PencereliCalistir(ABirim: TBirim; const AIs: TProc);
    procedure Hazirla(ABirim: TBirim);
    procedure AcikOlaniHazirla(ABirim: TBirim);
    function TasarimciyiGoster(ABirim: TBirim): IOTAFormEditor;
    procedure Kaydet(ABirim: TBirim);
    procedure Kapat(ABirim: TBirim);
    procedure GeriYukle(ABirim: TBirim);
    function RaporSatiri(ABirim: TBirim): string;
    procedure RaporYaz;
  public
    constructor Create(const AKok: string);
    destructor Destroy; override;
    procedure Calistir;
    class function KokBul: string; static;
  end;

  /// <summary>Tools menüsündeki komut; paket yüklenince kurulur, kaldırılınca silinir.</summary>
  TKomut = class(TComponent)
  private
    class var FKomut: TKomut;
    FEylem: TAction;
    FMenu: TMenuItem;
    procedure EylemCalistir(Sender: TObject);
  public
    class procedure Kur; static;
    class procedure Kaldir; static;
  end;

  TKontrolErisim = class(TControl);

  ERadIdeKaydet = class(Exception);

{ Yardımcılar }

function ModulServis: IOTAModuleServices;
begin
  Result := BorlandIDEServices as IOTAModuleServices;
end;

function FormEditoru(const AModul: IOTAModule): IOTAFormEditor;
var
  I: Integer;
begin
  for I := 0 to AModul.ModuleFileCount - 1 do
    if Supports(AModul.ModuleFileEditors[I], IOTAFormEditor, Result) then
      Exit;
  Result := nil;
end;

function DegisikMi(const AModul: IOTAModule): Boolean;
var
  I: Integer;
begin
  for I := 0 to AModul.ModuleFileCount - 1 do
    if AModul.ModuleFileEditors[I].Modified then
      Exit(True);
  Result := False;
end;

function OkuVarsa(const AYol: string): TBytes;
begin
  if FileExists(AYol) then
    Result := TFile.ReadAllBytes(AYol)
  else
    Result := nil;
end;

function Degisti(const AOnceki: TBytes; const AYol: string): Boolean;
var
  LSimdi: TBytes;
begin
  LSimdi := OkuVarsa(AYol);
  Result := (Length(LSimdi) <> Length(AOnceki)) or
    ((Length(LSimdi) > 0) and not CompareMem(@LSimdi[0], @AOnceki[0], Length(LSimdi)));
end;

function DegisimMetni(const AOnceki: TBytes; const AYol: string): string;
const
  Metin: array[Boolean] of string = ('aynı', 'değişti');
begin
  Result := Metin[Degisti(AOnceki, AYol)];
end;

function PencereBasligi(AHandle: HWND): string;
var
  LMetin: array[0..1023] of Char;
begin
  SetString(Result, LMetin, GetWindowText(AHandle, LMetin, Length(LMetin)));
end;

function CocukMetni(AHandle: HWND; AListe: LPARAM): BOOL; stdcall;
var
  LMetin: array[0..1023] of Char;
begin
  if GetWindowText(AHandle, LMetin, Length(LMetin)) > 0 then
    TStrings(AListe).Add(LMetin);
  Result := True;
end;

procedure VclMetni(AKontrol: TWinControl; AHedef: TStrings);
var
  I: Integer;
  LCocuk: TControl;
begin
  for I := 0 to AKontrol.ControlCount - 1 do
  begin
    LCocuk := AKontrol.Controls[I];
    if LCocuk is TCustomMemo then
      AHedef.Add(TCustomMemo(LCocuk).Lines.Text)
    else if (LCocuk is TCustomLabel) or (LCocuk is TCustomStaticText) then
      AHedef.Add(TKontrolErisim(LCocuk).Caption)
    else if LCocuk is TWinControl then
      VclMetni(TWinControl(LCocuk), AHedef);
  end;
end;

{ TBirim }

function TBirim.DfmYolu: string;
begin
  Result := ChangeFileExt(Yol, '.dfm');
end;

{ TPencereIzci }

constructor TPencereIzci.Create;
begin
  inherited Create;
  FGorulen := TList<HWND>.Create;
  FMetinler := TStringList.Create;
end;

destructor TPencereIzci.Destroy;
begin
  Bitir;
  FMetinler.Free;
  FGorulen.Free;
  inherited;
end;

procedure TPencereIzci.Baslat;
begin
  FGorulen.Clear;
  FMetinler.Clear;
  FEtkin := Self;
  FKanca := SetWindowsHookEx(WH_CBT, @TPencereIzci.CbtKanca, 0, GetCurrentThreadId);
end;

function TPencereIzci.Bitir: string;
begin
  if FKanca <> 0 then
    UnhookWindowsHookEx(FKanca);
  FKanca := 0;
  FEtkin := nil;
  Result := Trim(StringReplace(FMetinler.Text, sLineBreak, ' | ', [rfReplaceAll]));
end;

class function TPencereIzci.CbtKanca(ACode: Integer; AWParam: WPARAM; ALParam: LPARAM): LRESULT;
begin
  if (ACode = HCBT_ACTIVATE) and (FEtkin <> nil) then
    FEtkin.PencereGoruldu(HWND(AWParam));
  Result := CallNextHookEx(FKanca, ACode, AWParam, ALParam);
end;

procedure TPencereIzci.PencereGoruldu(AHandle: HWND);
var
  LKontrol: TWinControl;
  LSinif: array[0..255] of Char;
  LMetin: TStringList;
begin
  if FGorulen.Contains(AHandle) then
    Exit;
  LKontrol := FindControl(AHandle);
  GetClassName(AHandle, LSinif, Length(LSinif));
  // Modal VCL formu (IDE'nin hata kutusu) ya da Windows iletişim kutusu; tasarımcı ve ana pencere sayılmaz.
  if not (((LKontrol is TCustomForm) and (fsModal in TCustomForm(LKontrol).FormState)) or
          ((LKontrol = nil) and (string(LSinif) = '#32770'))) then
    Exit;
  FGorulen.Add(AHandle);
  LMetin := TStringList.Create;
  try
    if LKontrol <> nil then
      VclMetni(LKontrol, LMetin)
    else
      EnumChildWindows(AHandle, @CocukMetni, LPARAM(LMetin));
    FMetinler.Add(Format('[%s] %s', [PencereBasligi(AHandle), Trim(LMetin.Text)]));
  finally
    LMetin.Free;
  end;
end;

{ TTopluKaydet }

constructor TTopluKaydet.Create(const AKok: string);
begin
  inherited Create;
  FKok := AKok;
  FBirimler := TObjectList<TBirim>.Create;
  FIzci := TPencereIzci.Create;
end;

destructor TTopluKaydet.Destroy;
begin
  FIzci.Free;
  FBirimler.Free;
  inherited;
end;

class function TTopluKaydet.KokBul: string;
var
  LProje: IOTAProject;
  LUst: string;
begin
  LProje := GetActiveProject;
  if LProje = nil then
    raise ERadIdeKaydet.Create('Etkin proje yok: önce depodaki bir projeyi açın.');
  Result := ExtractFileDir(LProje.FileName);
  while not (DirectoryExists(TPath.Combine(Result, '.git')) or FileExists(TPath.Combine(Result, '.git'))) do
  begin
    LUst := ExtractFileDir(Result);
    if SameText(LUst, Result) then
      raise ERadIdeKaydet.CreateFmt('%s için git deposu kökü bulunamadı.', [LProje.FileName]);
    Result := LUst;
  end;
end;

procedure TTopluKaydet.ListeOku;
var
  LSatir, LYol: string;
  LBirim: TBirim;
begin
  for LSatir in TFile.ReadAllLines(TPath.Combine(FKok, ListeDosyasi), TEncoding.UTF8) do
  begin
    LYol := Trim(LSatir);
    if (LYol = '') or LYol.StartsWith(YorumOneki) then
      Continue;
    LBirim := TBirim.Create;
    FBirimler.Add(LBirim);
    LBirim.Satir := LYol;
    LBirim.Baglam := LYol.StartsWith(BaglamOneki);
    if LBirim.Baglam then
      LYol := Trim(LYol.Substring(Length(BaglamOneki)));
    LYol := StringReplace(LYol, '/', '\', [rfReplaceAll]);
    LBirim.Yol := ChangeFileExt(TPath.GetFullPath(TPath.Combine(FKok, LYol)), '.pas');
  end;
end;

procedure TTopluKaydet.PencereliCalistir(ABirim: TBirim; const AIs: TProc);
var
  LPencere: string;
begin
  FIzci.Baslat;
  try
    try
      AIs();
    except
      on E: Exception do
        ABirim.Atla := Format('hata (%s): %s', [E.ClassName, E.Message]);
    end;
  finally
    LPencere := FIzci.Bitir;
  end;
  if LPencere <> '' then
    ABirim.Atla := 'pencere çıktı, kaydedilmedi: ' + LPencere;
end;

procedure TTopluKaydet.Hazirla(ABirim: TBirim);
begin
  if not FileExists(ABirim.Yol) then
  begin
    ABirim.Atla := 'dosya yok';
    Exit;
  end;
  ABirim.Modul := ModulServis.FindModule(ABirim.Yol);
  ABirim.Acikti := ABirim.Modul <> nil;
  ABirim.OncekiDfm := OkuVarsa(ABirim.DfmYolu);
  ABirim.OncekiPas := OkuVarsa(ABirim.Yol);
  if ABirim.Acikti then
    AcikOlaniHazirla(ABirim)
  else
    PencereliCalistir(ABirim,
      procedure
      begin
        ABirim.Modul := ModulServis.OpenModule(ABirim.Yol);
      end);
  if (ABirim.Modul = nil) and (ABirim.Atla = '') then
    ABirim.Atla := 'IDE birimi açamadı';
end;

procedure TTopluKaydet.AcikOlaniHazirla(ABirim: TBirim);
begin
  // Kaydedilmemiş değişiklik sahibindir: dokunulmaz, kaydedilmez.
  if DegisikMi(ABirim.Modul) then
  begin
    ABirim.Atla := 'IDE''de açık ve kaydedilmemiş değişikliği var';
    Exit;
  end;
  // Açık ama değişmemiş birimin tamponu eski olabilir: diskte değiştiyse yeniden yüklenir.
  PencereliCalistir(ABirim,
    procedure
    begin
      ABirim.Modul.Refresh(False);
    end);
end;

function TTopluKaydet.TasarimciyiGoster(ABirim: TBirim): IOTAFormEditor;
var
  LForm: IOTAFormEditor;
begin
  LForm := FormEditoru(ABirim.Modul);
  if (LForm = nil) and FileExists(ABirim.DfmYolu) then
    ABirim.Atla := 'form tasarımcısı yüklenmedi'
  else if LForm <> nil then
    // Tasarımcı formu gösterilince kurar; kurarken çıkan hata da kaydı durdurur. Bekleyen mesajlar
    // işlenmezse layout kontrolleri yerleşimini bitirmeden kaydedilir ve öğe konumları elle kayıttan ayrılır.
    PencereliCalistir(ABirim,
      procedure
      begin
        LForm.Show;
        Application.ProcessMessages;
      end);
  Result := LForm;
end;

procedure TTopluKaydet.Kaydet(ABirim: TBirim);
var
  LForm: IOTAFormEditor;
begin
  LForm := TasarimciyiGoster(ABirim);
  if ABirim.Atla <> '' then
    Exit;
  // IDE değişmemiş birimi yazmaz: tasarımcıyı değişmiş saydırınca formu kendi biçimiyle yeniden yazar.
  if LForm <> nil then
    LForm.MarkModified
  else
    ABirim.Modul.MarkModified;
  PencereliCalistir(ABirim,
    procedure
    begin
      if not ABirim.Modul.Save(False, True) then
        ABirim.Atla := 'IDE kaydetmedi (Save False döndü)';
    end);
  if ABirim.Atla = '' then
    ABirim.Sonuc := Format('dfm %s, pas %s',
      [DegisimMetni(ABirim.OncekiDfm, ABirim.DfmYolu), DegisimMetni(ABirim.OncekiPas, ABirim.Yol)]);
end;

procedure TTopluKaydet.Kapat(ABirim: TBirim);
begin
  if ABirim.Acikti or (ABirim.Modul = nil) then
    Exit;
  // Atlanan birim zorla kapanır: yüklenirken yoksayılan bir hatanın bozduğu tampon diske gitmez.
  if not ABirim.Modul.CloseModule(ABirim.Atla <> '') then
    ABirim.Sonuc := Trim(ABirim.Sonuc + ' (kapatılamadı, IDE''de açık kaldı)');
  ABirim.Modul := nil;
  if ABirim.Atla = '' then
    Exit;
  GeriYukle(ABirim);
  // Projedeki birimin tamponu kapanınca da IDE'de kalabilir; sonraki "kaydet" onu diske yazar.
  if ModulServis.FindModule(ABirim.Yol) <> nil then
    ABirim.Atla := ABirim.Atla + ' (UYARI: IDE birimi kapatmadı; Kaydet/Save All demeden IDE''de kapatın)';
end;

procedure TTopluKaydet.GeriYukle(ABirim: TBirim);
begin
  // IDE yüklerken birimi kendisi yazabilir (eksik uses birimini eklerken görüldü, 2026-12-20).
  // Kaydedilmeyen birim komuttan önceki hâliyle kalır.
  if Degisti(ABirim.OncekiPas, ABirim.Yol) then
  begin
    TFile.WriteAllBytes(ABirim.Yol, ABirim.OncekiPas);
    ABirim.Atla := ABirim.Atla + ' (IDE .pas''ı yazmıştı, önceki hâline döndürüldü)';
  end;
  if (ABirim.OncekiDfm <> nil) and Degisti(ABirim.OncekiDfm, ABirim.DfmYolu) then
  begin
    TFile.WriteAllBytes(ABirim.DfmYolu, ABirim.OncekiDfm);
    ABirim.Atla := ABirim.Atla + ' (IDE .dfm''i yazmıştı, önceki hâline döndürüldü)';
  end;
end;

function TTopluKaydet.RaporSatiri(ABirim: TBirim): string;
begin
  if ABirim.Atla <> '' then
    Result := Format('ATLANDI    %s: %s', [ABirim.Satir, ABirim.Atla])
  else if ABirim.Baglam then
    Result := Format('BAĞLAM     %s', [ABirim.Satir])
  else
    Result := Format('KAYDEDİLDİ %s: %s', [ABirim.Satir, ABirim.Sonuc]);
  if ABirim.Acikti then
    Result := Result + ' [önceden açıktı]';
end;

procedure TTopluKaydet.RaporYaz;
var
  LRapor: TStringList;
  LBirim: TBirim;
  LMesaj: IOTAMessageServices;
  LSatir: string;
begin
  LMesaj := BorlandIDEServices as IOTAMessageServices;
  LRapor := TStringList.Create;
  try
    LRapor.Add(Format('IDE toplu kaydetme %s, kök %s', [FormatDateTime('yyyy-mm-dd hh:nn:ss', Now), FKok]));
    for LBirim in FBirimler do
      LRapor.Add(RaporSatiri(LBirim));
    TFile.WriteAllText(TPath.Combine(FKok, RaporDosyasi), LRapor.Text, TEncoding.UTF8);
    for LSatir in LRapor do
      LMesaj.AddTitleMessage(LSatir);
    LMesaj.ShowMessageView(nil);
  finally
    LRapor.Free;
  end;
end;

procedure TTopluKaydet.Calistir;
var
  LBirim: TBirim;
  I: Integer;
begin
  ListeOku;
  // Önce hepsi açılır: md.erp gibi bağlam birimleri açıkken formlar arası bağlar kayıtta korunur.
  for LBirim in FBirimler do
    Hazirla(LBirim);
  try
    for LBirim in FBirimler do
      if (not LBirim.Baglam) and (LBirim.Atla = '') then
        Kaydet(LBirim);
  finally
    for I := FBirimler.Count - 1 downto 0 do
      Kapat(FBirimler[I]);
    RaporYaz;
  end;
end;

{ TKomut }

class procedure TKomut.Kur;
var
  LServis: INTAServices;
begin
  FKomut := TKomut.Create(nil);
  FKomut.FEylem := TAction.Create(FKomut);
  FKomut.FEylem.Caption := KomutBasligi;
  FKomut.FEylem.OnExecute := FKomut.EylemCalistir;
  FKomut.FMenu := TMenuItem.Create(nil);
  FKomut.FMenu.Action := FKomut.FEylem;
  LServis := BorlandIDEServices as INTAServices;
  // İlk alt öğe olarak: IDE açılışta Tools'un sonundaki kullanıcı araçlarını yeniden kurar, sona eklenen öğe silinir.
  LServis.AddActionMenu(AraclarMenusu, FKomut.FEylem, FKomut.FMenu, False, True);
end;

class procedure TKomut.Kaldir;
begin
  if FKomut = nil then
    Exit;
  FKomut.FMenu.Free;
  FreeAndNil(FKomut);
end;

procedure TKomut.EylemCalistir(Sender: TObject);
var
  LIs: TTopluKaydet;
begin
  LIs := TTopluKaydet.Create(TTopluKaydet.KokBul);
  try
    LIs.Calistir;
  finally
    LIs.Free;
  end;
end;

procedure Register;
begin
  TKomut.Kur;
end;

initialization

finalization
  TKomut.Kaldir;

end.
