import Foundation

/// Tutar kutusu: yazarken "1234,5" → "1.234,5". Kutudaki yazıda nokta hep binlik, virgül hep kuruştur.
enum TutarGirisi {
    private static let enCokHane = 9

    /// Kutunun `aralik` kısmı `ek` ile değişince yeni yazı ve imlecin yeri.
    static func degistir(_ metin: String, _ aralik: Range<Int>, _ ek: String) -> (metin: String, imlec: Int) {
        let harfler = Array(metin)
        var bas = aralik.lowerBound
        // Binlik nokta tek başına silinemez; önündeki hane silinir.
        if ek.isEmpty, aralik.count == 1, bas > 0, harfler[bas] == "." { bas -= 1 }
        var sol = harfler[..<bas].filter { $0 != "." }
        let sag = harfler[aralik.upperBound...].filter { $0 != "." }
        // İngilizce tuş takımında kuruş tuşu "."dır. Kutuda virgül varsa ikincisi yok sayılır.
        let virgulVar = (sol + sag).contains(",")
        sol += (ek == "." ? "," : yapistirilan(ek)).filter { $0 != "," || !virgulVar }

        let p = (sol + sag).split(separator: ",", omittingEmptySubsequences: false)
        var tam = String(p[0].drop { $0 == "0" })
        guard tam.count <= enCokHane else { return (metin, aralik.upperBound) }
        if tam.isEmpty, !p[0].isEmpty || p.count > 1 { tam = "0" }
        let yeni = binlik(tam) + (p.count > 1 ? "," + String(p[1].prefix(2)) : "")

        // İmlecin sağında kalan haneler yine sağında kalır.
        var sagda = sag.count - (p.count > 1 ? max(0, p[1].count - 2) : 0)
        var imlec = yeni.count
        let yeniHarfler = Array(yeni)
        while imlec > 0, sagda > 0 {
            imlec -= 1
            if yeniHarfler[imlec] != "." { sagda -= 1 }
        }
        return (yeni, imlec)
    }

    /// Kutudaki yazının kuruşu; boş ya da sıfırsa nil.
    static func kurus(_ metin: String) -> Int? {
        let p = metin.filter { $0 != "." }.split(separator: ",", omittingEmptySubsequences: false)
        guard let ilk = p.first, let tam = Int(ilk), p.count <= 2 else { return nil }
        let kesir = p.count == 2 ? Int(p[1].padding(toLength: 2, withPad: "0", startingAt: 0)) ?? 0 : 0
        let sonuc = tam * 100 + kesir
        return sonuc > 0 ? sonuc : nil
    }

    /// Kayıtlı tutarı kutuya yazar: 123450 → "1.234,50", 25000 → "250".
    static func metin(_ kurus: Int) -> String {
        binlik(String(kurus / 100)) + (kurus % 100 == 0 ? "" : String(format: ",%02d", kurus % 100))
    }

    /// Başka yerden kopyalanan tutar ("1.234,56 TL", "1,234.56") binliksiz: "1234,56".
    private static func yapistirilan(_ metin: String) -> String {
        let harfler = Array(metin.filter { "0123456789.,".contains($0) })
        guard let ayrac = kurusAyraci(harfler) else { return String(harfler.filter(\.isNumber)) }
        return String(harfler[..<ayrac].filter(\.isNumber)) + "," + String(harfler[(ayrac + 1)...].filter(\.isNumber))
    }

    private static func kurusAyraci(_ harfler: [Character]) -> Int? {
        let nokta = harfler.lastIndex(of: "."), virgul = harfler.lastIndex(of: ",")
        if let nokta, let virgul { return max(nokta, virgul) }
        if let virgul { return harfler.firstIndex(of: ",") == virgul ? virgul : nil }
        guard let nokta else { return nil }
        // Yalnızca nokta var: "1.234" binlik, "12.5" kuruş.
        let gruplar = harfler.split(separator: ".", omittingEmptySubsequences: false).map(\.count)
        let binlikler = (1...3).contains(gruplar[0]) && gruplar.dropFirst().allSatisfy { $0 == 3 }
        return binlikler ? nil : nokta
    }

    private static func binlik(_ rakamlar: String) -> String {
        var sonuc = ""
        for (i, r) in rakamlar.enumerated() {
            if i > 0, (rakamlar.count - i) % 3 == 0 { sonuc.append(".") }
            sonuc.append(r)
        }
        return sonuc
    }
}
