import Foundation

/// Bir kartın yüklenen ekstreleri bir ayın ne kadarını kapsıyor. Eksik veriyle hesaplanan toplamın yanında yazar.
struct Kapsam: Equatable {
    enum Durum: Equatable {
        case tam
        /// Ayın başından bu güne kadar.
        case kadar(Gun)
        /// Bu günden ay sonuna kadar; öncesi eksik.
        case sonrasi(Gun)
        /// Arada boşluk var.
        case eksik
        case yok
    }

    let kart: String?
    let durum: Durum

    /// Hiç ekstre yüklenmediyse boş.
    static func olustur(_ veri: Veri, _ ay: Ay) -> [Kapsam] {
        Dictionary(grouping: veri.ekstreler, by: \.kart)
            .map { Kapsam(kart: $0, durum: durum($1, ay)) }
            .sorted { ($0.kart ?? "") < ($1.kart ?? "") }
    }

    /// Kaydı olup da ekstresi ayın tamamını kapsamayan aylar.
    static func eksikler(_ veri: Veri, _ aylar: [Ay]) -> [Ay] {
        aylar.filter { olustur(veri, $0).contains { $0.durum != .tam } }
    }

    private static func durum(_ ekstreler: [Ekstre], _ ay: Ay) -> Durum {
        let gunler = (1...ay.gunSayisi).map { Gun(yil: ay.yil, ay: ay.ay, gun: $0) }
        let yuklu = gunler.map { g in ekstreler.contains { $0.baslangic <= g && g <= $0.kesim } }
        guard let ilk = yuklu.firstIndex(of: true), let son = yuklu.lastIndex(of: true) else { return .yok }
        if yuklu[ilk...son].contains(false) { return .eksik }
        switch (ilk == 0, son == gunler.count - 1) {
        case (true, true): return .tam
        case (true, false): return .kadar(gunler[son])
        case (false, true): return .sonrasi(gunler[ilk])
        case (false, false): return .eksik
        }
    }
}
