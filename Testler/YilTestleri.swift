import Foundation

/// Yıl özeti, tekrarlayan kayıtlar, kategoriler, yedek ve Excel testleri.
func yilTestleri() {
    tekrarTestleri()
    yilOzetiTestleri()
    kategoriTestleri()
    yedekTestleri()
    excelTestleri()
}

private func gun(_ yil: Int, _ ay: Int, _ gun: Int) -> Gun { Gun(yil: yil, ay: ay, gun: gun) }

private func kayit(_ tur: Tur, _ kategori: String, _ tutar: Int, _ tarih: Gun, nakit: Bool = false) -> Kayit {
    Kayit(tur: tur, tutar: tutar, kategori: kategori, tarih: tarih, nakit: nakit)
}

private func ekstreli(_ islemler: [Islem], _ veri: inout Veri) {
    let e = KartEkstresi(kart: "3456", baslangic: gun(2026, 11, 15), kesim: gun(2026, 12, 14), donemBorcu: 0, genelToplam: 0, oncekiBakiye: 0, islemler: islemler, okunamayan: [])
    EkstreTaslagi(e, veri).uygula(&veri, bugun: gun(2026, 12, 25))
}

private func tekrarTestleri() {
    var kira = Tekrar(tur: .gider, tutar: 1_500_000, kategori: "kira", not: "Ev", nakit: true, gun: 31, sirada: Ay(yil: 2026, ay: 11))
    bekle("günü gelmeden eklenmez", kira.gunuGelenler(gun(2026, 11, 29)), [])
    bekle("kısa ayda son gün", kira.gunuGelenler(gun(2026, 11, 30)), [gun(2026, 11, 30)])
    bekle("aylarca açılmamışsa", kira.gunuGelenler(gun(2027, 3, 30)), [gun(2026, 11, 30), gun(2026, 12, 31), gun(2027, 1, 31), gun(2027, 2, 28)])

    var veri = Veri()
    veri.tekrarlar = [kira]
    veri.tekrarlariEkle(gun(2027, 3, 30))
    bekle("ayların kayıtları eklenir", veri.kayitlar.map(\.tarih.ay), [11, 12, 1, 2])
    bekle("eklenen kayıt", "\(veri.kayitlar[0].tutar) \(veri.kayitlar[0].kategori) \(veri.kayitlar[0].not) \(veri.kayitlar[0].nakit) \(veri.kayitlar[0].tekrar == kira.id)", "1500000 kira Ev true true")
    bekle("şubattan sonra gün 31'de kalır", veri.tekrarlar[0].siradakiGun, gun(2027, 3, 31))
    veri.kayitlar.removeLast()
    veri.tekrarlariEkle(gun(2027, 3, 30))
    bekle("ikinci açılış çoğaltmaz, silinen geri gelmez", veri.kayitlar.count, 3)
    veri.tekrarlariEkle(gun(2027, 3, 31))
    bekle("sonraki ay sürer", veri.kayitlar.last?.tarih, gun(2027, 3, 31))

    kira.sirada = Ay(yil: 2027, ay: 2)
    kira.gunuDegistir(gun(2027, 2, 28))
    bekle("gün değişmediyse 31 kalır", kira.gun, 31)
    kira.gunuDegistir(gun(2027, 3, 5))
    bekle("gün değişir", [kira.gun, kira.sirada.ay], [5, 3])

    kira.bitis = Ay(yil: 2027, ay: 4)
    bekle("bitiş ayı içindedir", kira.gunuGelenler(gun(2028, 1, 1)), [gun(2027, 3, 5), gun(2027, 4, 5)])
    veri.tekrarlar = [kira]
    veri.tekrarlariEkle(gun(2028, 1, 1))
    bekle("biten tekrar", veri.tekrarlar[0].bitti, true)
    bekle("bitmeyen tekrar", Tekrar(tur: .gider, tutar: 1, kategori: "kira", gun: 1, sirada: Ay(yil: 2027, ay: 1)).bitti, false)

    let yazilar = [1, 2, 3, 6, 9, 10, 16, 20, 24, 27, 30].map { Tekrar(tur: .gider, tutar: 1, kategori: "kira", gun: $0, sirada: Ay(yil: 2027, ay: 1)).gunYazisi }
    bekle("ayın günü yazısı", yazilar.map { $0.replacingOccurrences(of: "Her ayın ", with: "") }, [
        "1'inde", "2'sinde", "3'ünde", "6'sında", "9'unda", "10'unda", "16'sında", "20'sinde", "24'ünde", "27'sinde", "30'unda, kısa aylarda son gün",
    ])
}

private func yilOzetiTestleri() {
    var veri = Veri()
    veri.kayitlar = [
        kayit(.gelir, "maas", 4_000_000, gun(2026, 1, 1)), kayit(.gider, "kira", 1_500_000, gun(2026, 1, 1)), kayit(.gider, "market", 500_050, gun(2026, 1, 31)),
        kayit(.gider, "market", 1_600_000, gun(2026, 11, 20)), kayit(.gider, "market", 999, gun(2025, 12, 31)), kayit(.gelir, "maas", 999, gun(2027, 1, 1)),
    ]
    ekstreli([Islem(tarih: gun(2026, 12, 3), aciklama: "NAKİT AVANS", tutar: 100_000), Islem(tarih: gun(2026, 12, 4), aciklama: "ŞUBE-ÖDEMENİZ İÇİN TEŞEKKÜRLER", tutar: -900_000)], &veri)
    veri.kayitlar.append(kayit(.gider, "yemek", 30_000, gun(2026, 12, 6), nakit: true))
    let yil = YilOzeti(veri, 2026)
    bekle("yıl geliri, gideri, kalanı", [yil.gelir, yil.gider, yil.kalan], [4_000_000, 3_700_050, 299_950])
    bekle("yıl kategorileri", yil.giderler.map { "\($0.id) \($0.tutar)" }, ["market 2100050", "kira 1500000", "nakit 70000", "yemek 30000"])
    bekle("on iki ay", yil.aylar.map(\.ay.ay), Array(1...12))
    bekle("yılın ayı Ay ekranıyla aynı", yil.aylar[11].ozet, AyOzeti(veri, Ay(yil: 2026, ay: 12)))
    bekle("kaydı olan aylar", yil.dolu.map(\.ay.ay), [1, 11, 12])
    bekle("ortalama yalnızca dolu aylara", yil.ortalamaGider, 1_233_350)
    bekle("geliri yazılmayan aylar", yil.gelirsizler.map(\.ay), [11, 12])
    bekle("yılda düşülen nakit", yil.dusulenNakit, 30_000)
    bekle("yılda kuruş", yil.kurusVar, true)
    bekle("boş yıl", [YilOzeti(veri, 2020).dolu.count, YilOzeti(veri, 2020).ortalamaGider], [0, 0])
    bekle("ekstresi eksik aylar", Kapsam.eksikler(veri, yil.dolu.map(\.ay)).map(\.ay), [1, 11, 12])
    bekle("ekstre yoksa eksik denmez", Kapsam.eksikler(Veri(), yil.dolu.map(\.ay)), [])
}

private func kategoriTestleri() {
    var veri = Veri()
    veri.kategoriEkle("Çocuk", .gider)
    let cocuk = veri.kategoriler.first { $0.ad == "Çocuk" }!
    bekle("yeni kategori Diğer'den önce", veri.kategoriler.filter { $0.tur == .gider && $0.degistirilir }.suffix(2).map(\.ad), ["Çocuk", "Diğer"])
    bekle("aynı ad", [veri.kategoriAdiVar("çocuk", .gider), veri.kategoriAdiVar("Çocuk", .gelir), veri.kategoriAdiVar("Çocuk", .gider, haric: cocuk.id)], [true, false, false])

    ekstreli([Islem(tarih: gun(2026, 12, 3), aciklama: "MİGROS", tutar: 5_000), Islem(tarih: gun(2026, 12, 4), aciklama: "KÖŞE OYUN", tutar: 7_000)], &veri)
    veri.isyeriniDegistir("KOSE OYUN", cocuk.id)
    veri.tekrarlar = [Tekrar(tur: .gider, tutar: 1, kategori: cocuk.id, gun: 1, sirada: Ay(yil: 2027, ay: 1))]
    veri.ekstreler[0].birlesen = [kayit(.gider, cocuk.id, 1, gun(2026, 12, 4))]
    veri.kategoriSil(cocuk.id)
    veri.kategoriSil("market")
    bekle("silinenin kayıtları Diğer'e geçer", veri.kayitlar.map(\.kategori) + veri.tekrarlar.map(\.kategori) + veri.ekstreler[0].birlesen.map(\.kategori), Array(repeating: "diger", count: 4))
    bekle("silinenin işyerleri unutulur", veri.ogrenilen, [:])
    let e = KartEkstresi(kart: nil, baslangic: gun(2026, 12, 15), kesim: gun(2027, 1, 14), donemBorcu: 0, genelToplam: 0, oncekiBakiye: 0,
                         islemler: [Islem(tarih: gun(2026, 12, 20), aciklama: "MİGROS", tutar: 100)], okunamayan: [])
    bekle("silinen kategori önerilmez", EkstreTaslagi(e, veri).sorulanlar.map(\.isyeri), ["MIGROS"])
    let once = veri
    for id in [Kategori.nakit, Kategori.banka, Kategori.diger, Kategori.digerGelir, Kategori.belirsiz, Kategori.sayilmaz] { veri.kategoriSil(id) }
    bekle("hesabın dayandığı kategoriler silinmez", veri, once)
}

private func yedekTestleri() {
    let klasor = FileManager.default.temporaryDirectory.appendingPathComponent("gelirgider-yedek-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: klasor) }
    try? FileManager.default.createDirectory(at: klasor, withIntermediateDirectories: true)
    // 0.3'ün yazdığı dosya
    let eski = #"{"ekstreler":[{"baslangic":"2026-11-15","birlesen":[],"donemBorcu":5000,"fark":0,"id":"7D1E8B0A-1111-4222-8333-444455556666","kart":"3456","kesim":"2026-12-14","tuttu":true,"yuklendi":"2026-12-24"}],"kategoriler":[{"ad":"Market","id":"market","tur":"gider"},{"ad":"Sınıflandırılmadı","id":"belirsiz","tur":"gider"},{"ad":"Gider sayılmaz","id":"sayilmaz","tur":"gider"}],"kayitlar":[{"id":"7D1E8B0A-1111-4222-8333-444455557777","kategori":"market","kaynak":{"aciklama":"MİGROS","ekstre":"7D1E8B0A-1111-4222-8333-444455556666","elleKategori":false,"islemTarihi":"2026-12-03","isyeri":"MIGROS","kart":"3456"},"nakit":false,"not":"","tarih":"2026-12-03","tur":"gider","tutar":5000}],"ogrenilen":{"MIGROS":"market"},"surum":2}"#
    try? Data(eski.utf8).write(to: VeriDosyasi(klasor: klasor).adres)
    let depo = Depo(klasor: klasor)
    bekle("0.3 dosyası açılır", depo.durum, .hazir)
    bekle("0.3 kaydı durur", depo.veri.kayitlar.map { "\($0.tutar) \($0.kaynak?.aciklama ?? "") \($0.tarih.gun) \($0.tekrar == nil)" }, ["5000 MİGROS 3 true"])
    bekle("0.3 ekstresi ve öğrenilenler durur", "\(depo.veri.ekstreler.map(\.donemBorcu)) \(depo.veri.ogrenilen)", #"[5000] ["MIGROS": "market"]"#)

    let bugun = gun(2026, 12, 25)
    let once = try? Data(contentsOf: VeriDosyasi(klasor: klasor).adres)
    depo.gunuGelenleriEkle(bugun)
    bekle("günü gelen yoksa dosya yazılmaz", try? Data(contentsOf: VeriDosyasi(klasor: klasor).adres), once)
    _ = depo.degistir { $0.tekrarlar = [Tekrar(tur: .gelir, tutar: 100, kategori: "maas", gun: 1, sirada: Ay(yil: 2026, ay: 12), bitis: Ay(yil: 2027, ay: 6))] }
    depo.gunuGelenleriEkle(bugun)
    depo.gunuGelenleriEkle(bugun)
    bekle("günü gelen bir kez yazılır", Depo(klasor: klasor).veri.kayitlar.count, 2)
    bekle("tekrar aynen açılır", Depo(klasor: klasor).veri, depo.veri)

    let yedek = (try? VeriDosyasi.kodla(depo.veri)) ?? Data()
    bekle("yedek aynen geri gelir", try? VeriDosyasi.coz(yedek), depo.veri)
    bekle("yedek olmayan dosya", hata { _ = try VeriDosyasi.coz(Data(#"{"ad":"başka"}"#.utf8)) }, "\(VeriHatasi.bozuk)")
    bekle("yarım yedek", hata { _ = try VeriDosyasi.coz(yedek.prefix(yedek.count / 2)) }, "\(VeriHatasi.bozuk)")
    bekle("yeni sürümün yedeği", hata { _ = try VeriDosyasi.coz(Data(#"{"surum":99}"#.utf8)) }, "\(VeriHatasi.yeniSurum)")
}

private func excelTestleri() {
    var veri = Veri()
    veri.kayitlar = [kayit(.gelir, "maas", 4_200_000, gun(2026, 12, 1)), kayit(.gider, "yemek", 30_005, gun(2026, 12, 6), nakit: true)]
    veri.kayitlar[1].not = "Ayşe & <Can> \"çay\" 🍵\u{1}\nikinci satır"
    veri.kayitlar.append(Kayit(tur: .gider, tutar: 1_500_000, kategori: "kira", tarih: gun(2026, 11, 1), tekrar: UUID()))
    ekstreli([
        Islem(tarih: gun(2026, 12, 3), aciklama: "NAKİT AVANS", tutar: 100_000, kart: "3456"), Islem(tarih: gun(2026, 12, 10), aciklama: "ÇAĞRI GİYİM", tutar: -39_990, kart: "3456"),
        Islem(tarih: gun(2026, 9, 18), aciklama: "YILDIZ ELEKTRONİK", tutar: 85_000, taksit: Taksit(sira: 4, adet: 6, toplam: 510_000), kart: "3456"),
        Islem(tarih: gun(2026, 12, 2), aciklama: "ŞUBE-ÖDEMENİZ İÇİN TEŞEKKÜRLER", tutar: -5, kart: "3456"),
    ], &veri)

    // İkinci seçenek verilirse dosya orada kalır; başka programla da açılıp bakılır.
    let klasor = CommandLine.arguments.count > 2 ? URL(fileURLWithPath: CommandLine.arguments[2]) : FileManager.default.temporaryDirectory
    let dosya = klasor.appendingPathComponent("ornek.xlsx")
    do { try ExcelTablosu.olustur(veri).write(to: dosya) } catch { return bekle("Excel dosyası yazılır", "\(error)", "") }

    func unzip(_ secenekler: String...) -> (kod: Int32, cikti: Data) {
        let p = Process(), boru = Pipe()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        p.arguments = secenekler
        p.standardOutput = boru
        guard (try? p.run()) != nil else { return (-1, Data()) }
        let cikti = boru.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return (p.terminationStatus, cikti)
    }
    bekle("ZIP sağlam", unzip("-t", dosya.path).kod, 0)
    bekle("CRC-32", ZipDosyasi.saglama(Data("123456789".utf8)), 0xCBF4_3926)
    let parcalar = [#"\[Content_Types\].xml"#, "_rels/.rels", "xl/workbook.xml", "xl/_rels/workbook.xml.rels", "xl/styles.xml", "xl/sharedStrings.xml", "xl/worksheets/sheet1.xml", "xl/worksheets/sheet2.xml"]
    for parca in parcalar { bekle("XML \(parca)", XMLParser(data: unzip("-p", dosya.path, parca).cikti).parse(), true) }

    let yazilar = String(decoding: unzip("-p", dosya.path, "xl/sharedStrings.xml").cikti, as: UTF8.self)
    bekle("özel karakterli not", yazilar.contains("<t xml:space=\"preserve\">Ayşe &amp; &lt;Can&gt; &quot;çay&quot; 🍵\nikinci satır</t>"), true)
    let islemler = String(decoding: unzip("-p", dosya.path, "xl/worksheets/sheet1.xml").cikti, as: UTF8.self)
    bekle("satır sayısı", islemler.components(separatedBy: "<row ").count - 1, 8)
    bekle("günler ve eskiden yeniye", islemler.contains(#"<c r="A2" s="2"><v>46327</v></c>"#), true)
    bekle("eksi tutar", islemler.contains("<v>-399.90</v>"), true)
    bekle("bir liradan az eksi tutar", islemler.contains("<v>-0.05</v>"), true)
    bekle("taksidin alışveriş günü", islemler.contains(#" s="2"><v>46283</v></c>"#), true)
    let aylar = String(decoding: unzip("-p", dosya.path, "xl/worksheets/sheet2.xml").cikti, as: UTF8.self)
    bekle("ayların toplamı ekrandakiyle aynı", aylar.contains(#"<c r="B3" s="1"><v>42000.00</v></c><c r="C3" s="1"><v>1450.10</v></c><c r="D3" s="1"><v>40549.90</v></c>"#), true)
    bekle("gelirsiz ayda kalan boş", aylar.contains(#"<c r="C2" s="1"><v>15000.00</v></c></row>"#), true)
}
