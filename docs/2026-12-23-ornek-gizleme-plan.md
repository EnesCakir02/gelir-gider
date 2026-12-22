# Örnek Ekstre Gizleme Aracı: Yapım Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Kullanıcının Akbank kart ve hesap PDF'inden, kişisel bilgi içermeyen ama sayfa düzenini
gösteren iki metin dosyası üretmek.

**Architecture:** `pdftotext -layout` yazıyı doğrudan belleğe verir, gizlenmemiş metin diske
yazılmaz. Gizleme izin listesiyle çalışır: listede olmayan her harf X/x, her rakam 9 olur.

**Tech Stack:** Windows PowerShell 5.1, Git ile gelen `pdftotext` 4.06. Kurulum yok.

**Spec:** `Tasarim.md`, "Örnek ekstre" ve "Sıra" 1. adım.

Sonraki adımların (okuyucu denemesi ve ötesi) planı bu aracın çıktısı görüldükten sonra yazılır;
sütun sırası, taksit yazımı ve eksi işareti ancak o zaman bilinir.

## Global Constraints

- Yalnızca listedeki genel sözcükler kalır; diğer harfler X, bütün rakamlar 9 olur.
- Aracı kullanıcı çalıştırır, şifreyi kullanıcı girer. Şifre ekrana ve dosyaya yazılmaz.
- Claude PDF'i hiç açmaz; `ornek/` içini kullanıcı onaylamadan okumaz.
- `ornek/` ve `*.pdf` git'e girmez.
- Dosyalar UTF-8 BOM ile yazılır (PowerShell 5.1 Türkçe harfleri böyle okur).
- Harf dönüşümü her yerde `tr-TR` ile yapılır (bilgisayarın dili en-US).

## Review Focus

1. Kişi adı ay adıyla aynı ("EYLÜL KAYA"): ad gizlenir, "14 Eylül 2026"daki ay kalır.
2. Büyük İ/I karışıklığı ("KESİM", "KESIM", "Kesim"): üçü de tanınır.
3. Birleşik harfler ("ﬁ", ayrı yazılmış nokta): açıkta harf kalmaz.
4. Yazısı olmayan (resim) PDF: boş dosya değil, açıklama çıkar.
5. Akbank PDF'i harfleri EBCDIC 1026 koduyla verir (kullanıcının ilk denemesinde çıktı): çözülür, sonra gizlenir. Sonradan: kodlar 1026 değil 500 sayfasına uyuyor; satır ve sütunları konumuyla okuyan `araclar/PdfOkuyucu.cs` eklendi, araç önce onu dener.
6. Şifreli PDF, yanlış şifre, boşluklu ve Türkçe harfli yol: yeniden sorulur, araç çökmez.

---

### Task 1: Gizleme kuralı

**Files:** Create `araclar/Gizleme.psm1`, `araclar/testler.ps1`, `.gitignore`

**Interfaces:** Produces `ConvertTo-GizliMetin([string]$Metin) -> [string]`,
`Get-AcikSozcuk([string]$GizliMetin) -> [string[]]` (açık kalan farklı sözcükler, sıralı)

- [x] **Step 1: Kalan testleri yaz** (`testler.ps1`, `Test-Esit ad çıkan beklenen`)

| Girdi | Beklenen |
|---|---|
| `Dönem Borcu 11.849,90 TL` | `Dönem Borcu 99.999,99 TL` |
| `SAYIN EYLÜL KAYA` | `SAYIN XXXXX XXXX` |
| `14 Eylül 2026`, `EYLÜL 2026` | `99 Eylül 9999`, `EYLÜL 9999` |
| `HESAP KESİM TARİHİ`, `HESAP KESIM TARIHI` | aynen kalır |
| `5400 12** **** 3456` | `9999 99** **** 9999` |
| `MIGROS Kadıköy 3/6 taksit` | `XXXXXX Xxxxxxx 9/9 taksit` |
| `Oﬁs ali@ornek.com` | `Xxxx xxx@xxxxx.xxx` |
| `I` + ayrı nokta + `REM` | açıkta harf kalmaz |

- [x] **Step 2: Çalıştır:** `powershell -File araclar/testler.ps1`; beklenen: modül yok hatası
- [x] **Step 3: Modülü yaz.** Önce `Normalize(FormKC)`, sonra `[\p{L}\p{M}]+` parçaları listeyle
  karşılaştırılır, `\p{N}` 9 olur. Ay adları yalnızca yanında rakam varsa kalır.
- [x] **Step 4: Testler geçer**
- [x] **Step 5: Commit**

### Task 2: PDF'ten okuma ve kullanıcı akışı

**Files:** Create `araclar/gizle.ps1`, `Gizle.cmd`; Modify `araclar/Gizleme.psm1`, `araclar/testler.ps1`

**Interfaces:** Consumes Task 1. Produces
`Read-PdfMetni([string]$Yol, [string]$Sifre) -> @{Durum; Metin}`;
Durum: `Tamam`, `SifreGerek`, `YaziYok`, `Acilmadi`

- [x] **Step 1: Uydurma PDF'ler:** Edge ile HTML'den kart ve hesap ekstresi, yazısız bir PDF,
  testte üretilen şifreli bir PDF. Hepsi geçici klasörde, yolda boşluk ve `ı`, `ş`, `ğ` var.
- [x] **Step 2: Kalan testler:** dört durumun her biri; kart PDF'inde gizli çıktıda uydurma ad,
  kart numarası ve işyeri adı bulunmaz, `Hesap Kesim Tarihi` bulunur
- [x] **Step 3: `Read-PdfMetni`'yi yaz** (`-layout -enc UTF-8`, çıktı `-`, süreç çıktısı UTF-8)
- [x] **Step 4: `gizle.ps1`:** önce kart, sonra hesap PDF'i için dosya seçme penceresi; şifre
  gerekirse gizli sorulur (3 deneme); `ornek/kart.txt`, `ornek/hesap.txt` yazılır; açık kalan
  sözcükler listelenir; dosyalar Not Defteri'nde açılır. Vazgeçilen dosya atlanır.
- [x] **Step 5: `Gizle.cmd`** çift tıklamayla başlatır
- [x] **Step 6: Testler geçer, uçtan uca uydurma PDF ile denenir**
- [x] **Step 7: Commit**, kullanıcıya ver ve dur
