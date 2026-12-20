unit rad.dev.numara;

(* Telefon, IBAN ve VKN/TCKN için metin editörü öğesi. Odak dışındayken değer rad.numara ile biçimli gösterilir
   (+90 555 557 55 95, TR33 0006 ...); düzenlerken ve kayıtta saklanan değer olduğu gibi kalır. Saklanan biçime
   çevirmeyi ve doğrulamayı editör yapmaz, kaydeden modül yapar (rad.numara). Kullanım: repository'ye
   TRadNumaraRepositoryItem koyup Properties.Tur'u seçin, editör ya da kolon RepositoryItem ile bağlanır. *)

interface

uses
  System.Classes, cxEdit, cxTextEdit;

type
  /// <summary>Gösterim biçimi. Yeni değer yalnız sona eklenir (DFM adla saklar, sıra korunur).</summary>
  TRadNumaraTuru = (ntTelefon, ntIban, ntVergiNo);

  TRadNumaraEditProperties = class(TcxTextEditProperties)
  private
    FTur: TRadNumaraTuru;
    procedure SetTur(const AValue: TRadNumaraTuru);
  protected
    procedure DoAssign(AProperties: TcxCustomEditProperties); override;
    procedure DoPrepareDisplayValue(const AEditValue: TcxEditValue; var ADisplayValue: TcxEditValue;
      AEditFocused: Boolean); override;
  public
    /// <summary>Saklanan değerin gösterimi (odak dışında görünen metin).</summary>
    class function Bicimle(ATur: TRadNumaraTuru; const ADeger: string): string; static;
  published
    property Tur: TRadNumaraTuru read FTur write SetTur default ntTelefon;
  end;

  TRadNumaraRepositoryItem = class(TcxEditRepositoryItem)
  private
    function GetProperties: TRadNumaraEditProperties;
    procedure SetProperties(AValue: TRadNumaraEditProperties);
  public
    class function GetEditPropertiesClass: TcxCustomEditPropertiesClass; override;
  published
    property Properties: TRadNumaraEditProperties read GetProperties write SetProperties;
  end;

implementation

uses
  System.Variants, rad.numara;

{ TRadNumaraEditProperties }

class function TRadNumaraEditProperties.Bicimle(ATur: TRadNumaraTuru; const ADeger: string): string;
begin
  case ATur of
    ntTelefon: Result := TRadTelefon.Bicimle(ADeger);
    ntIban: Result := TRadIban.Bicimle(ADeger);
  else
    Result := ADeger;   // VKN/TCKN gruplanmaz; öğe uzunluk ve hizalama için ortak kalır
  end;
end;

procedure TRadNumaraEditProperties.DoAssign(AProperties: TcxCustomEditProperties);
begin
  inherited DoAssign(AProperties);
  if AProperties is TRadNumaraEditProperties then
    FTur := TRadNumaraEditProperties(AProperties).Tur;
end;

procedure TRadNumaraEditProperties.DoPrepareDisplayValue(const AEditValue: TcxEditValue;
  var ADisplayValue: TcxEditValue; AEditFocused: Boolean);
begin
  if AEditFocused or VarIsNull(AEditValue) or not VarIsStr(AEditValue) then
    inherited DoPrepareDisplayValue(AEditValue, ADisplayValue, AEditFocused)
  else
    ADisplayValue := Bicimle(FTur, VarToStr(AEditValue));
end;

procedure TRadNumaraEditProperties.SetTur(const AValue: TRadNumaraTuru);
begin
  if FTur = AValue then
    Exit;
  FTur := AValue;
  Changed;
end;

{ TRadNumaraRepositoryItem }

class function TRadNumaraRepositoryItem.GetEditPropertiesClass: TcxCustomEditPropertiesClass;
begin
  Result := TRadNumaraEditProperties;
end;

function TRadNumaraRepositoryItem.GetProperties: TRadNumaraEditProperties;
begin
  Result := inherited Properties as TRadNumaraEditProperties;
end;

procedure TRadNumaraRepositoryItem.SetProperties(AValue: TRadNumaraEditProperties);
begin
  inherited Properties := AValue;
end;

initialization
  GetRegisteredEditProperties.Register(TRadNumaraEditProperties, 'Rad Numara|Telefon, IBAN, VKN: biçimli gösterim');
  RegisterClasses([TRadNumaraRepositoryItem]);

finalization
  GetRegisteredEditProperties.Unregister(TRadNumaraEditProperties);

end.
