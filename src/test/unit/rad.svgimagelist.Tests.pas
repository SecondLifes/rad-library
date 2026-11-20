unit rad.svgimagelist.Tests;

{ TRadSvgImageList: SVG sanal listeden dolma, sıra ve ad izleme, akışa görüntü yazmama, AdlariCoz. }

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  SVGIconImageCollection,
  SVGIconVirtualImageList,
  rad.svgimagelist;

type
  [TestFixture]
  TRadSvgImageListTests = class
  private
    FSahip: TComponent;
    FKoleksiyon: TSVGIconImageCollection;
    FSanal: TSVGIconVirtualImageList;
    FListe: TRadSvgImageList;
  public
    [Setup]
    procedure Kur;
    [TearDown]
    procedure Kaldir;
    [Test]
    procedure Kaynaktan_SiraAdVeVektorGelir;
    [Test]
    procedure SanalListeSirasiDegisince_YenidenDolar;
    [Test]
    procedure KoleksiyondaSvgDegisince_YenidenDolar;
    [Test]
    procedure BozukSvg_ListeYarimKalmaz;
    [Test]
    procedure KoleksiyonSirasiDegisince_AyniNumaraAyniIkon;
    [Test]
    procedure SanalListeNumarasiEskiyse_AdlaDogruIkon;
    [Test]
    procedure KaynakSilinince_ListeBosalir;
    [Test]
    procedure Akis_GoruntuVerisiYazilmaz_GeriOkunur;
    [Test]
    procedure AdlariCoz_EyleminNumarasiniAdaGoreDuzeltir;
    [Test]
    procedure AdlariCoz_BilinmeyenAdaDokunmaz;
  end;

implementation

uses
  Winapi.Windows,
  System.SysUtils,
  Vcl.ActnList,
  dxGDIPlusClasses;

/// Listedeki AIndex. SVG'nin metni (rengi bulmak için).
function SvgMetni(AListe: TRadSvgImageList; AIndex: Integer): string;
var
  LResim: TdxSmartImage;
  LAkis: TStringStream;
begin
  LResim := TdxSmartImage.Create;
  LAkis := TStringStream.Create('', TEncoding.UTF8);
  try
    AListe.GetImage(AIndex, LResim);
    LResim.SaveToStream(LAkis);
    Result := LAkis.DataString;
  finally
    LAkis.Free;
    LResim.Free;
  end;
end;

function Kare(const ARenk: string): string;
begin
  Result := '<?xml version="1.0" encoding="UTF-8"?>'#10 +
    '<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">'#10 +
    '<svg xmlns="http://www.w3.org/2000/svg" width="32px" height="32px" viewBox="0 0 32 32">' +
    '<rect width="32" height="32" fill="' + ARenk + '"/></svg>';
end;

procedure TRadSvgImageListTests.Kur;
begin
  FSahip := TComponent.Create(nil);
  FKoleksiyon := TSVGIconImageCollection.Create(FSahip);
  FKoleksiyon.LoadFromString(Kare('#FF0000'), 'kirmizi');
  FKoleksiyon.LoadFromString(Kare('#00FF00'), 'yesil');
  FKoleksiyon.LoadFromString(Kare('#0000FF'), 'mavi');
  FSanal := TSVGIconVirtualImageList.Create(FSahip);
  FSanal.Size := 32;
  FSanal.ImageCollection := FKoleksiyon;
  FSanal.Add('', 0, 2);
  FListe := TRadSvgImageList.Create(FSahip);
  FListe.SetSize(16, 16);
end;

procedure TRadSvgImageListTests.Kaldir;
begin
  FreeAndNil(FSahip);
end;

procedure TRadSvgImageListTests.Kaynaktan_SiraAdVeVektorGelir;
begin
  Assert.AreEqual(3, FSanal.Count, 'test kaynağı üç ikon');
  FListe.Source := FSanal;
  Assert.AreEqual(3, FListe.Count);
  Assert.AreEqual('kirmizi', FListe.GetNameByIndex(0));
  Assert.AreEqual('mavi', FListe.GetNameByIndex(2));
  Assert.AreEqual(1, FListe.GetIndexByName('YESIL'), 'ad büyük/küçük harfe duyarsız');
  Assert.AreEqual(-1, FListe.GetIndexByName('yok'));
  Assert.IsTrue(FListe.IsImageNameAvailable);
  Assert.IsTrue(FListe.IsVectorImage(0), 'SVG olarak eklenir (DOCTYPE satırına rağmen)');
  Assert.IsTrue(FListe.SupportsPalette(0), 'skin paleti uygulanabilir');
  Assert.AreEqual(16, FListe.Width, 'liste kendi boyutunu korur');
end;

procedure TRadSvgImageListTests.SanalListeSirasiDegisince_YenidenDolar;
begin
  FListe.Source := FSanal;
  // Öğe sırası koddan değişince VCL bildirim üretmez (sanal listenin kendi resimleri de yenilenmez): kod sıralamadan
  // sonra Change çağırır. Yüklemede (Loaded) liste her zaman Source'un o anki sırasıyla kurulur.
  FSanal.Images[0].Index := 2;   // kirmizi sona
  FSanal.Change;
  Assert.AreEqual('yesil', FListe.GetNameByIndex(0));
  Assert.AreEqual('kirmizi', FListe.GetNameByIndex(2));
end;

procedure TRadSvgImageListTests.KoleksiyondaSvgDegisince_YenidenDolar;
begin
  FListe.Source := FSanal;
  FKoleksiyon.SVGIconItems[1].SVGText := Kare('#FFFF00');
  Assert.AreEqual(3, FListe.Count);
  Assert.AreEqual('yesil', FListe.GetNameByIndex(1));
  Assert.IsTrue(FListe.IsVectorImage(1));
end;

procedure TRadSvgImageListTests.BozukSvg_ListeYarimKalmaz;
begin
  // SRC-16: ortadaki bir SVG okunamazsa liste yarım kalmamalı; bulunamayan öğe gibi boş yer tutar.
  FListe.Source := FSanal;
  try
    FKoleksiyon.SVGIconItems[1].SVGText := '<svg bozuk';
  except
    on Exception do ;   // koleksiyonun kendisi reddederse metin değişmemiştir; test yine anlamlı
  end;
  FListe.Yenile;
  Assert.AreEqual(3, FListe.Count, 'bütün öğeler yerinde');
  Assert.AreEqual('mavi', FListe.GetNameByIndex(2), 'bozuk öğeden sonrakiler de eklendi');
  Assert.IsTrue(FListe.IsVectorImage(2));
end;

procedure TRadSvgImageListTests.KoleksiyonSirasiDegisince_AyniNumaraAyniIkon;
begin
  FListe.Source := FSanal;
  Assert.Contains(SvgMetni(FListe, 0), '#FF0000');
  // Sanal listeye dokunulmaz, koleksiyonun sırası değişir: 0 numara hâlâ kırmızı olmalı.
  FKoleksiyon.SVGIconItems[0].Index := 2;
  Assert.AreEqual('kirmizi', FListe.GetNameByIndex(0));
  Assert.Contains(SvgMetni(FListe, 0), '#FF0000');
  Assert.Contains(SvgMetni(FListe, 2), '#0000FF');
end;

procedure TRadSvgImageListTests.SanalListeNumarasiEskiyse_AdlaDogruIkon;
begin
  FListe.Source := FSanal;
  // Yüklemede olduğu gibi: koleksiyonun sırası değişmiş, sanal liste henüz onarılmamış (bildirim EndUpdate'te gider),
  // öğenin kayıtlı numarası eski (0), adı doğru (kirmizi).
  FKoleksiyon.SVGIconItems.BeginUpdate;
  try
    FKoleksiyon.SVGIconItems[0].Index := 2;
    Assert.AreEqual(0, FSanal.Images[0].CollectionIndex, 'sanal liste henüz eski numarada');
    FListe.Yenile;
    Assert.Contains(SvgMetni(FListe, 0), '#FF0000', 'kirmizi adıyla bulunur, 0 numaradaki yeşil değil');
  finally
    FKoleksiyon.SVGIconItems.EndUpdate;
  end;
  Assert.Contains(SvgMetni(FListe, 0), '#FF0000');
end;

procedure TRadSvgImageListTests.KaynakSilinince_ListeBosalir;
begin
  FListe.Source := FSanal;
  FreeAndNil(FSanal);
  Assert.IsNull(FListe.Source);
  Assert.AreEqual(0, FListe.Count);
  Assert.IsFalse(FListe.IsImageNameAvailable);
end;

procedure TRadSvgImageListTests.Akis_GoruntuVerisiYazilmaz_GeriOkunur;
var
  LIkili, LMetin: TMemoryStream;
  LYazi: string;
  LGeri: TRadSvgImageList;
begin
  FListe.Name := 'Liste';
  FListe.Source := FSanal;
  FListe.DesignInfo := MakeLong(24, 200);
  LIkili := TMemoryStream.Create;
  LMetin := TMemoryStream.Create;
  try
    LIkili.WriteComponent(FListe);
    LIkili.Position := 0;
    ObjectBinaryToText(LIkili, LMetin);
    SetString(LYazi, PAnsiChar(LMetin.Memory), LMetin.Size);
    Assert.IsFalse(LYazi.Contains('ImageInfo'), 'SVG ikinci kez yazılmaz');
    Assert.IsFalse(LYazi.Contains('Bitmap'), 'raster kopya yazılmaz');
    Assert.IsTrue(LYazi.Contains('Left = 24'), 'tasarımcı konumu korunur');
    Assert.IsTrue(LYazi.Contains('Top = 200'));
    LIkili.Position := 0;
    LGeri := TRadSvgImageList.Create(nil);
    try
      LIkili.ReadComponent(LGeri);
      Assert.AreEqual(0, LGeri.Count, 'kaynak dışarıda: görüntüsüz okunur, hata vermez');
      Assert.AreEqual(Integer(MakeLong(24, 200)), Integer(LGeri.DesignInfo));
    finally
      LGeri.Free;
    end;
  finally
    LMetin.Free;
    LIkili.Free;
  end;
end;

procedure TRadSvgImageListTests.AdlariCoz_EyleminNumarasiniAdaGoreDuzeltir;
var
  LListe: TActionList;
  LEylem: TAction;
begin
  FListe.Source := FSanal;
  LListe := TActionList.Create(FSahip);
  LEylem := TAction.Create(FSahip);
  LEylem.ActionList := LListe;
  // DFM yüklemesi gibi: ad ve eski numara liste bağlanmadan gelir, liste sonradan bağlanır.
  LEylem.ImageName := 'mavi';
  LEylem.ImageIndex := 0;
  LListe.Images := FListe;
  Assert.AreEqual(0, LEylem.ImageIndex, 'VCL listeyi bağlarken adı çözmez');
  TRadSvgImageList.AdlariCoz(FSahip);
  Assert.AreEqual(2, LEylem.ImageIndex);
  Assert.AreEqual('mavi', LEylem.ImageName);
end;

procedure TRadSvgImageListTests.AdlariCoz_BilinmeyenAdaDokunmaz;
var
  LListe: TActionList;
  LEylem: TAction;
begin
  FListe.Source := FSanal;
  LListe := TActionList.Create(FSahip);
  LEylem := TAction.Create(FSahip);
  LEylem.ActionList := LListe;
  LEylem.ImageName := 'silinmis';
  LEylem.ImageIndex := 1;
  LListe.Images := FListe;
  TRadSvgImageList.AdlariCoz(FSahip);
  Assert.AreEqual(1, LEylem.ImageIndex, 'bulunamayan ad numarayı -1 yapmaz');
end;

initialization
  TDUnitX.RegisterTestFixture(TRadSvgImageListTests);

end.
