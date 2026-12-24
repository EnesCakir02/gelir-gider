# Ay Ekranı, Elle Kayıt ve Saklama: Yapım Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Elle yazılan gelir ve giderler telefonda saklanır; Ay ekranı kalanı, şeridi ve kategori
dağılımını gösterir; kayıtlar düzeltilip silinebilir.

**Architecture:** `Cekirdek/` ekrandan bağımsız: `Veri` (kayıt ve kategoriler), `VeriDosyasi` (tek JSON,
bölünmeden yazma), `AyOzeti` (hesap), `TutarGirisi` (yazarken biçimleme). `Depo` tek
veri kaynağıdır; dosyaya yazamadığı değişikliği ekranda da göstermez.

**Tech Stack:** Swift 5, SwiftUI, iOS 16. Dış kütüphane yok; yazı tipi SF'nin geniş kesimi
(örnekteki Archivo yerine, dosya eklememek için).

**Spec:** `Tasarim.md`, "Ekranlar", "Elle ve tekrarlayan kayıt", "Gizlilik ve yedek"; "Sıra" 4. adım.

## Global Constraints

- Tutarlar kuruş, tam sayı. Ağ yok. Dosya iCloud yedeğine girmez, telefon kilitliyken şifreli durur.
- Emin olunmayan toplam doğruymuş gibi gösterilmez: gelir yazılmamış ayda "kaldı" denmez.
- Bu sürüm ekstreyi kaydetmez (5. adım); düğme ve ekran bunu söyler. Yıl ve Ayarlar sekmeleri
  içerikleri yapılınca eklenir, boş sekme gösterilmez.

## Kararlar

| Durum | Ekran |
|---|---|
| Gelir ve gider var | "16.600 TL kaldı", şeritte harcamalar ve safran kalan |
| Gider gelirden çok | "−2.400 TL", şeridin gelirden taşan kısmı kiremit |
| Yalnızca gider | "28.400 TL harcandı", "Bu ay için gelir yazılmadı." |
| Yalnızca gelir | "45.000 TL kaldı", şerit bütünüyle safran |
| Boş ay | Boş şerit ve ne yapılacağı |
| 5'ten çok kategori | Şeritte ilk 4'ü ve "Diğerleri"; listede hepsi |
| Gelirleri düzeltmek | Listenin sonunda "Gelir" satırı (örnekte yoktu, eklendi) |

## Review Focus

1. Kayıt dosyası bozuk ya da okunamıyor: boş veriyle üstüne yazılmaz, kullanıcıya söylenir.
2. Yazma başarısız: kayıt ekranda "kaydedildi" gibi görünmez.
3. Tutarda nokta ve virgül: "1.234,56", "12,5", İngilizce tuş takımındaki "." doğru okunur.
4. Geçmiş ayda "Elle ekle": tarih o aydan başlar, kaydedince o ay gösterilir.
5. Çok büyük yazı ve uzun kategori adı: tutarlar kesilmez.

---

### Task 1: Veri, saklama, hesap

**Files:** Create `Cekirdek/{Gun,Veri,VeriDosyasi,AyOzeti,TutarGirisi}.swift`; Modify `Cekirdek/KartEkstresi.swift` (Gun taşınır), `Testler/main.swift`

**Interfaces:**
- `Ay(yil:ay:)`, `.onceki`, `.sonraki`, `.gunSayisi`, `Ay(Gun)`; `Gun` JSON'da "2026-12-23"
- `Kayit(id, tur: .gelir/.gider, tutar, kategori, tarih, not, nakit)`, `Veri(surum, kategoriler, kayitlar)`
- `VeriDosyasi(klasor:)`: `oku() throws -> Veri?`, `yaz(_:) throws`, `kenaraAl() throws`; `VeriHatasi.bozuk, .yeniSurum`
- `AyOzeti(veri, ay)`: `gelir, gider, kalan, kategoriler: [Pay]`, `dilimler: [Dilim]`
- `TutarGirisi.degistir(_ metin:, _ aralik:, _ ek:) -> (metin, imlec)`, `.kurus(_:) -> Int?`, `.metin(_:)`

- [x] Kalan testler, sonra kod; GitHub'daki Mac'te yeşil.

### Task 2: Ekranlar

**Files:** Create `Uygulama/{Gorunum,AyView,Serit,KayitFormu,TutarKutusu,KayitlarView,Ornekler}.swift`, `Cekirdek/Depo.swift`, `EkranTestleri/KayitAkisi.swift`; Rename `DenemeView.swift` → `EkstreView.swift`

- [x] Ay ekranı, form (ekle, düzenle, sil), kategori kayıtları, okunamayan dosya ekranı.
- [x] Görüntüler: dolu, aşım, gelirsiz, boş, form, kategori; açık, koyu, büyük yazı.
- [x] Kullanıcı telefonda dener (24 Aralık 2026: elle kayıt tutuyor).
