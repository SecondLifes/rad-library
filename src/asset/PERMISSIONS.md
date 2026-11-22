# Yetki Ağacı — Düzenleme Kuralları

> `permissions.json` üzerinde çalışan insanlar ve yapay zekâ ajanları içindir.
> Her değişiklikten sonra: `python3 validate_permissions.py permissions.json`

## 1. Model

```
permissions.json
├── version      : format sürümü (1)
├── sablon[]     : TASARIM ZAMANI sözlüğü — uygulama okumaz
└── permission[] : çalışma zamanı yetki ağacı — tamamen açık yazılır
      node = { id, name, child?[] }
```

- **Grup** (modül/alt modül): `child` alanı olan düğüm.
- **Eylem** (yaprak): `child` yok. Kullanıcıya verilen asıl yetki budur.
- **Tam yetki anahtarı:** kökten yaprağa id'lerin noktayla birleşimi: `doviz.kur.ekle`, `kasa.gor`.
  Kod (`HasPerm('stok.sil')`) ve veritabanı bu anahtarı kullanır.

### Şablon ne işe yarar
`sablon`, standart eylemlerin **id sözlüğüdür**. Ağaca referans verilmez, açılmaz, kopyalanma kaynağıdır:

- Bir düğüme şablondaki bir eylemin karşılığı ekleniyorsa **şablondaki `id` aynen kullanılır**.
- `name` farklı olabilir (ör. `ekle` → "Yeni Kayıt"), id olamaz.
- Şablonun hepsini eklemek zorunlu değildir; sadece gerekenler eklenir.
- `esanlam` listesindeki id'ler **yasaktır** (`del`, `new`, `edit` …).

## 2. Değişmez kurallar

1. **`id` asla değiştirilmez.** Veritabanındaki rol-yetki kayıtlarının anahtarıdır. Görünen adı değiştirmek için sadece `name` düzenlenir.
2. **id formatı:** `^[a-z][a-z0-9_]*$` — küçük harf ASCII, Türkçe karakter yok, nokta yok.
3. **Şablonda karşılığı olan eylem şablon id'siyle yazılır.** Eylemi eklemeden önce `sablon` içindeki tüm şablonlara bakın; anlamca eşleşen varsa onun id'sini kullanın.
4. **Aynı seviyede id tekrar edemez.**
5. **`permission` ağacında `sablon` alanı kullanılmaz.** Düğüm alanları yalnızca `id`, `name`, `child`.
6. **Üst düzey anahtarlar sabittir:** `version`, `sablon`, `permission`.
7. **Silme göç gerektirir.** Eylem/modül silinirse kullanıcıya açıkça bildirin. Kontrol: `--onceki eski_permissions.json`.
8. **Şablonda olmayan yeni bir standart eylem** (`onayla`, `yazdir` …) birden fazla modülde kullanılacaksa önce uygun şablona (veya yeni şablona) eklenir, sonra ağaca yazılır.

## 3. Nasıl yapılır

### Yeni modül (CRUD)
`crud` şablonuna bakılır, eylemleri aynı id ile açıkça yazılır:
```json
{
    "id": "cari",
    "name": "Cari Hesaplar",
    "child": [
        { "id": "ekle",    "name": "Ekle" },
        { "id": "sil",     "name": "Sil" },
        { "id": "duzenle", "name": "Düzenle" }
    ]
}
```

### Kısmi kullanım + özel eylem
```json
{
    "id": "fatura",
    "name": "Fatura",
    "child": [
        { "id": "gor",    "name": "Görüntüle" },
        { "id": "ekle",   "name": "Yeni Fatura" },
        { "id": "yazdir", "name": "Yazdır" }
    ]
}
```
`ekle` şablondan (ad farklı, id aynı); `gor` ve `yazdir` şablonda yok.

### Alt modül
```json
{
    "id": "doviz",
    "name": "Döviz",
    "child": [
        { "id": "ekle", "name": "Ekle" },
        {
            "id": "kur",
            "name": "Döviz Kurları",
            "child": [
                { "id": "ekle", "name": "Ekle" }
            ]
        }
    ]
}
```

### Yeni şablon
```json
{
    "id": "onay",
    "name": "Onay İşlemleri",
    "child": [
        { "id": "onayla", "name": "Onayla",     "esanlam": ["approve", "onay"] },
        { "id": "iptal",  "name": "Onay İptal", "esanlam": ["cancel", "reject"] }
    ]
}
```
Aynı id iki şablonda geçiyorsa `name` aynı olmalıdır.

## 4. YANLIŞ örnekler

```json
{ "id": "del",  "name": "Sil" }          // 'sil' olmalı (esanlam)
{ "id": "yeni", "name": "Ekle" }         // 'ekle' olmalı (ad şablonla aynı, id farklı)
{ "id": "kasa", "name": "Kasa", "sablon": ["crud"] }   // ağaçta şablon referansı yok
```

## 5. Kontrol listesi

- [ ] `python3 validate_permissions.py permissions.json` hatasız.
- [ ] `--onceki` ile karşılaştırıldı; silinen anahtar yok veya kullanıcıya bildirildi.
- [ ] Şablonda karşılığı olan her eylem şablon id'sini kullanıyor.
