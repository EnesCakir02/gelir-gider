import Foundation

/// Elle kayıt, saklama ve ay hesabının testleri.
func kayitTestleri() {
    takvimTestleri()
    tutarTestleri()
    ozetTestleri()
    saklamaTestleri()
}

private let aralik = Ay(yil: 2026, ay: 12)

private func kayit(_ tur: Tur, _ kategori: String, _ tutar: Int, _ gun: Int = 5, ay: Int = 12) -> Kayit {
    Kayit(tur: tur, tutar: tutar, kategori: kategori, tarih: Gun(yil: 2026, ay: ay, gun: gun))
}

private func takvimTestleri() {
    bekle("önceki ay yıl döner", Ay(yil: 2026, ay: 1).onceki, Ay(yil: 2025, ay: 12))
    bekle("sonraki ay yıl döner", aralik.sonraki, Ay(yil: 2027, ay: 1))
    bekle("artık yıl", [2024, 2026, 2100, 2000].map { Ay(yil: $0, ay: 2).gunSayisi }, [29, 28, 28, 29])
    bekle("olmayan gün", Gun("31/11/2026"), nil)
    bekle("gün ve tarih", (1...12).allSatisfy { Gun(Gun(yil: 2026, ay: $0, gun: 28).tarih) == Gun(yil: 2026, ay: $0, gun: 28) }, true)
}

private func tutarTestleri() {
    /// Tuş tuş yazar; "⌫" sondan siler.
    func yaz(_ tuslar: String) -> String {
        tuslar.reduce("") { metin, tus in
            let son = metin.count
            return tus == "⌫" ? TutarGirisi.degistir(metin, max(0, son - 1)..<son, "").metin : TutarGirisi.degistir(metin, son..<son, String(tus)).metin
        }
    }
    bekle("binlik nokta", yaz("1234567"), "1.234.567")
    bekle("virgülle kuruş", yaz("1234,56"), "1.234,56")
    bekle("İngilizce tuş takımı", yaz("1234.56"), "1.234,56")
    bekle("binlikte nokta tuşu", yaz("123.456"), "123,45")
    bekle("üçüncü kuruş hanesi yazılmaz", yaz("1234.567"), "1.234,56")
    bekle("ikinci ayraç yazılmaz", yaz("12,5,"), "12,5")
    bekle("ikinci ayraç nokta", yaz("12,5."), "12,5")
    bekle("silince binlik kayar", yaz("1234⌫"), "123")
    bekle("kuruş silinir", yaz("1234,5⌫⌫"), "1.234")
    bekle("hepsi silinir", yaz("12⌫⌫⌫"), "")
    bekle("baştaki sıfır", yaz("05"), "5")
    bekle("sıfır lira kuruş", yaz(",5"), "0,5")
    bekle("sıfırla başlayan kuruş", yaz("0,05"), "0,05")
    bekle("çok uzun tutar", yaz("12345678901"), "123.456.789")

    /// Kutudaki yazının tamamının üstüne yapıştırır.
    func yapistir(_ ek: String, _ ustune: String = "") -> String { TutarGirisi.degistir(ustune, 0..<ustune.count, ek).metin }
    let yapistirilanlar = ["1.234,56 TL": "1.234,56", "1,234.56": "1.234,56", "1.234": "1.234", "1.234.567": "1.234.567", "1,234,567": "1.234.567",
                           "12.5": "12,5", "1234.56": "1.234,56", "1234": "1.234", "abc": ""]
    for (ek, beklenen) in yapistirilanlar.sorted(by: { $0.key < $1.key }) { bekle("yapıştırma \(ek)", yapistir(ek), beklenen) }
    bekle("dolu kutuya yapıştırma", yapistir("12.5", "1.234,56"), "12,5")

    /// "|" imlecin yeri.
    func duzelt(_ metin: String, _ aralik: Range<Int>, _ ek: String) -> String {
        let s = TutarGirisi.degistir(metin, aralik, ek)
        return String(s.metin.prefix(s.imlec)) + "|" + String(s.metin.dropFirst(s.imlec))
    }
    bekle("ortaya hane", duzelt("1.234", 1..<1, "5"), "15.|234")
    bekle("sona hane", duzelt("123", 3..<3, "4"), "1.234|")
    bekle("binlik noktayı silme", duzelt("1.234", 1..<2, ""), "|234")
    bekle("ortadan silme", duzelt("12.345", 0..<1, ""), "|2.345")
    bekle("ortaya kuruş ayracı", duzelt("123.456", 2..<2, ","), "12,|34")
    bekle("kuruşun ortasına hane", duzelt("12,56", 3..<3, "7"), "12,7|5")
    bekle("dolu tutara hane girmez", duzelt("123.456.789", 1..<1, "0"), "1|23.456.789")
    bekle("kuruşa çevirme", ["250", "1.234,5", "0,05", "12,", "0", "0,", ""].map(TutarGirisi.kurus), [25_000, 123_450, 5, 1_200, nil, nil, nil])
    bekle("kuruştan yazı", [25_000, 123_450, 5, 100_000_005].map(TutarGirisi.metin), ["250", "1.234,50", "0,05", "1.000.000,05"])
}

private func ozetTestleri() {
    var veri = Veri()
    veri.kayitlar = [
        kayit(.gelir, "maas", 4_500_000), kayit(.gider, "kira", 1_500_000), kayit(.gider, "market", 400_000),
        kayit(.gider, "market", 320_000, 9), kayit(.gider, "market", 999_900, ay: 11), kayit(.gider, "yemek", 120_000),
    ]
    let ozet = AyOzeti(veri, aralik)
    bekle("ay geliri", ozet.gelir, 4_500_000)
    bekle("ay gideri", ozet.gider, 2_340_000)
    bekle("ay kalanı", ozet.kalan, 2_160_000)
    bekle("kategoriler büyükten küçüğe", ozet.giderler.map { "\($0.kategori.ad) \($0.tutar)" }, ["Kira 1500000", "Market 720000", "Yemek 120000"])
    bekle("kuruşsuz ay", ozet.kurusVar, false)
    bekle("şerit", Dilim.olustur(ozet), [
        Dilim(ad: "Kira", tutar: 1_500_000, cesit: .harcama(sira: 0)), Dilim(ad: "Market", tutar: 720_000, cesit: .harcama(sira: 1)),
        Dilim(ad: "Yemek", tutar: 120_000, cesit: .harcama(sira: 2)), Dilim(ad: "Kalan", tutar: 2_160_000, cesit: .kalan),
    ])
    bekle("boş ay", AyOzeti(veri, Ay(yil: 2025, ay: 12)).bos, true)
    bekle("boş ayın şeridi", Dilim.olustur(AyOzeti(veri, Ay(yil: 2025, ay: 12))), [])
    bekle("gelirsiz ayda aşım yok", Dilim.olustur(AyOzeti(veri, Ay(yil: 2026, ay: 11))), [Dilim(ad: "Market", tutar: 999_900, cesit: .harcama(sira: 0))])

    veri.kayitlar = [kayit(.gelir, "maas", 100_000), kayit(.gider, "kira", 80_000), kayit(.gider, "market", 50_000), kayit(.gider, "yemek", 1_050)]
    let asim = AyOzeti(veri, aralik)
    bekle("aşımda kalan eksi", asim.kalan, -31_050)
    bekle("kuruşlu ay", asim.kurusVar, true)
    bekle("aşım şeridi", Dilim.olustur(asim), [
        Dilim(ad: "Kira", tutar: 80_000, cesit: .harcama(sira: 0)), Dilim(ad: "Market", tutar: 20_000, cesit: .harcama(sira: 1)),
        Dilim(ad: "Aşım", tutar: 31_050, cesit: .asim),
    ])

    let cok = ["kira", "market", "fatura", "ulasim", "yemek", "saglik", "egitim"]
    veri.kayitlar = cok.enumerated().map { kayit(.gider, $1, 70_000 - $0 * 10_000) }
    let dilimler = Dilim.olustur(AyOzeti(veri, aralik))
    bekle("çok kategoride Diğerleri", dilimler.map(\.ad), ["Kira", "Market", "Faturalar", "Ulaşım", "Diğerleri"])
    bekle("Diğerleri toplamı", dilimler.last?.tutar, 60_000)
    veri.kayitlar.removeLast(2)
    bekle("beş kategori birleşmez", Dilim.olustur(AyOzeti(veri, aralik)).last?.ad, "Yemek")

    let kucuk = [Dilim(ad: "a", tutar: 999_999, cesit: .harcama(sira: 0)), Dilim(ad: "b", tutar: 1, cesit: .harcama(sira: 1))]
    bekle("küçük dilim görünür", Dilim.genislikler(kucuk, toplam: 350), [344, 4])
    bekle("yer yokken genişlik", Dilim.genislikler(kucuk, toplam: 0), [0, 0])
    bekle("dilimsiz genişlik", Dilim.genislikler([], toplam: 350), [])
}

private func saklamaTestleri() {
    let fm = FileManager.default
    let klasor = fm.temporaryDirectory.appendingPathComponent("gelirgider-\(UUID().uuidString)")
    defer { try? fm.removeItem(at: klasor) }
    let dosya = VeriDosyasi(klasor: klasor)

    let depo = Depo(klasor: klasor)
    bekle("ilk açılış", depo.durum, .hazir)
    bekle("ilk açılışta dosya yazılmaz", fm.fileExists(atPath: dosya.adres.path), false)
    var k = kayit(.gider, "market", 12_345)
    k.not = "Pazar \"ığüşöçİ\""
    k.nakit = true
    bekle("kayıt eklenir", depo.kaydet(k), true)
    bekle("yeniden açınca durur", Depo(klasor: klasor).veri, depo.veri)
    bekle("dosyada gün", (try? String(contentsOf: dosya.adres, encoding: .utf8))?.contains(#""tarih":"2026-12-05""#), true)
    bekle("yedek dışı", (try? klasor.resourceValues(forKeys: [.isExcludedFromBackupKey]))?.isExcludedFromBackup, true)
    k.tutar = 500
    bekle("kayıt düzeltilir", depo.kaydet(k), true)
    bekle("düzeltince çoğalmaz", Depo(klasor: klasor).veri.kayitlar, [k])
    bekle("kayıt silinir", depo.sil(k.id), true)
    bekle("silinen geri gelmez", Depo(klasor: klasor).veri.kayitlar, [])

    // Bozuk dosyanın üstüne yazılmaz.
    let bozuk = Data(#"{"surum":1,"kayitlar":[{"tarih":"2026-02-31"}]}"#.utf8)
    try? bozuk.write(to: dosya.adres)
    let bozukDepo = Depo(klasor: klasor)
    bekle("bozuk dosya", bozukDepo.durum, .bozuk)
    bekle("bozukken kaydetmez", bozukDepo.kaydet(k), false)
    bekle("bozuk dosyaya dokunulmaz", try? Data(contentsOf: dosya.adres), bozuk)
    bozukDepo.bosBasla()
    bekle("boş başlar", bozukDepo.durum, .hazir)
    let kenardaki = ((try? fm.contentsOfDirectory(at: klasor, includingPropertiesForKeys: nil)) ?? []).filter { $0.lastPathComponent.hasPrefix("kayitlar-bozuk-") }
    bekle("bozuk dosya kenarda durur", kenardaki.map { try? Data(contentsOf: $0) }, [bozuk])

    try? Data(#"{"surum":99}"#.utf8).write(to: dosya.adres)
    let yeniDepo = Depo(klasor: klasor)
    bekle("yeni sürümün dosyası", yeniDepo.durum, .yeniSurum)
    yeniDepo.bosBasla()
    bekle("yeni sürümün dosyası durur", yeniDepo.durum, .yeniSurum)

    // Klasörün yerinde dosya varsa okunamaz da yazılamaz da.
    let engel = klasor.appendingPathComponent("engel")
    try? Data().write(to: engel)
    let engelli = Depo(klasor: engel)
    bekle("yazılamayan kayıt görünmez", engelli.kaydet(k) || !engelli.veri.kayitlar.isEmpty, false)
}
