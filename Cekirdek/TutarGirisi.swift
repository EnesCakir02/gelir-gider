import Foundation

/// Tutar kutusu: yazarken "1234,5" → "1.234,5".
enum TutarGirisi {
    private static let enCokHane = 9

    /// `onceki` kutunun son düzgün hâlidir; "."nın binlik mi kuruş ayracı mı olduğu onunla anlaşılır.
    static func duzelt(_ yeni: String, onceki: String) -> String {
        let harfler = Array(yeni.filter { "0123456789.,".contains($0) })
        let ayrac = kurusAyraci(harfler, Array(onceki))
        var tam = String(harfler[..<(ayrac ?? harfler.count)].filter(\.isNumber).drop { $0 == "0" }.prefix(enCokHane))
        let kurus = ayrac.map { String(harfler[($0 + 1)...].filter(\.isNumber).prefix(2)) }
        if tam.isEmpty, ayrac != nil || harfler.contains("0") { tam = "0" }
        return binlik(tam) + (kurus.map { "," + $0 } ?? "")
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

    private static func kurusAyraci(_ yeni: [Character], _ onceki: [Character]) -> Int? {
        let virgul = yeni.lastIndex(of: ",")
        let bas = zip(yeni, onceki).prefix { $0 == $1 }.count
        let son = zip(yeni.reversed(), onceki.reversed()).prefix { $0 == $1 }.count
        if yeni.count < onceki.count, bas + son >= yeni.count {
            // Silindi: kalan noktalar binliktir.
            return virgul
        }
        if !onceki.isEmpty, yeni.count >= onceki.count, bas + son >= onceki.count {
            // Araya eklendi: eskiden duran noktalar binliktir, eklenen ayraç kuruştur; ikinci ayraç yok sayılır.
            let ek = yeni.count - onceki.count
            if let eski = onceki.firstIndex(of: ",") { return eski < bas ? eski : eski + ek }
            return yeni[bas..<(bas + ek)].firstIndex { !$0.isNumber }
        }
        // Yapıştırıldı ya da tuşlar kutu biçimlenmeden geldi.
        guard let nokta = yeni.lastIndex(of: ".") else { return virgul }
        if let virgul { return max(virgul, nokta) }
        if let eski = onceki.firstIndex(of: ","), yeni[..<nokta].filter(\.isNumber) == onceki[..<eski].filter(\.isNumber) { return nokta }
        let gruplar = yeni.split(separator: ".", omittingEmptySubsequences: false).map(\.count)
        let binlikler = (1...3).contains(gruplar[0]) && gruplar.dropFirst().dropLast().allSatisfy { $0 == 3 } && gruplar.last! >= 3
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
