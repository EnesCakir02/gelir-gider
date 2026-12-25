// Uygulamanın testleri. IPA derlenmeden önce GitHub'da çalışır:
//   swiftc Cekirdek/*.swift Testler/*.swift -o testler && ./testler Testler/uydurma [Excel örneğinin klasörü]
// PDF'leri araclar/uydurma.ps1 üretir; içlerindeki her ad ve rakam uydurmadır.
import CoreGraphics
import Foundation

var kalan = 0

func bekle<T: Equatable>(_ ad: String, _ cikan: T, _ beklenen: T) {
    if cikan == beklenen {
        print("GEÇTİ  \(ad)")
    } else {
        kalan += 1
        print("KALDI  \(ad): beklenen \(beklenen), çıkan \(cikan)")
    }
}

func hata(_ is_: () throws -> Void) -> String {
    do { try is_(); return "hata yok" } catch { return "\(error)" }
}

let klasor = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "Testler/uydurma")
func pdf(_ ad: String) -> Data { (try? Data(contentsOf: klasor.appendingPathComponent(ad))) ?? Data() }

// Harfler ve satırlar
bekle("harf tablosu", Ebcdic.tablo.filter { $0 != Ebcdic.bilinmeyen }.count, 101)
var harfler = (try? PdfHarfleri.oku(pdf("kart.pdf"))) ?? []
bekle("harf sayısı", harfler.count > 1300, true)
HarfCozucu.coz(&harfler)
let satirlar = Satir.olustur(harfler)
let metin = satirlar.map { $0.parcalar.map(\.metin).joined(separator: "|") }
bekle("çözülemeyen harf kalmaz", metin.joined().contains(Ebcdic.bilinmeyen), false)
bekle("başlık", metin.contains("İşlem Tarihi|Dönem İçi İşlemler|Borç Tutarı (TL)|Kalan Borç / Taksit"), true)
bekle("listede olmayan sözcükler", metin.contains("16/11/2026|KAĞITHANE ŞARKÜTERİ|245.50"), true)
bekle("harf olmayan çizgi atılır", metin.contains("SÖZLEŞME DEĞİŞİKLİĞİ"), true)
bekle("tek başına duran harf", metin.contains { $0.hasPrefix("Akbank T.A.Ş. / Genel Müdürlük") }, true)
bekle("sütunun yeri", satirlar.first { $0.parcalar[0].metin == "Dönem Borcu" }.map { Int($0.parcalar[1].x1.rounded()) }, 202)
bekle("sayfa sayısı", satirlar.last?.sayfa, 3)

// Kart ekstresi
do {
    let e = try KartEkstresi.oku(pdf("kart.pdf"))
    bekle("hesap kesim", e.kesim, Gun(yil: 2026, ay: 12, gun: 14))
    bekle("dönemin ilk günü", e.baslangic, Gun(yil: 2026, ay: 11, gun: 15))
    bekle("ekstrenin kartı", e.kart, "3456")
    bekle("dönem borcu", e.donemBorcu, 288_094)
    bekle("genel toplam", e.genelToplam, 288_094)
    bekle("önceki bakiye", e.oncekiBakiye, 400_000)
    bekle("işlem sayısı", e.islemler.count, 10)
    bekle("fark", e.fark, 0)
    bekle("tutuyor", e.tutuyor, true)
    bekle("okunamayan", e.okunamayan, [])
    bekle("ödeme", e.islemler.first, Islem(tarih: Gun(yil: 2026, ay: 12, gun: 2), aciklama: "İNTERNET Şb-Ödemeniz için Teşekkürler", tutar: -400_000))
    bekle("taksit", e.islemler.first { $0.taksit != nil }, Islem(
        tarih: Gun(yil: 2026, ay: 9, gun: 18), aciklama: "YILDIZ ELEKTRONİK", tutar: 85_000,
        taksit: Taksit(sira: 4, adet: 6, toplam: 510_000), kart: "3456"
    ))
    bekle("aynı gün iki eşit harcama", e.islemler.filter { $0.aciklama == "KÖŞE KAHVE" && $0.tutar == 12_000 }.count, 2)
    bekle("iade", e.islemler.first { $0.aciklama == "ÇAĞRI GİYİM" }?.tutar, -39_990)
    bekle("tarihi olmayan faiz", e.islemler.first(where: \.tarihsiz), Islem(tarih: e.kesim, aciklama: "Alışveriş Faizi", tutar: 3_510, kart: "3456", tarihsiz: true))
    bekle("sanal kart", e.islemler.first { $0.aciklama == "DİJİTAL/abone.com.tr" }?.kart, "4321")
    bekle("ikinci sayfa", e.islemler.last?.aciklama, "IŞIK ECZANESİ")
    bekle("aralıklı işyeri adı", e.islemler.contains { $0.aciklama == "GÜMÜŞ PETROL ANKARA TR" && $0.tutar == 150_000 }, true)
} catch {
    bekle("kart ekstresi okunur", "\(error)", "")
}

// Bir satır eksikse toplam "tutuyor" denmez.
if let e = try? KartEkstresi.oku(satirlar.filter { !$0.parcalar.contains { $0.metin == "KAĞITHANE ŞARKÜTERİ" } }) {
    bekle("eksik işlem fark edilir", e.tutuyor, false)
    bekle("eksik tutar", e.fark, -24_550)
} else {
    bekle("eksik satırlı ekstre", "okunmadı", "okundu")
}
// Tutarı okunamayan satır sessizce atlanmaz.
let tutarsiz = satirlar.map { s in
    s.parcalar.contains { $0.metin == "KAĞITHANE ŞARKÜTERİ" } ? Satir(sayfa: s.sayfa, y: s.y, parcalar: Array(s.parcalar.dropLast())) : s
}
bekle("tutarı okunamayan satır", (try? KartEkstresi.oku(tutarsiz))?.okunamayan, ["KAĞITHANE ŞARKÜTERİ"])

// Başka dosyalar
bekle("başka PDF", hata { _ = try KartEkstresi.oku(pdf("baska.pdf")) },
      "\(EkstreHatasi.kartDegil(eksik: ["Dönem Borcu", "Hesap Kesim Tarihi", "işlem tablosu"]))")
bekle("resim PDF", hata { _ = try KartEkstresi.oku(pdf("resim.pdf")) }, "\(PdfHatasi.yaziYok)")
bekle("bozuk dosya", hata { _ = try KartEkstresi.oku(Data("bu bir PDF değil".utf8)) }, "\(PdfHatasi.acilmadi)")
bekle("şifre sorulur", hata { _ = try KartEkstresi.oku(pdf("sifreli.pdf")) }, "\(PdfHatasi.sifreGerek)")
bekle("yanlış şifre", hata { _ = try KartEkstresi.oku(pdf("sifreli.pdf"), sifre: "yanlis") }, "\(PdfHatasi.sifreGerek)")
bekle("doğru şifre", hata { _ = try PdfHarfleri.oku(pdf("sifreli.pdf"), sifre: "deneme") }, "hata yok")

bekle("geçersiz tarih", Gun("99/99/9999"), nil)

kayitTestleri()
ekstreTestleri()
yilTestleri()

print(kalan == 0 ? "\nHepsi geçti" : "\n\(kalan) test kaldı")
exit(kalan == 0 ? 0 : 1)
