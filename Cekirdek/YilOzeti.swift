import Foundation

/// Bir yılın on iki ayı ve toplamı. Her ay `AyOzeti` ile hesaplanır, iki ekran ayrı sonuç gösteremez.
struct YilOzeti {
    struct AySatiri: Identifiable {
        let ay: Ay
        let ozet: AyOzeti
        var id: Int { ay.ay }
    }

    let aylar: [AySatiri]
    /// Kategorilerin yıl toplamı, büyükten küçüğe.
    let giderler: [AyOzeti.Pay]

    init(_ veri: Veri, _ yil: Int) {
        aylar = (1...12).map { ay in
            let ay = Ay(yil: yil, ay: ay)
            return AySatiri(ay: ay, ozet: AyOzeti(veri, ay))
        }
        giderler = Dictionary(grouping: aylar.flatMap(\.ozet.giderler), by: \.kategori)
            .map { AyOzeti.Pay(kategori: $0, tutar: $1.reduce(0) { $0 + $1.tutar }) }
            .sorted(by: AyOzeti.Pay.sira)
    }

    var gelir: Int { aylar.reduce(0) { $0 + $1.ozet.gelir } }
    var gider: Int { giderler.reduce(0) { $0 + $1.tutar } }
    var kalan: Int { gelir - gider }
    var kurusVar: Bool { aylar.contains { $0.ozet.kurusVar } }
    var dusulenNakit: Int { aylar.reduce(0) { $0 + $1.ozet.dusulenNakit } }

    /// Kaydı olan aylar.
    var dolu: [AySatiri] { aylar.filter { !$0.ozet.bos } }
    /// Harcaması olup geliri yazılmamış aylar; yılın kalanını olduğundan az gösterirler.
    var gelirsizler: [Ay] { dolu.filter { $0.ozet.gelir == 0 }.map(\.ay) }
    /// Yalnızca kaydı olan aylara bölünür.
    var ortalamaGider: Int { dolu.isEmpty ? 0 : Int((Double(gider) / Double(dolu.count)).rounded()) }
}
