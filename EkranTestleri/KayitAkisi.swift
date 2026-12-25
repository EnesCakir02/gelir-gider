import XCTest

/// Uygulamayı kullanan biri gibi dokunur ve yazar; kayıtlar simülatörün gerçek dosyasına gider.
final class KayitAkisi: XCTestCase {
    private let uygulama = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
    }

    func testEkstreYukleKaydetSil() {
        let depoYolu = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let ekstre = ["-ekran", "ekstre", "-dosya", depoYolu.appendingPathComponent("Testler/uydurma/kart.pdf").path]
        uygulama.launchArguments = ["-bosalt", "1"] + ekstre
        uygulama.launch()
        bekle("Toplam ekstreyle tutuyor")

        // Tanınmayan işyeri seçilir, bulunan kategori değiştirilir.
        bekle("1 işlemi sen seç")
        bas("Başka")
        goruntu("kontrol-baska")
        bas("Abonelik")
        bekle("Abonelik olarak hatırlanacak")
        bekle("Seçilecek işlem kalmadı")
        basla("Yemek")
        bekle("KÖŞE KAHVE")
        goruntu("kontrol-acik")
        bas(uygulama.buttons.matching(NSPredicate(format: "label == %@", "Değiştir")).element(boundBy: 1), "ikinci Değiştir", #line)
        bas("Eğlence")
        basla("Eğlence")
        bekle("Eğlence olarak hatırlanacak")
        goruntu("kontrol-secildi")
        bas("10 işlemi kaydet")
        bekle("2.795,34 TL harcandı")
        bekle("Kart 14 Aralık'a kadar yüklü")
        bekle("Gider sayılmayan 1 işlem")

        // Yeniden yüklenen ekstre hiçbir şeyi çoğaltmaz.
        uygulama.terminate()
        uygulama.launchArguments = ekstre
        uygulama.launch()
        bekle("hepsi zaten kayıtlı")
        goruntu("kontrol-zaten")
        bas("Kapat")
        bekle("2.795,34 TL harcandı")

        // Kaydın kategorisi sonradan değişir; aralık alışverişinde yalnızca taksit vardı.
        basla("Alışveriş")
        kaydiAc("4/6 taksit")
        bas("Market")
        bas("Kaydet")
        goruntu("islem-soru")
        bas("Hep böyle olsun")
        bekle("Bu ayda kayıt kalmadı.")
        uygulama.navigationBars.buttons.firstMatch.tap()
        basla("Market")
        bekle("YILDIZ ELEKTRONİK")
        goruntu("kategori-ekstreli")
        uygulama.navigationBars.buttons.firstMatch.tap()

        basla("Kart 14 Aralık")
        bas("Aralık 2026 ekstresini sil")
        bas("Ekstreyi sil")
        bekle("Yüklü ekstre yok.")
        bas("Kapat")
        bekle("Henüz kayıt yok")
    }

    func testYazKapatAcDuzeltSil() {
        uygulama.launchArguments = ["-bosalt", "1"]
        uygulama.launch()
        uygulama.launchArguments = []
        bekle("Henüz kayıt yok")
        XCTAssertFalse(uygulama.buttons["Sonraki ay"].isEnabled)

        // Eksik kayıt kaydedilmez, neyin eksik olduğu yazar.
        bas("Elle ekle")
        bas("Kaydet")
        bekle("Tutarı yaz.")
        let tutar = uygulama.textFields["Tutar, lira"]
        tutar.typeText("1234.567")
        XCTAssertEqual(tutar.value as? String, "1.234,56")
        bas("Kaydet")
        bekle("Bir kategori seç.")
        bas("Market")
        bas("Kaydet")
        bekle("1.234,56 TL harcandı")

        // Uygulama kapanınca kayıt durur.
        uygulama.terminate()
        uygulama.launch()
        bekle("1.234,56 TL harcandı")

        // Geçen aya bakarken eklenen kayıt o aya yazılır.
        bas("Önceki ay")
        bekle("Henüz kayıt yok")
        bas("Elle ekle")
        bas("Gelir")
        tutar.tap()
        tutar.typeText("5000")
        bas("Maaş")
        bas("Kaydet")
        bekle("5.000 TL kaldı")
        basla("Gelir, ")
        bekle("5.000,00 TL")
        uygulama.navigationBars.buttons.firstMatch.tap()
        bas("Sonraki ay")
        bekle("1.234,56 TL harcandı")

        // Düzeltme: sondan dört silince kuruş gider, binlik kayar.
        basla("Market")
        kaydiAc("Kaydı düzenle")
        tutar.tap()
        tutar.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4))
        XCTAssertEqual(tutar.value as? String, "123")
        bas("Kaydet")
        bekle("123,00 TL")
        bekle("1 kayıt")

        kaydiAc("Kaydı düzenle")
        bas("Kaydı sil")
        bas("Sil")
        bekle("Bu ayda kayıt kalmadı.")
    }

    func testTekrarYilKategori() {
        uygulama.launchArguments = ["-bosalt", "1"]
        uygulama.launch()
        bas("Elle ekle")
        uygulama.textFields["Tutar, lira"].typeText("15000")
        bas("Kira")
        cevir("Her ay tekrarla")
        bekle("kaydı hemen eklenir.")
        goruntu("tekrar-kur")
        bas("Kaydet")
        bekle("15.000 TL harcandı")

        // Yılda görünür; aydan ve kategoriden kayda inilir.
        sekme("Yıl")
        bekle("15.000 TL harcandı")
        goruntu("yil-tek-ay")
        bas("Kategoriler")
        bekle("Ayda ortalama 15.000 TL harcadın.")
        basla("Kira, 15.000 TL")
        bekle("tekrarlayan")
        kaydiAc("Bu kayıt her ay kendiliğinden ekleniyor.")
        bas("Vazgeç")
        uygulama.navigationBars.buttons.firstMatch.tap()
        bas("Aylar")
        bas(uygulama.buttons.matching(NSPredicate(format: "label ENDSWITH %@", "gider 15.000 TL, gelir yazılmadı")).firstMatch, "ayın satırı", #line)
        bekle("Yalnızca elle yazdığın kayıtlar sayılıyor.")

        // Tekrar silinir, eklediği kayıt durur.
        sekme("Ayarlar")
        goruntu("ayarlar")
        basla("Tekrarlayan kayıtlar")
        bekle("Her ayın")
        goruntu("tekrarlar")
        basla("Kira")
        bekle("Tekrarı düzenle")
        goruntu("tekrar-duzenle")
        bas("Tekrarı sil")
        bas("Sil")
        bekle("Tekrarlayan kayıt ekle")
        XCTAssertFalse(uygulama.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Her ayın")).firstMatch.waitForExistence(timeout: 2))
        geri()

        // Kategori eklenir, aynı ad kabul edilmez; silinen kategorinin kaydı Diğer'e geçer.
        basla("Kategoriler")
        bas("Gider kategorisi ekle")
        uygulama.textFields["Kategori adı"].typeText("Kedi")
        bas("Kaydet")
        bekle("Kedi")
        bas("Gider kategorisi ekle")
        uygulama.textFields["Kategori adı"].typeText("kedi")
        bas("Kaydet")
        bekle("Bu adda bir kategori var.")
        goruntu("kategori-ayni-ad")
        geri()
        // Liste aşağıda kalmıştı; ekranda olmayan satır ağaçta da yoktur.
        for _ in 0..<4 where !uygulama.buttons["Kira"].exists { uygulama.swipeDown() }
        bas("Kira")
        bas("Kategoriyi sil")
        bekle("1 kayıt silinmez, Diğer kategorisine geçer.")
        bas("Sil")
        bekle("Ulaşım")
        XCTAssertFalse(uygulama.buttons["Kira"].waitForExistence(timeout: 2))
        geri()
        sekme("Ay")
        bekle("15.000 TL harcandı")
        basla("Diğer")
        bekle("1 kayıt")
    }

    /// iOS 18, alttan açılan pencerede kaydırmaya düğmenin üstünden başlanınca düğmeye de basıyordu.
    func testKaydirincaDugmeyeBasilmaz() {
        uygulama.launchArguments = ["-bosalt", "1"]
        uygulama.launch()
        bas("Elle ekle")
        uygulama.textFields["Tutar, lira"].typeText("5")
        bas("Kira")
        var basilan: [String] = []
        for (ad, sure) in [("Sağlık", 0.05), ("Eğlence", 0.4), ("Abonelik", 0.05), ("Gelir", 0.05), ("Gelir", 0.4)] {
            let dugme = uygulama.buttons[ad].firstMatch
            let yer = dugme.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            yer.press(forDuration: sure, thenDragTo: yer.withOffset(CGVector(dx: 0, dy: -120)))
            if dugme.isSelected || !uygulama.buttons["Kira"].firstMatch.isSelected { basilan.append("\(ad) \(sure)") }
            print("NOT: \(ad) üstünden \(sure) sn basıp kaydırınca seçili mi: \(dugme.isSelected)")
            // Yeniden başa.
            for _ in 0..<3 where !uygulama.staticTexts["Kategori"].firstMatch.isHittable { uygulama.scrollViews.firstMatch.swipeDown() }
            if !uygulama.buttons["Gider"].firstMatch.isSelected { bas("Gider") }
            if !uygulama.buttons["Kira"].firstMatch.isSelected { bas("Kira") }
        }
        goruntu("kaydirma")
        XCTAssertEqual(basilan, [])
    }

    /// Pencere yeni açılmışken yazılan haneler kaybolmaz.
    func testTutarHemenYazilir() {
        uygulama.launchArguments = ["-bosalt", "1"]
        uygulama.launch()
        let tutar = uygulama.textFields["Tutar, lira"]
        var kaybolan: [String] = []
        for i in 1...8 {
            bas("Elle ekle")
            if i % 2 == 0 {
                bas("Kaydet")
                bekle("Tutarı yaz.")
            }
            tutar.typeText("1234.567")
            let ilk = tutar.value as? String ?? "yok"
            if ilk != "1.234,56" {
                goruntu("tutar-\(i)")
                kaybolan.append("\(i). açılış: \(ilk), sonra \(tutar.value as? String ?? "yok")")
            }
            print("NOT: \(i). açılışta tutar \(ilk)")
            bas("Vazgeç")
        }
        XCTAssertEqual(kaybolan, [])
    }

    /// Yedek önce sorar; vazgeçilince hiçbir şey değişmez, onaylanınca kayıtların yerine geçer.
    func testYedekGeriYukle() throws {
        let bugun = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: Date())
        let gun = String(format: "%04d-%02d-%02d", bugun.year!, bugun.month!, bugun.day!)
        let icerik = """
        {"surum":3,"kategoriler":[{"id":"market","ad":"Market","tur":"gider"},{"id":"yemek","ad":"Yemek","tur":"gider"},{"id":"diger","ad":"Diğer","tur":"gider"}],\
        "kayitlar":[{"id":"7D1E8B0A-1111-4222-8333-444455557777","tur":"gider","tutar":10000,"kategori":"market","tarih":"\(gun)","not":"","nakit":true}],\
        "ekstreler":[],"ogrenilen":{},"tekrarlar":[]}
        """
        let yedek = FileManager.default.temporaryDirectory.appendingPathComponent("yedek.json")
        try Data(icerik.utf8).write(to: yedek)

        uygulama.launchArguments = ["-bosalt", "1", "-yedek", yedek.path]
        uygulama.launch()
        elleEkle("23", "Yemek")
        bekle("23 TL harcandı")
        sekme("Ayarlar")
        basla("Yedek ve Excel")
        bekle("Yedekte 1 kayıt var")
        bekle("Telefondaki 1 kaydın yerine geçer.")
        goruntu("geri-yukle-soru")
        // Yeni iOS'ta bu soruda Vazgeç düğmesi yoktur, dışına dokunulur.
        let vazgec = uygulama.buttons["Vazgeç"].firstMatch
        if vazgec.exists { vazgec.tap() } else { uygulama.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)).tap() }

        uygulama.terminate()
        uygulama.launchArguments = ["-yedek", yedek.path]
        uygulama.launch()
        bekle("23 TL harcandı")
        sekme("Ayarlar")
        basla("Yedek ve Excel")
        bekle("Yedekte 1 kayıt var")
        bas("Geri yükle")
        bekle("Telefonda şimdi 1 kayıt var.")
        uygulama.alerts.buttons.firstMatch.tap()
        sekme("Ay")
        bekle("100 TL harcandı")

        uygulama.terminate()
        uygulama.launchArguments = []
        uygulama.launch()
        bekle("100 TL harcandı")
    }

    /// Yedek, iOS'un paylaş penceresinden Dosyalar'a kaydedilir, sonra oradan seçilir.
    func testYedekDosyalardan() {
        uygulama.launchArguments = ["-bosalt", "1"]
        uygulama.launch()
        elleEkle("100", "Market")
        bekle("100 TL harcandı")
        sekme("Ayarlar")
        basla("Yedek ve Excel")
        bas("Yedek al")
        let dosyalara = uygulama.staticTexts.matching(NSPredicate(format: "label IN %@", ["Save to Files", "Dosyalara Kaydet"])).firstMatch
        let kaydet = uygulama.buttons.matching(NSPredicate(format: "label IN %@", ["Save", "Kaydet"])).firstMatch
        XCTAssertTrue(dosyalara.waitForExistence(timeout: 15), "paylaş penceresi açılmadı\(ekran)")
        goruntu("paylas")
        // Pencere dosyanın önizlemesini yükleyince satırlarını yeniler; o sırada dokunuş boşa gidebilir.
        var deneme = 0
        while deneme < 3, !kaydet.exists {
            deneme += 1
            print("NOT: Dosyalara kaydet, \(deneme). dokunuş, yeri \(dosyalara.frame), dokunulur \(dosyalara.isHittable)")
            dosyalara.tap()
            _ = kaydet.waitForExistence(timeout: 10)
            goruntu("dosyalara-kaydet-\(deneme)")
        }
        XCTAssertTrue(kaydet.exists, "Dosyalar açılmadı\(ekran)")
        print("NOT: Dosyalar \(deneme). dokunuşta açıldı")
        kaydet.tap()
        XCTAssertTrue(kaydet.waitForNonExistence(timeout: 15), "Dosyalar kapanmadı\(ekran)")

        bas("Yedeği geri yükle")
        let dosya = uygulama.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Gelir Gider yedeği")).firstMatch
        // Pencere "Son kullanılanlar"da açılabilir; dosya kaydedildiği klasörde aranır.
        for adlar in [["Browse", "Göz At"], ["On My iPhone", "iPhone'umda"]] where !dosya.waitForExistence(timeout: 5) {
            let yer = uygulama.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", adlar)).firstMatch
            if yer.waitForExistence(timeout: 5) { yer.tap() }
        }
        let bulundu = dosya.waitForExistence(timeout: 15)
        goruntu("yedek-sec")
        XCTAssertTrue(bulundu, "yedek listede yok\(ekran)")
        let soru = uygulama.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Yedekte 1 kayıt var")).firstMatch
        for i in 1...3 where !soru.exists && dosya.exists {
            print("NOT: yedek dosyası, \(i). dokunuş, yeri \(dosya.frame), dokunulur \(dosya.isHittable)")
            dosya.tap()
            _ = soru.waitForExistence(timeout: 10)
        }
        goruntu("yedek-secildi")
        bekle("Yedekte 1 kayıt var")
    }

    /// Aynı seçme penceresiyle PDF: ekstre yükleme telefonda çalışıyor, simülatörde de çalışıyor mu?
    func testPdfDosyalardan() throws {
        // Dosyalar uygulamasının "iPhone'umda" klasörü; simülatörde testin de erişebildiği bir yerdedir.
        let veri = URL(fileURLWithPath: NSHomeDirectory()).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let gruplar = veri.appendingPathComponent("Containers/Shared/AppGroup")
        let klasorler = (try? FileManager.default.contentsOfDirectory(at: gruplar, includingPropertiesForKeys: nil)) ?? []
        let depolar = klasorler.map { $0.appendingPathComponent("File Provider Storage") }.filter { FileManager.default.fileExists(atPath: $0.path) }
        print("NOT: \(gruplar.path) altında \(klasorler.count) klasör, \(depolar.count) dosya deposu")
        let pdf = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Testler/uydurma/kart.pdf")
        for depo in depolar { try? FileManager.default.copyItem(at: pdf, to: depo.appendingPathComponent("kart.pdf")) }

        uygulama.launchArguments = ["-bosalt", "1"]
        uygulama.launch()
        bas("Ekstre yükle")
        bas("Ekstre seç")
        let dosya = uygulama.cells.matching(NSPredicate(format: "label BEGINSWITH %@", "kart")).firstMatch
        for adlar in [["Browse", "Göz At"], ["On My iPhone", "iPhone'umda"]] where !dosya.waitForExistence(timeout: 5) {
            let yer = uygulama.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", adlar)).firstMatch
            if yer.waitForExistence(timeout: 5) { yer.tap() }
        }
        let bulundu = dosya.waitForExistence(timeout: 15)
        goruntu("pdf-sec")
        XCTAssertTrue(bulundu, "PDF listede yok\(ekran)")
        dosya.tap()
        goruntu("pdf-secildi")
        bekle("Toplam ekstreyle tutuyor")
    }

    private func elleEkle(_ tutar: String, _ kategori: String, satir: UInt = #line) {
        bas("Elle ekle", satir: satir)
        uygulama.textFields["Tutar, lira"].typeText(tutar)
        bas(kategori, satir: satir)
        bas("Kaydet", satir: satir)
    }

    private func sekme(_ ad: String, satir: UInt = #line) { bas(uygulama.tabBars.buttons[ad].firstMatch, "\(ad) sekmesi", satir) }

    private func geri() { uygulama.navigationBars.buttons.firstMatch.tap() }

    /// Anahtarın kendisi satırın sağındadır; ortasına dokunmak çevirmez. Klavyenin arkasındaysa önce görünür yere kaydırılır.
    private func cevir(_ ad: String, satir: UInt = #line) {
        let anahtar = uygulama.switches.matching(NSPredicate(format: "label BEGINSWITH %@", ad)).firstMatch
        XCTAssertTrue(anahtar.waitForExistence(timeout: 8), "anahtar yok: \(ad)\(ekran)", line: satir)
        let kaydet = uygulama.buttons["Kaydet"].firstMatch
        for _ in 0..<4 where anahtar.frame.maxY > kaydet.frame.minY {
            let alt = uygulama.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 12, dy: kaydet.frame.minY - 30))
            alt.press(forDuration: 0.05, thenDragTo: alt.withOffset(CGVector(dx: 0, dy: -200)))
        }
        anahtar.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        XCTAssertEqual(anahtar.value as? String, "1", "anahtar açılmadı: \(ad)\(ekran)", line: satir)
    }

    /// Görüntü, simülatörün açık olduğu Mac'te deponun "ekranlar" klasörüne yazılır.
    private func goruntu(_ ad: String) {
        Thread.sleep(forTimeInterval: 1)
        let klasor = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("ekranlar")
        try? FileManager.default.createDirectory(at: klasor, withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: klasor.appendingPathComponent("akis-\(ad).png"))
    }

    /// Tutmayan adımda ekranda ne olduğu.
    private var ekran: String {
        " | ekranda: " + uygulama.debugDescription.split(separator: "\n").filter { $0.contains("label:") }
            .map { $0.trimmingCharacters(in: .whitespaces) }.joined(separator: " / ")
    }

    private func bekle(_ yazi: String, satir: UInt = #line) {
        let ogeler = uygulama.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", yazi))
        let var_ = ogeler.firstMatch.waitForExistence(timeout: 8)
        XCTAssertTrue(var_, "ekranda yok: \(yazi)\(var_ ? "" : ekran)", line: satir)
    }

    private func bas(_ ad: String, satir: UInt = #line) {
        bas(uygulama.buttons[ad].firstMatch, ad, satir)
    }

    /// Listedeki tek kayda dokunur. Tutarı "TL" ile yazılan tek düğme odur; başlık düğme değildir.
    private func kaydiAc(_ acilan: String, satir: UInt = #line) {
        bas(uygulama.buttons.matching(NSPredicate(format: "label ENDSWITH %@", " TL")).firstMatch, "kayıt satırı", satir)
        bekle(acilan, satir: satir)
    }

    private func basla(_ bas_: String, satir: UInt = #line) {
        bas(uygulama.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", bas_)).firstMatch, bas_, satir)
    }

    private func bas(_ dugme: XCUIElement, _ ad: String, _ satir: UInt) {
        let var_ = dugme.waitForExistence(timeout: 8)
        XCTAssertTrue(var_, "düğme yok: \(ad)\(var_ ? "" : ekran)", line: satir)
        dugme.tap()
    }
}
