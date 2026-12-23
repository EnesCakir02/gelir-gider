import XCTest

/// Uygulamayı kullanan biri gibi dokunur ve yazar; kayıtlar simülatörün gerçek dosyasına gider.
final class KayitAkisi: XCTestCase {
    private let uygulama = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
    }

    func testYazKapatAcDuzeltSil() {
        uygulama.launch()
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
        kaydiAc()
        tutar.tap()
        tutar.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4))
        XCTAssertEqual(tutar.value as? String, "123")
        bas("Kaydet")
        bekle("123,00 TL")
        bekle("1 kayıt")

        kaydiAc()
        bas("Kaydı sil")
        bas("Sil")
        bekle("Bu ayda kayıt kalmadı.")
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
    private func kaydiAc(satir: UInt = #line) {
        bas(uygulama.buttons.matching(NSPredicate(format: "label ENDSWITH %@", " TL")).firstMatch, "kayıt satırı", satir)
        bekle("Kaydı düzenle", satir: satir)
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
