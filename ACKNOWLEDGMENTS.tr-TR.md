# Teşekkür ve Kaynaklar

RAD Library AI Spec-Kit, **Delphi Library AI Spec-Kit**
(`delphi-library-expert`) projesinin
`b9795465c997ea841a8b319a9931256a7f35bd5c` commit'inden türetilmiş; MIT
lisansı ve üst kaynak atıfları korunmuştur.

UniDAC, DevExpress, TMS, FastReport, JEDI JCL/JVCL ve mORMot2 yalnızca isteğe
bağlı birlikte çalışabilirlik hedefleri olarak anılır. Ticari markalar,
lisanslar ve kaynaklar ilgili sahiplerine aittir; proprietary vendor içeriği
dağıtılmaz.

## Kütüphane kaynak kodu (`src/`)

`src/` altındaki kod, ayrı bir yerde bakımı sürdürülen **Rad Core |
Enterprise Delphi Framework** projesinden aktarılmıştır. Bu kit'in kendi
kuralları — `help.*` unit adlandırması, `TRAD` component prefix'i,
çekirdeğin bağımlılıksız kalıp vendor'ların izole olması ilkesi — aslında
o projenin gerçek, üretimdeki konvansiyonlarından modellenip burada
biçimlendirilmiştir. Çalışan repo'nun sahipliği ve üzerindeki gelecek
değişiklikler bu kit'ten bağımsızdır.

## `src/vendor/` altındaki üçüncü taraf kaynak

- `src/vendor/ArrayHelper.pas` — ArrayHelper 1.3, Copyright (c) 2017 Willi Commer. Dosya başlığında yalnızca
  "Licence GNU" yazıyor; hangi GNU lisansı (GPL mi LGPL mi) doğrulanmadı. `Entegre.Banka` kullandığı için sahibin
  kararıyla (2026-11-23) eklendi; bununla derlenen bir ikiliyi dağıtmadan önce lisansı doğrulayın.

- `src/vendor/restrequest4d/` — RESTRequest4Delphi, Copyright (c) 2018 HashLoad, MIT (lisans aynı klasörde
  `LICENSE`). Varsayılan Delphi istemci yolunun yedi birimi upstream `6f42c43` commit'inden (2026-11-02) değiştirilmeden
  kopyalandı; Indy, Synapse, ICS, NetHTTP ve FPC adaptörleri kopyalanmadı. e-Belge HTTP taşıması kullanır
  (`docs/specs/e-belge/faz4-provider.md` Bölüm 3).
