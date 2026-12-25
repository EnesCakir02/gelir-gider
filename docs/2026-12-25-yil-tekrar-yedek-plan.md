# Yıl Ekranı, Tekrarlayan Kayıtlar, Yedek ve Excel: Yapım Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Yılın ay ay ve kategori kategori görünümü; elden ödenen aylık kalemlerin kendiliğinden eklenmesi;
kayıtların yedeklenip geri yüklenmesi ve Excel tablosuna aktarılması (0.4).

**Architecture:** `YilOzeti` on iki `AyOzeti`'nden kurulur, böylece Ay ekranıyla aynı kuralları kullanır. `Tekrar`
sıradaki ayını kendisi tutar; `Veri.tekrarlariEkle` günü gelenleri sıradan `Kayit` olarak yazar. Yedek, kayıt
dosyasının aynısıdır. Excel dosyası (`.xlsx`) elle yazılan sıkıştırmasız bir ZIP'tir. Altta üç sekme olur.

**Tech Stack:** Swift 5, SwiftUI, iOS 16. Dış kütüphane yok.

**Spec:** `Tasarim.md`, "Ekranlar", "Elle ve tekrarlayan kayıt", "Gizlilik ve yedek"; "Sıra" 6. adım.
Görünüm: onaylanan `Yil.dc.html`.

## Global Constraints

- 0.3 ile yazılmış kayıt dosyası (sürüm 2) kayıpsız açılır; yeni dosya sürüm 3'tür.
- Eksik veriyle hesaplanan her toplamın yanında neyin eksik olduğu yazar.
- Yedek ve Excel dosyası yalnızca kullanıcının paylaş penceresinde seçtiği yere gider.

## Kararlar

| Durum | Karar |
|---|---|
| Tekrarı kurma | Elle ekle'deki "Her ay tekrarla" düğmesi ya da Ayarlar. İlk kaydın tarihi seçilir, sonrakiler aynı güne gelir |
| 31'i olmayan ay | Ayın son günü |
| İlk tarih geçmişteyse | Aradaki ayların kayıtları hemen eklenir; form kaç kayıt ekleneceğini önceden yazar |
| Eklenen kaydı silme | Geri gelmez; tekrar sonraki aydan sürer |
| Tekrarı değiştirme ya da silme | Eklenmiş kayıtlar durur |
| Yılda geliri yazılmamış ay | Kalan yerine "gelir yok"; altta hangi aylar olduğu yazar |
| Yıl ortalaması | Yıl gideri, kaydı olan ay sayısına bölünür |
| Kategori silme | Kayıtları "Diğer"e geçer. Nakit, Banka ücretleri ve Diğer silinmez, adı değişebilir |
| Excel | "İşlemler" ve ekrandaki toplamlarla aynı olan "Aylar" sayfası |

## Review Focus

1. 0.3'ten kalan dosya: ekstreler, öğrenilenler ve kayıtlar aynen durur.
2. Uygulama aylarca açılmamışsa: tekrarın bütün ayları bir kez eklenir; ikinci açılışta çoğalmaz.
3. 31'inde tekrarlayan kayıt şubattan sonra 28'ine kaymaz.
4. Yedek diye başka bir dosya seçilirse: telefondaki kayıtlara dokunulmaz.
5. Açıklamada `&`, `<`, emoji ya da görünmez karakter varsa Excel dosyası yine açılır.

---

### Task 1: Çekirdek

**Files:** Create `Cekirdek/{Tekrar,YilOzeti,ExcelTablosu,ZipDosyasi}.swift`, `Testler/YilTestleri.swift`; Modify `Cekirdek/{Veri,VeriDosyasi,Depo,Gun,Kapsam,EkstreTaslagi}.swift`

**Interfaces:**
- `Tekrar(id, tur, tutar, kategori, not, nakit, gun, sirada, bitis, eklenen)`: `siradakiGun, bitti, gunuGelenler(_ bugun) -> [Gun]`, `gunuDegistir(_ gun)`
- `Veri.tekrarlariEkle(_ bugun)`, `Veri.kategoriEkle(_ ad, _ tur)`, `Veri.kategoriSil(_ id)`, `Veri.kategoriAdiVar(_:_:haric:)`; `Kayit.tekrar: UUID?`
- `YilOzeti(_ veri, _ yil)`: `aylar, giderler, gelir, gider, kalan, dolu, ortalamaGider, gelirsizler, dusulenNakit`
- `VeriDosyasi.coz(_ icerik) throws -> Veri`, `VeriDosyasi.kodla(_ veri) throws -> Data`; `ExcelTablosu.olustur(_ veri) -> Data`

- [ ] Testler ve kod; GitHub'daki Mac'te yeşil. Üretilen `.xlsx` ayrıca başka bir okuyucuyla açılır.

### Task 2: Ekranlar

**Files:** Create `Uygulama/{YilView,AyarlarView,TekrarlarView,KategorilerView,IsyerleriView,YedekBolumu}.swift`; Modify `GelirGiderApp, AyView, KayitlarView, KayitFormu, EkstrelerView, Gorunum, Ornekler`, `EkranTestleri/KayitAkisi.swift`

- [ ] Sekmeler, Yıl ekranı, Ayarlar ve alt sayfaları, formda "Her ay tekrarla".
- [ ] Dokunarak deneme: tekrar kur, yılda gör, tekrarı sil, kategori ekle, yedek al, yedekten geri yükle.
- [ ] Görüntüler: yıl (açık, koyu, büyük yazı, gelirsiz), kategoriler, ayarlar, tekrar formu.
- [ ] Kullanıcı telefonda dener.
