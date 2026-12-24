import Foundation

/// Sınıflandırma, ekstre kaydı ve kapsam testleri.
func ekstreTestleri() {
    isyeriTestleri()
    eskiDosyaTesti()
    kapsamTestleri()
    guard let ekstre = try? KartEkstresi.oku(pdf("kart.pdf")) else { return bekle("örnek ekstre", "okunmadı", "okundu") }
    taslakTestleri(ekstre)
    yinelemeTestleri(ekstre)
    ayniKayitTestleri(ekstre)
    ozetKurallari()
}

private let bugun = Gun(yil: 2026, ay: 12, gun: 24)
private let aralik = Ay(yil: 2026, ay: 12), kasim = Ay(yil: 2026, ay: 11)

private func islem(_ aciklama: String, _ tutar: Int = 10_000, _ gun: Int = 5, ay: Int = 12, taksit: Taksit? = nil, kart: String? = "3456") -> Islem {
    Islem(tarih: Gun(yil: 2026, ay: ay, gun: gun), aciklama: aciklama, tutar: tutar, taksit: taksit, kart: kart)
}

private func ekstre(_ islemler: [Islem], baslangic: Gun = Gun(yil: 2026, ay: 11, gun: 15), kesim: Gun = Gun(yil: 2026, ay: 12, gun: 14), kart: String = "3456") -> KartEkstresi {
    let borc = islemler.reduce(0) { $0 + $1.tutar }
    return KartEkstresi(kart: kart, baslangic: baslangic, kesim: kesim, donemBorcu: borc, genelToplam: borc, oncekiBakiye: 0, islemler: islemler, okunamayan: [])
}

private func kaydet(_ e: KartEkstresi, _ veri: inout Veri, _ secimler: (inout EkstreTaslagi) -> Void = { _ in }) {
    var taslak = EkstreTaslagi(e, veri)
    secimler(&taslak)
    taslak.uygula(&veri, bugun: bugun)
}

private func isyeriTestleri() {
    for (aciklama, beklenen) in [
        ("GÜMÜŞ PETROL 0412 ANKARA TR", "GUMUS PETROL"), ("Gümüş Petrol", "GUMUS PETROL"), ("ÖZLEM TİC. LTD. ŞTİ.", "OZLEM"),
        ("A101 1234 KADIKÖY İSTANBUL", "A101 KADIKOY"), ("IYZICO/abone.com.tr", "ABONE"), ("OZAN MARKET", "OZAN MARKET"),
        ("DENİZ GIDA A.Ş.", "DENIZ GIDA"), ("N11.COM", "N11"), ("ANKARA", "ANKARA"), ("004417", "004417"), ("ÇAĞRI GİYİM İADE", "CAGRI GIYIM"),
    ] { bekle("işyeri \(aciklama)", Isyeri.anahtar(aciklama), beklenen) }

    let beklenenler: [(String, Int, String?)] = [
        ("MİGROS 4412 İSTANBUL", 1, "market"), ("A101 YENİ MAH.", 1, "market"), ("ŞOK-1234", 1, "market"), ("GETİR YEMEK", 1, "yemek"),
        ("SHELL ÇANKAYA", 1, "ulasim"), ("NETFLIX.COM", 1, "abonelik"), ("NETFLIXCOM", 1, "abonelik"), ("IYZICO/TRENDYOL.COM", 1, "alisveris"),
        ("TRENDYOL YEMEK", 1, "yemek"), ("H&M KIZILAY", 1, "alisveris"), ("D&R", 1, "egitim"), ("KARACAOĞLU İNŞAAT", 1, nil),
        ("GÜNEŞ ECZANESİ", 1, "saglik"), ("YILMAZ ÇİÇEKÇİLİK", 1, nil), ("BİMEKS", 1, nil), ("KART ÜCRETİ", 1, "banka"), ("NAKİT AVANS FAİZİ", 1, "banka"),
        ("NAKİT AVANS", 1, "nakit"), ("ŞUBE-ÖDEMENİZ İÇİN TEŞEKKÜRLER", -1, "sayilmaz"), ("ÖDEME KOLAYLIĞI", 1, nil),
    ]
    for (aciklama, tutar, beklenen) in beklenenler {
        bekle("kategori \(aciklama)", Siniflandirici.kategori(islem(aciklama, tutar), ogrenilen: [:]), beklenen)
    }
    bekle("önceki seçim hazır listeden önce", Siniflandirici.kategori(islem("SHELL 0123"), ogrenilen: ["SHELL": "market"]), "market")
    let gecerli = Set(Kategori.baslangic.filter { $0.tur == .gider && $0.elleSecilir }.map(\.id))
    bekle("hazır listenin kategorileri", Set(HazirIsyerleri.markalar.values).union(HazirIsyerleri.sozcukler.values).subtracting(gecerli), [])
}

/// 0.2'nin yazdığı dosya olduğu gibi açılır.
private func eskiDosyaTesti() {
    let klasor = FileManager.default.temporaryDirectory.appendingPathComponent("gelirgider-eski-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: klasor) }
    try? FileManager.default.createDirectory(at: klasor, withIntermediateDirectories: true)
    let eski = #"{"kategoriler":[{"ad":"Market","id":"market","tur":"gider"},{"ad":"Maaş","id":"maas","tur":"gelir"}],"kayitlar":[{"id":"7D1E8B0A-1111-4222-8333-444455556666","kategori":"market","nakit":true,"not":"Pazar","tarih":"2026-12-05","tur":"gider","tutar":12345}],"surum":1}"#
    try? Data(eski.utf8).write(to: VeriDosyasi(klasor: klasor).adres)
    let depo = Depo(klasor: klasor)
    bekle("0.2 dosyası açılır", depo.durum, .hazir)
    bekle("0.2 kaydı durur", depo.veri.kayitlar, [
        Kayit(id: UUID(uuidString: "7D1E8B0A-1111-4222-8333-444455556666")!, tur: .gider, tutar: 12_345, kategori: "market", tarih: Gun(yil: 2026, ay: 12, gun: 5), not: "Pazar", nakit: true),
    ])
    bekle("yeni kategoriler eklenir", depo.veri.kategoriler.map(\.id), ["market", "maas", "belirsiz", "sayilmaz"])
    bekle("ekstre yazılır", depo.degistir { kaydet(ekstre([islem("MİGROS", taksit: Taksit(sira: 1, adet: 3, toplam: 30_000))]), &$0) { $0.sec("MIGROS", "yemek") } }, true)
    bekle("ekstreli dosya aynen açılır", Depo(klasor: klasor).veri, depo.veri)
    bekle("ekstreli dosyada elle yazılan durur", Depo(klasor: klasor).veri.kayitlar.first?.not, "Pazar")
}

private func taslakTestleri(_ e: KartEkstresi) {
    var taslak = EkstreTaslagi(e, Veri())
    bekle("sorulan işyeri", taslak.sorulanlar.map(\.ad), ["DİJİTAL/abone.com.tr"])
    bekle("sınıflananlar", taslak.siniflananlar.map { "\($0.kategori) \($0.adet) \($0.tutar)" }, [
        "ulasim 1 150000", "alisveris 2 45010", "saglik 1 31025", "market 1 24550", "yemek 2 24000", "banka 1 3510", "sayilmaz 1 -400000",
    ])
    bekle("aynı işyeri tek satır", taslak.isyerleri("yemek").map { "\($0.ad) \($0.tutar)" }, ["KÖŞE KAHVE 24000"])
    bekle("işlemlerin ayları", taslak.aylar.map { "\($0.ay.ay) \($0.adet)" }, ["11 4", "12 6"])

    taslak.sec("DIJITAL ABONE", "abonelik")
    bekle("seçince soru biter", taslak.secilmeyen, 0)
    bekle("seçilen yerinde kalır", taslak.sorulanlar.count, 1)
    taslak.sec("DIJITAL ABONE", nil)
    bekle("seçim geri alınır", taslak.secilmeyen, 1)
    taslak.sec("KOSE KAHVE", "eglence")
    bekle("bulunan kategori değişir", taslak.isyerleri("eglence").map(\.ad), ["KÖŞE KAHVE"])

    var veri = Veri()
    taslak.uygula(&veri, bugun: bugun)
    bekle("bütün işlemler yazılır", veri.kayitlar.count, 10)
    bekle("aralık gideri", AyOzeti(veri, aralik).gider, 279_534)
    bekle("kasım gideri", AyOzeti(veri, kasim).gider, 8_560)
    bekle("ödeme sayılmaz", AyOzeti(veri, aralik).sayilmayan, 1)
    let taksit = veri.kayitlar.first { $0.kaynak?.taksit != nil }
    bekle("taksit kesim ayında", taksit?.tarih, e.kesim)
    bekle("taksidin alışveriş günü", taksit?.kaynak?.islemTarihi, Gun(yil: 2026, ay: 9, gun: 18))
    bekle("seçilmeyen durur", veri.kayitlar.filter { $0.kategori == Kategori.belirsiz }.map { $0.kaynak?.aciklama }, ["DİJİTAL/abone.com.tr"])
    bekle("ekstre bilgisi", veri.ekstreler.map { "\($0.kart ?? "") \($0.donemBorcu) \($0.tuttu)" }, ["3456 288094 true"])
    bekle("seçim hatırlanır", veri.ogrenilen, ["KOSE KAHVE": "eglence"])

    // Kategoriyi sonradan değiştirmek eski kayıtları da değiştirir; tek tek seçilen kalır.
    let kahveler = veri.kayitlar.indices.filter { veri.kayitlar[$0].kaynak?.isyeri == "KOSE KAHVE" }
    veri.kayitlar[kahveler[0]].kategori = "saglik"
    veri.kayitlar[kahveler[0]].kaynak?.elleKategori = true
    veri.isyeriniDegistir("KOSE KAHVE", "yemek")
    bekle("elle seçilen değişmez", kahveler.map { veri.kayitlar[$0].kategori }, ["saglik", "yemek"])

    veri.ekstreSil(veri.ekstreler[0].id)
    bekle("ekstre silinince işlemleri gider", veri.kayitlar.count + veri.ekstreler.count, 0)
}

private func yinelemeTestleri(_ e: KartEkstresi) {
    var veri = Veri()
    kaydet(e, &veri)
    let ikinci = EkstreTaslagi(e, veri)
    bekle("aynı ekstre yeniden", [ikinci.kalemler.count, ikinci.zatenKayitli], [0, 10])
    ikinci.uygula(&veri, bugun: bugun)
    bekle("aynı ekstre çoğalmaz", [veri.kayitlar.count, veri.ekstreler.count], [10, 1])

    // Aynı gün aynı yerden üçüncü harcama yalnızca bir kez eklenir.
    let kahve = islem("KÖŞE KAHVE", 12_000, 20, ay: 11)
    let ucKahve = EkstreTaslagi(ekstre([kahve, kahve, kahve]), veri)
    bekle("fazlası eklenir", [ucKahve.kalemler.count, ucKahve.zatenKayitli], [1, 2])
    let ilkId = veri.ekstreler[0].id
    ucKahve.uygula(&veri, bugun: bugun)
    bekle("aynı kesimin ekstresi tek kalır", veri.ekstreler.map(\.id), [ilkId])

    bekle("başka kartın işlemi ayrıdır", EkstreTaslagi(ekstre([islem("KÖŞE KAHVE", 12_000, 20, ay: 11, kart: "9999")]), veri).kalemler.count, 1)
    func taksit(_ sira: Int) -> Islem { islem("YILDIZ ELEKTRONİK", 85_000, 18, ay: 9, taksit: Taksit(sira: sira, adet: 6, toplam: 510_000)) }
    let ocak = ekstre([taksit(4), taksit(5)], baslangic: Gun(yil: 2026, ay: 12, gun: 15), kesim: Gun(yil: 2027, ay: 1, gun: 14))
    let sonraki = EkstreTaslagi(ocak, veri)
    bekle("sonraki taksit eklenir", sonraki.kalemler.map { $0.islem.taksit?.sira }, [5])
    bekle("sonraki taksidin ayı", sonraki.aylar.map(\.ay), [Ay(yil: 2027, ay: 1)])
}

private func ayniKayitTestleri(_ e: KartEkstresi) {
    var veri = Veri()
    let elle = Kayit(tur: .gider, tutar: 12_000, kategori: "eglence", tarih: Gun(yil: 2026, ay: 11, gun: 22), not: "Ayşe ile", nakit: true)
    let uzak = Kayit(tur: .gider, tutar: 24_550, kategori: "market", tarih: Gun(yil: 2026, ay: 11, gun: 20))
    veri.kayitlar = [elle, uzak]
    var taslak = EkstreTaslagi(e, veri)
    bekle("benzer kayıt bir kez sorulur", taslak.benzerler.map { $0.benzer?.id }, [elle.id])
    bekle("cevap beklenir", taslak.cevapsiz, 1)
    let id = taslak.benzerler[0].id

    taslak.cevapla(id, ayni: false)
    var ayri = veri
    taslak.uygula(&ayri, bugun: bugun)
    bekle("ayrıysa ikisi de kalır", ayri.kayitlar.count, 12)

    taslak.cevapla(id, ayni: true)
    bekle("aynıysa kategorisi elle yazılanın", taslak.kategori(taslak.kalemler[id]), "eglence")
    taslak.uygula(&veri, bugun: bugun)
    let kalan = veri.kayitlar.first { $0.not == "Ayşe ile" }
    bekle("ekstredeki kalır", [veri.kayitlar.count, kalan?.tarih.gun ?? 0], [11, 20])
    bekle("notu ve kategorisi geçer", "\(kalan?.kategori ?? "") \(kalan?.nakit ?? true) \(kalan?.kaynak?.elleKategori ?? false)", "eglence false true")
    veri.ekstreSil(veri.ekstreler[0].id)
    bekle("ekstre silinince elle yazılan döner", veri.kayitlar, [uzak, elle])
}

private func ozetKurallari() {
    // İadesi harcamasından çok olan kategori
    var veri = Veri()
    veri.kayitlar = [Kayit(tur: .gelir, tutar: 100_000, kategori: "maas", tarih: Gun(yil: 2026, ay: 12, gun: 1))]
    kaydet(ekstre([islem("MİGROS", 40_000), islem("ÇAĞRI GİYİM", -15_000)]), &veri)
    var ozet = AyOzeti(veri, aralik)
    bekle("iade gideri azaltır", [ozet.gelir, ozet.gider, ozet.kalan], [100_000, 25_000, 75_000])
    bekle("eksi dilim çizilmez", Dilim.olustur(ozet), [Dilim(ad: "Market", tutar: 40_000, cesit: .harcama(sira: 0)), Dilim(ad: "Kalan", tutar: 75_000, cesit: .kalan)])
    var yalnizIade = Veri()
    kaydet(ekstre([islem("ÇAĞRI GİYİM", -15_000)]), &yalnizIade)
    bekle("yalnızca iade olan ay", Dilim.olustur(AyOzeti(yalnizIade, aralik)), [])

    // Nakit çekimden elle yazılan nakit düşülür.
    veri = Veri()
    kaydet(ekstre([islem("NAKİT AVANS", 100_000)]), &veri)
    veri.kayitlar.append(Kayit(tur: .gider, tutar: 30_000, kategori: "market", tarih: Gun(yil: 2026, ay: 12, gun: 6), nakit: true))
    ozet = AyOzeti(veri, aralik)
    bekle("nakit iki kez sayılmaz", ozet.giderler.map { "\($0.id) \($0.tutar)" }, ["nakit 70000", "market 30000"])
    veri.kayitlar.append(Kayit(tur: .gider, tutar: 90_000, kategori: "kira", tarih: Gun(yil: 2026, ay: 12, gun: 7), nakit: true))
    bekle("çekimi aşan nakit eklenir", AyOzeti(veri, aralik).gider, 120_000)
}

private func kapsamTestleri() {
    var veri = Veri()
    bekle("ekstresiz kapsam", Kapsam.olustur(veri, aralik), [])
    kaydet(ekstre([islem("MİGROS")]), &veri)
    func durum(_ ay: Ay) -> [Kapsam.Durum] { Kapsam.olustur(veri, ay).map(\.durum) }
    bekle("ay ortasına kadar", durum(aralik), [.kadar(Gun(yil: 2026, ay: 12, gun: 14))])
    bekle("ay ortasından sonra", durum(kasim), [.sonrasi(Gun(yil: 2026, ay: 11, gun: 15))])
    bekle("yüklü olmayan ay", durum(Ay(yil: 2026, ay: 10)), [.yok])
    kaydet(ekstre([islem("SHELL", 5_000, 20)], baslangic: Gun(yil: 2026, ay: 12, gun: 15), kesim: Gun(yil: 2027, ay: 1, gun: 14)), &veri)
    bekle("iki ekstreyle tam ay", durum(aralik), [.tam])
    kaydet(ekstre([islem("SHELL", 6_000, 20)], baslangic: Gun(yil: 2026, ay: 12, gun: 1), kesim: Gun(yil: 2026, ay: 12, gun: 31), kart: "1111"), &veri)
    bekle("iki kart ayrı", Kapsam.olustur(veri, kasim).map(\.kart), ["1111", "3456"])
    bekle("kesim ay sonu", Gun(yil: 2026, ay: 3, gun: 31).birAyOnceninErtesi, Gun(yil: 2026, ay: 3, gun: 1))
    bekle("kesim ay ortası", Gun(yil: 2027, ay: 1, gun: 14).birAyOnceninErtesi, Gun(yil: 2026, ay: 12, gun: 15))
}
