# Gelir Gider: tasarım

23 Aralık 2026. Durum: tasarım ve ekran görünümü 23 Aralık 2026'da onaylandı.

"Benim kararım" yazan yerleri Claude seçti. Uymayanı söyle, değiştirelim.

## Amaç

Akbank kart ve hesap ekstresini (PDF) iPhone'a yükleyince harcamalar kendiliğinden
sınıflansın; ay ay ve yıl yıl ne kazandığın, neye harcadığın ve ne kaldığı görünsün.

**Başarı ölçüsü:** Ay sonunda iki PDF'i yükleyip birkaç dakikada o ayın doğru tablosunu görmek.

**En kötü sonuç:** Yanlış toplamı doğruymuş gibi göstermek. Uygulama emin olmadığı yerde
sorar, eksik veriyle hesapladığı yerde bunu yazar.

**Kapsam dışı:** banka hesabına bağlanma, başka bankalar, döviz hesapları, bütçe sınırı ve
uyarısı, birden çok kişi, Android ve Windows sürümü.

## Yapım yolları

| Yol | Sonuç |
|---|---|
| **iPhone uygulaması** | **Senin seçimin.** Ekstre ve nakit harcama telefonda elinin altında, veri telefonda kalır. Sideloadly ile kurulur. |
| Windows uygulaması | Büyük ekran rahat, ama dışarıda yanında olmaz. |
| Web sayfası | Her yerde açılır, ama iki cihazda aynı veri için banka kayıtlarının internette durması gerekir. |

## Ekranlar

Altta üç sekme: **Ay**, **Yıl**, **Ayarlar**. Rakamlar örnektir.

```
 ‹      Aralık 2026      ›
 Kalan          16.600 TL
 Gelir 45.000  Gider 28.400

 Kart 14 Aralık'a kadar yüklü
 Hesap 20 Aralık'a kadar yüklü

 Kira       ██████████ 15.000
 Market     █████       7.200
 Faturalar  ██          3.100
 Ulaşım     ██          3.100

 [ Ekstre yükle ]  [ Elle ekle ]
```

- **Ay:** Kalan, gelir, gider ve kategori dağılımı. Kategoriye dokununca o ayın işlemleri
  açılır. Listenin sonundaki "Gelir" satırı gelir kayıtlarını açar. Gelir yazılmamış ayda "kaldı" denmez. Verinin hangi güne kadar yüklü olduğu hep yazar, çünkü kart ekstresi ay sonunda
  değil hesap kesim gününde biter.
- **Yıl:** 12 ayın gelir ve gideri yan yana, yıl toplamı, aylık ortalama, kategorilerin yıl
  toplamı. Ortalama yalnızca verisi olan aylara bölünür. Geliri yazılmamış ya da ekstresi eksik aylar altta yazar.
- **Ayarlar:** Kategoriler, öğrenilen işyerleri, tekrarlayan kayıtlar, yüklenen ekstreler,
  yedek.

## Ekstre yükleme

1. PDF, paylaş menüsünden uygulamaya gönderilir ya da uygulamada **Ekstre yükle** ile seçilir.
2. PDF şifreliyse uygulama şifreyi sorar. Şifre saklanmaz.
3. Uygulama kart mı hesap mı olduğunu kendisi anlar ve işlemleri okur.
4. **Kontrol ekranı** açılır; **Kaydet**'e basana kadar hiçbir şey kaydedilmez:

```
 Aralık kart ekstresi   47 işlem
 Toplam ekstreyle tutuyor

 41 işlem sınıflandı
 6 işlemi sen seç
   ABC TİC. LTD.   450 TL  [Seç]
 [ 47 işlemi kaydet ]
```

- **Toplam kontrolü:** Kartta işlemler dönem borcuyla, hesapta bakiyeyle karşılaştırılır.
  Tutmazsa fark gösterilir. Yine de kaydedebilirsin; ekstre "toplam tutmadı" diye işaretli kalır.
- **Seçmediklerin** "Sınıflandırılmadı" altında toplama girer, sonra seçebilirsin.
- **Birden çok kart ve hesap** olabilir; son dört hanesiyle ayrılır, toplamlar birleşir.
- **Geri alma:** Yüklenen bir ekstre, bütün işlemleriyle birlikte silinebilir.
- **Okunamayan PDF:** Uygulama neyi bulamadığını yazar, hiçbir şey kaydetmez.

## Elle ve tekrarlayan kayıt

- **Elle kayıt:** Gelir ya da gider, tutar, kategori, tarih; not isteğe bağlı. Giderde "Nakit
  ödedim" açık gelir, başka bankadan ödediysen kapatırsın. Kayıtlar düzeltilip silinebilir.
- **Tekrarlayan kayıt:** Ekstrede görünmeyen aylık kalemler içindir (elden ödenen kira gibi).
  Ayın gününü ve istersen bitiş ayını seçersin, günü gelince eklenir. Akbank'tan geçen maaş ve
  faturalar zaten hesap ekstresinden gelir, onları buraya yazmak gerekmez.
  Kısa aylarda 31'indeki kayıt ayın son gününe yazılır. Tekrarı değiştirmek eklenmiş kayıtları değiştirmez.

## Hesap kuralları

| Durum | Kural |
|---|---|
| Normal harcama | Yapıldığı günün ayına yazılır. |
| Taksit | Her taksit, bulunduğu ekstrenin hesap kesim ayına yazılır. Ekstre ilk alışveriş tarihini gösterse bile taksitler aynı aya yığılmaz. |
| Kart borcu ödemesi | Gider sayılmaz. O dönemin kart ekstresi yüklü değilse Ay ekranı bunu yazar. |
| İade | Gelir değildir, kendi kategorisinin giderini azaltır. |
| Faiz, ücret, vergi | "Banka ücretleri" kategorisine girer. |
| Kendi hesapların arası aktarım | Ne gelir ne gider sayılır. Karşı tarafı bir kez "kendi hesabım" diye işaretlersin. |
| Kişiye giden ya da gelen para | İlk seferinde sorulur, o kişi için hatırlanır. |
| Nakit çekim | "Nakit" gideri sayılır. Elle yazdığın nakit harcama o ayki çekimden düşülür, iki kez sayılmaz; çekimi aşan kısım ayrıca eklenir. *Benim kararım.* |
| Yurt dışı harcaması | Ekstredeki TL karşılığı alınır. |
| Chip-para | Para sayılmaz, okunmaz. |
| Aynı ekstre, çakışan tarihler | Daha önce kaydedilen işlem yeniden eklenmez. Aynı gün aynı yerden iki eşit harcama varsa ikisi de kalır. |
| Elle ya da tekrarlayan kayıt ekstrede de çıkarsa | Tutar aynı, tarih 3 gün içindeyse "aynı kayıt mı?" diye sorulur. Evet dersen ekstredeki kalır, notun ona geçer. *Benim kararım.* |

## Sınıflandırma

Sırayla bakılır: **senin önceki seçimin**, sonra uygulamadaki **hazır işyeri listesi**
(Migros markete, Shell ulaşıma gibi), ikisi de yoksa **sana sorulur**. İşyeri adından şube
numarası ve şehir gibi değişen kısımlar atılır; böylece aynı marketin başka şubesi de tanınır.
Bir işyerinin kategorisini değiştirince, elle düzelttiklerin dışındaki eski kayıtları da değişir.

**Başlangıç kategorileri** (*benim kararım*, hepsi değiştirilebilir):
gider için Market, Yemek, Ulaşım, Kira, Faturalar, Abonelik, Alışveriş, Sağlık, Eğitim,
Eğlence, Nakit, Banka ücretleri, Diğer; gelir için Maaş, Ek gelir, Diğer. Silinen kategorinin kayıtları
"Diğer"e geçer. Nakit, Banka ücretleri ve Diğer silinmez, yalnızca adları değişir.

## Gizlilik ve yedek

- Uygulama internete bağlanmaz. Ekstre telefonda okunur, yapay zekâ servisi kullanılmaz.
- PDF'in kendisi saklanmaz, yalnızca işlemler saklanır.
- Telefonunda parola varsa kayıtlar telefon kilitliyken şifreli durur.
- Kayıtlar iCloud yedeğine girmez. *Benim kararım.*
  Bu yüzden yedeği sen alırsın: **Yedek al** her şeyi geri yüklenebilen bir dosyaya yazar,
  **Excel'e aktar** işlemleri Excel'de açılan bir tabloya yazar.
  Yedeği geri yüklemek telefondaki kayıtların yerine geçer; önce sorulur.
- Uygulamayı silersen kayıtlar da silinir.

## Örnek ekstre

Akbank'ın PDF düzeni açık kaynaklarda yok; okuyucu gerçek örneğe bakılarak yazılacak.

- Bilgisayarında çalışan bir araç PDF'teki yazıyı çıkarır. Yalnızca listedeki genel sözcükler
  ("Dönem Borcu", "Hesap Kesim Tarihi" gibi) kalır; diğer harfler X, bütün rakamlar 9,
  tanınmayan her işaret ? olur.
- Aracı sen çalıştırırsın, PDF şifresini de sen girersin. Çıkan metne önce sen bakarsın;
  onaylamadan Claude açmaz. PDF'in kendisini Claude hiç açmaz.
- GitHub deposuna yalnızca uydurma rakamlı test örnekleri girer.

## Görünüm

Onaylanan ekranlar: https://claude.ai/artifact/VLn9zzgojDhYpHC9Jhacsc

Türkçe, açık ve koyu görünümlü. Ayın geliri bir şerittir; harcamalar ondan kesilen lila
parçalar, kalan safran rengi parçadır. Yıl ekranında her ay böyle bir şerittir. Gelirden fazla
harcanan kısım kiremit rengiyle ve eksi işaretiyle ayrılır. Ayarlar ekranı sade bir listedir.

## Teknik

- Swift ve SwiftUI, iOS 16 ve üstü, dış kütüphane yok. PDF için CoreGraphics (CGPDFScanner), grafik için Swift Charts.
- `GelirGider/` klasörü ve ayrı bir GitHub deposu (25 Aralık 2026'dan beri herkese açık). Derleme, test ve ekran görüntüsü
  akışları `SuHatirlatici`'dan uyarlanır. Klavye ve su uygulamalarına dokunulmaz.
- Tutarlar kuruş olarak tam sayı tutulur. Kayıtlar tek JSON dosyasında, bölünmeden yazılır.
- Okuyucu satırları harflerin sayfadaki konumuna göre kurar; GitHub'daki Mac'te uydurma PDF'lerle denenir.
- Akbank PDF'inde harfler EBCDIC koduyla durur ve çözme tablosu yoktur; sıradan PDF okuyucular
  anlamsız metin verir. Kodlar 500 sayfasına uyar (önce 1026 sanılmıştı, gizli örnek uymadı). ı, İ, ş, Ş,
  ğ, Ğ bu sayfada yoktur: ayrı bir yazı tipinden, metnin boyuna göre değişen kodlarla basılır; bazı
  kodları sıradan harfinkiyle aynıdır. Okuyucu bunları bilinen sözcüklerden ve harfin şeklinden
  çıkarır. Okuyucunun PC'deki ilk örneği `araclar/PdfOkuyucu.cs` gerçek kart ekstresinde toplamı
  tutturdu; `Cekirdek/` içindeki Swift okuyucu aynı kurallarla çalışır ve ham kodu CGPDFScanner'dan alır.
- Okuma, sınıflandırma ve hesap kuralları ekranlardan ayrı durur, hepsinin testi olur.
- Ücretsiz Apple hesabında uygulama 7 günde bir yenilenir ve telefonda aynı anda en fazla
  3 böyle uygulama durabilir. Su uygulamasıyla birlikte 2 olur.

## Sıra

Her adımın sonunda durulur, sen denersin.

1. **Örnek:** Gizleme aracı. Sen iki PDF'le çalıştırırsın.
2. **Okuyucu denemesi:** Telefonda gerçek ekstreni açan, işlem sayısını ve toplam kontrolünü
   gösteren küçük uygulama. PDF'te yazı yerine resim varsa burada durup yöntemi konuşuruz.
3. **Görünüm:** Örnek ekranlar. Onaylandı.
4. **Ay ekranı, elle kayıt, saklama.**
5. **Kontrol ekranı, sınıflandırma, hesap kuralları.**
6. **Yıl ekranı, tekrarlayan kayıtlar, yedek, Excel.**

## Yapana bırakılanlar

Dosya ve tip adları, hazır işyeri listesinin içeriği, işyeri adı temizleme ayrıntıları, hata
metinleri, JSON biçimi. Akbank'a özgü ayrıntılar (sütun sırası, taksit yazımı, eksi işareti)
1. adımdaki örnekten çıkar.
