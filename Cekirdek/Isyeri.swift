import Foundation

/// Ekstredeki açıklamadan işyerini tanır: "GÜMÜŞ PETROL 0412 ANKARA TR" → "GUMUS PETROL".
enum Isyeri {
    /// Aynı işyerinin farklı şubeleri aynı anahtarı verir.
    static func anahtar(_ aciklama: String) -> String {
        let hepsi = sozcukler(aciklama)
        var p = hepsi
        // "IYZICO/magaza.com": aradaki işaret, OZAN MARKET gibi adları aracıdan ayırır.
        if p.count > 1, odemeAracilari.contains(p[0]), sade(aciklama).eslesme(#"^\W*\w+\s*[/*]"#) != nil { p.removeFirst() }
        p = p.filter { !rakamli($0) && !ekSozcukler.contains($0) }
        while let yer = p.indices.dropLast().first(where: { p[$0] == "A" && p[$0 + 1] == "S" }) { p.removeSubrange(yer...(yer + 1)) }
        while p.count > 1, ulkeler.contains(p.last!) || iller.contains(p.last!) { p.removeLast() }
        return (p.isEmpty ? hepsi : p).joined(separator: " ")
    }

    /// Büyük harfe çevirir, Türkçe harfleri İngilizce karşılığına indirir.
    static func sade(_ metin: String) -> String {
        String(metin.uppercased(with: Locale(identifier: "tr_TR")).map { harfler[$0] ?? $0 })
    }

    static func sozcukler(_ metin: String) -> [String] {
        sade(metin).split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    /// Şube ve terminal numaraları; "A101" ve "N11" gibi adlar kalır.
    private static func rakamli(_ s: String) -> Bool {
        s != "A101" && (s.allSatisfy(\.isNumber) || s.filter(\.isNumber).count >= 3)
    }

    private static let harfler: [Character: Character] = ["İ": "I", "Ş": "S", "Ğ": "G", "Ü": "U", "Ö": "O", "Ç": "C", "Â": "A", "Î": "I", "Û": "U"]
    private static let odemeAracilari: Set = ["IYZICO", "PAYTR", "PARAM", "SIPAY", "MOKA", "PAYU", "CRAFTGATE", "HEPSIPAY", "PAYCELL", "PAYNET", "PARATIKA", "LIDIO", "OZAN", "BKM"]
    private static let ulkeler: Set = ["TR", "TUR", "TURKIYE", "TURKEY"]
    private static let ekSozcukler: Set = ["LTD", "STI", "TIC", "SAN", "TAS", "VE", "TICARET", "SANAYI", "LIMITED", "SIRKETI", "ANONIM", "WWW", "COM", "NET", "ORG", "USD", "EUR", "GBP", "IADE", "IADESI", "IPTAL"]
    private static let iller: Set<String> = Set("""
        ADANA ADIYAMAN AFYON AFYONKARAHISAR AGRI AKSARAY AMASYA ANKARA ANTALYA ARDAHAN ARTVIN AYDIN BALIKESIR BARTIN BATMAN \
        BAYBURT BILECIK BINGOL BITLIS BOLU BURDUR BURSA CANAKKALE CANKIRI CORUM DENIZLI DIYARBAKIR DUZCE EDIRNE ELAZIG ERZINCAN \
        ERZURUM ESKISEHIR GAZIANTEP GIRESUN GUMUSHANE HAKKARI HATAY IGDIR ISPARTA ISTANBUL IZMIR KAHRAMANMARAS KARABUK KARAMAN \
        KARS KASTAMONU KAYSERI KIRIKKALE KIRKLARELI KIRSEHIR KILIS KOCAELI KONYA KUTAHYA MALATYA MANISA MARDIN MERSIN MUGLA MUS \
        NEVSEHIR NIGDE ORDU OSMANIYE RIZE SAKARYA SAMSUN SANLIURFA SIIRT SINOP SIRNAK SIVAS TEKIRDAG TOKAT TRABZON TUNCELI USAK \
        VAN YALOVA YOZGAT ZONGULDAK
        """.split(separator: " ").map(String.init))
}

/// Sırasıyla: kullanıcının önceki seçimi, bankanın kendi kalemleri, hazır işyeri listesi. Bilmiyorsa nil.
enum Siniflandirici {
    static func kategori(_ islem: Islem, ogrenilen: [String: String]) -> String? {
        let isyeri = Isyeri.anahtar(islem.aciklama)
        if let secim = ogrenilen[isyeri] { return secim }

        let sozcukler = Isyeri.sozcukler(islem.aciklama)
        if islem.tutar < 0, sozcukler.contains(where: { $0.hasPrefix("ODEME") }) { return Kategori.sayilmaz }
        if sozcukler.contains(where: { ["FAIZ", "FAIZI", "BSMV", "KKDF", "UCRET", "UCRETI", "KOMISYON", "KOMISYONU", "MASRAF", "MASRAFI"].contains($0) }) { return Kategori.banka }
        if sozcukler.contains("NAKIT") || sozcukler.contains("ATM") { return Kategori.nakit }
        return HazirIsyerleri.kategori(isyeri)
    }
}
