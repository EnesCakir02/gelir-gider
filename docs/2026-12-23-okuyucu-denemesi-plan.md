# Okuyucu Denemesi: Yapım Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Telefonda gerçek kart ekstresini açıp işlemleri, işlem sayısını ve toplam kontrolünü
gösteren küçük uygulama. Hiçbir şey kaydetmez.

**Architecture:** `CGPDFScanner` ham kodları konumlarıyla verir, `HarfCozucu` ayrı yazı tipindeki
Türkçe harfleri bulur, `KartEkstresi` satırlardan işlemleri çıkarır. Üçü de `Cekirdek/` içinde,
ekrandan ayrı; Mac'te `swiftc` ile derlenip uydurma PDF üzerinde denenir. Kurallar, gerçek
ekstrede toplamı tutturan `araclar/PdfOkuyucu.cs` ile aynıdır.

**Tech Stack:** Swift 5, SwiftUI, CoreGraphics, iOS 16; XcodeGen, GitHub Actions (macOS).

**Spec:** `Tasarim.md`, "Ekstre yükleme" ve "Sıra" 2. adım.

Hesap ekstresi bu planda yok: örneği henüz görülmedi. Uygulama kart ekstresi olmayan PDF'te bunu yazar.

## Global Constraints

- Tutarlar kuruş, tam sayı. PDF ve şifre saklanmaz, ağ kullanılmaz.
- Depoya yalnızca uydurma PDF girer (`Testler/uydurma/`), `ornek/` ve öbür PDF'ler girmez.
- Emin olunmayan toplam "tutuyor" diye gösterilmez.

## Gerçek ekstreden çıkan düzen

- Başlık satırı: `İşlem Tarihi | Dönem İçi İşlemler | Borç Tutarı (TL) | Kalan Borç / Taksit`; tablo
  `Genel Toplam` ile biter. En sağda Chip-para sütunu var, para sayılmaz.
- Tarih `gg/aa/yyyy`, tutar `1,234.56`, ödeme ve iade sonunda `(-)`, kalan borç `850.00x3`.
- Taksit: `İŞYERİ (12,500.00 TL) 3/9.taksit`. Kart başlığı: `**** **** **** 1234 AD SOYAD Harcamaları`.
- "Önceki Dönem Hesap Özeti Bakiyesi" işlem değildir; tutarı 1,6 punto aşağıda, ayrı satır gibi durur.
- Önceki bakiye + işlemler = Genel Toplam = Dönem Borcu.

## Review Focus

1. Tarihi olmayan ama tutarı olan satır (faiz, ücret): atlanmaz, hesap kesim gününe yazılır.
2. Tablo ikinci sayfada sürüyorsa: işlemler eksiksiz, sayfa altı yazıları işlem değil.
3. Aynı gün aynı yerden iki eşit harcama: ikisi de kalır.
4. Şifreli PDF: şifre sorulur; yanlış şifrede yeniden sorulur.
5. Kart ekstresi olmayan ya da bozuk PDF: çökmez, neyi bulamadığını yazar.

---

### Task 1: Uydurma ekstre

**Files:** Modify `araclar/ornek-pdf.ps1`; Create `araclar/uydurma.ps1`, `Testler/uydurma/{kart,sifreli,baska}.pdf`

- [x] `OrnekPdf.Ekstre` geçerli dizinli (xref) ve çok sayfalı PDF yazar; `pdftotext` uyarısız açar.
- [x] Uydurma kart ekstresi yukarıdaki düzenin ve Review Focus 1-3'ün hepsini içerir.
- [x] C# okuyucu aynı PDF'te toplamı tutturur (`testler.ps1`).

### Task 2: Swift okuyucu

**Files:** Create `Cekirdek/{PdfHarfleri,HarfCozucu,Sozcukler,KartEkstresi}.swift`, `Testler/main.swift`

**Interfaces:**
- `PdfHarfleri.oku(_ veri: Data, sifre: String?) throws -> [Harf]`; hatalar `PdfHatasi.sifreGerek, .acilmadi, .yaziYok`
- `HarfCozucu().coz(_ harfler: inout [Harf])`, `satirlar(_ harfler: [Harf]) -> [Satir]`
- `KartEkstresi.oku(_ satirlar: [Satir]) throws -> KartEkstresi` (`EkstreHatasi.kartDegil(eksik:)`)
- `KartEkstresi`: `donemBorcu, genelToplam, oncekiBakiye: Int`, `kesim: Gun`, `islemler: [Islem]`, `tutuyor: Bool`, `fark: Int`

- [x] Testler: işlem sayısı, toplam, taksit, iade, tarihsiz satır, iki sayfa, Türkçe harfler, şifre, başka PDF.

### Task 3: Deneme ekranı ve derleme

**Files:** Create `Uygulama/{GelirGiderApp,DenemeView}.swift`, `project.yml`, `.github/workflows/{ipa,ekranlar}.yml`

- [x] Ekstre seç ya da paylaş menüsünden aç, şifre sor, sonucu ve işlemleri göster, hatayı yaz.
- [x] Gizli `gelir-gider` deposu; testler ve IPA yeşil; açık, koyu ve büyük yazılı görüntüler incelenir.
- [x] Kullanıcı kendi ekstresiyle dener (23 Aralık 2026: toplam tuttu).
