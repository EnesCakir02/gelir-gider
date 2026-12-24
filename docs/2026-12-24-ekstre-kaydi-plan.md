# Ekstre Kaydı ve Sınıflandırma: Yapım Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Kart ekstresindeki işlemler sınıflanır, Kontrol ekranında gözden geçirilir, Kaydet'e basınca
aya yazılır; ekstre bütünüyle geri alınabilir.

**Architecture:** `EkstreTaslagi` (Cekirdek) okunan ekstreyi var olan kayıtlarla karşılaştırır, seçimleri tutar
ve `uygula` ile `Veri`'ye tek seferde yazar. Ekranlar yalnızca bunu gösterir. Ekstreden gelen kayıt,
`Kayit.kaynak` alanı dolu olan sıradan bir kayıttır.

**Tech Stack:** Swift 5, SwiftUI, iOS 16. Dış kütüphane yok.

**Spec:** `Tasarim.md`, "Ekstre yükleme", "Hesap kuralları", "Sınıflandırma"; "Sıra" 5. adım (kart kısmı).

## Global Constraints

- 0.2 ile yazılmış kayıt dosyası (sürüm 1) kayıpsız açılır; yeni dosya sürüm 2'dir.
- Kaydet'e basılmadan hiçbir şey yazılmaz; yazma ya bütünüyle olur ya hiç.
- Hesap ekstresi (maaş, havale, kart borcu ödemesi uyarısı) bu planda yok: örneği daha gelmedi.

## Kararlar

| Durum | Karar |
|---|---|
| Taksit, tarihi yazmayan faiz | Kesim gününe yazılır; alışveriş tarihi ayrıntıda görünür |
| Kart ödemesi | "Gider sayılmaz" kategorisiyle saklanır, toplama girmez, listede ayrı durur |
| İade | Eksi tutarlı gider; kategorisini azaltır, şeritte eksi dilim çizilmez |
| Yinelenen işlem | Tarih, açıklama, tutar, kart ve taksit sırası aynıysa; ekstrede 2, kayıtta 1 varsa 1 eklenir |
| Elle yazılanla benzer | Tutar aynı ve 3 gün içinde: "Aynı mı?". Aynıysa elle yazılanın kategorisi ve notu geçer; ekstre silinirse elle yazılan geri gelir |
| Cevapsız benzer ya da tutmayan toplam | Kaydet önce sorar |
| Kategori sonradan değişirse | "Hep böyle olsun" ya da "Yalnızca bu kayıt" |
| Ekstreleri silme | Ay ekranındaki "Kart 14 Aralık'a kadar yüklü" satırından açılan listede |

## Review Focus

1. 0.2'den kalan kayıt dosyası: elle yazılanlar aynen durur.
2. Aynı ekstre ikinci kez: hiçbir işlem çoğalmaz, "zaten kayıtlı" denir.
3. Eski tarihli taksitler: hepsi kesim ayına yazılır, eski aylara dağılmaz.
4. İadesi harcamasından büyük kategori ya da yalnızca iade olan ay: şerit ve toplam bozulmaz.
5. Aynı işyerinin farklı şube ve şehir yazımı aynı işyeri sayılır; A101 gibi rakamlı marka kaybolmaz.

---

### Task 1: Çekirdek

**Files:** Create `Cekirdek/{Isyeri,HazirIsyerleri,EkstreTaslagi,Kapsam}.swift`, `Testler/EkstreTestleri.swift`; Modify `Cekirdek/{Veri,AyOzeti,KartEkstresi,Depo}.swift`

**Interfaces:**
- `Isyeri.anahtar(_ aciklama) -> String`; `Siniflandirici.kategori(_ islem, ogrenilen:) -> String?`
- `Kaynak(ekstre, aciklama, isyeri, islemTarihi, taksit, kart, elleKategori)`; `Ekstre(id, kart, baslangic, kesim, donemBorcu, fark, tuttu, yuklendi, birlesen)`
- `EkstreTaslagi(_ ekstre, _ veri)`: `kalemler, zatenKayitli, sec(_ isyeri, _ kategori), cevapla(_ id, ayni:), uygula(&veri, bugun:)`
- `Veri.isyeriniDegistir(_:_:)`, `Veri.ekstreSil(_:)`; `Kapsam.olustur(_ veri, _ ay) -> [Kapsam]`

- [ ] Testler ve kod; GitHub'daki Mac'te yeşil.

### Task 2: Ekranlar

**Files:** Create `Uygulama/{KontrolView,EkstreKaydiFormu,EkstrelerView,KategoriSecici}.swift`; Modify `EkstreView, AyView, KayitlarView, KayitFormu, GelirGiderApp, Ornekler`, `EkranTestleri/KayitAkisi.swift`

- [ ] Kontrol ekranı, ekstre kaydı ayrıntısı, ekstre listesi, Ay ekranı durum satırı.
- [ ] Dokunarak deneme: ekstreyi kaydet, yeniden yükle, kategorisini değiştir, ekstreyi sil.
- [ ] Görüntüler: kontrol (açık, koyu, büyük), aynı mı, ekstreli ay, ayrıntı, ekstreler.
- [ ] Kullanıcı kendi ekstresiyle telefonda dener.
