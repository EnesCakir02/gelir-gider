import SwiftUI

/// Bir ay ya da bütün yıl.
enum Donem: Hashable {
    case ay(Ay)
    case yil(Int)

    func icinde(_ g: Gun) -> Bool {
        switch self {
        case .ay(let ay): return g.ayi == ay
        case .yil(let yil): return g.yil == yil
        }
    }
}

/// Hangi dönemin hangi kayıtları. Dönem burada durur; açılan ekran başka aydan kalma değer kullanamaz.
struct KayitListesi: Hashable {
    enum Secim: Hashable {
        case kategori(String)
        case gelir
    }

    let donem: Donem
    let secim: Secim
}

/// Ay ya da Yıl ekranında dokunulan kategorinin (ya da gelirin) o dönemdeki kayıtları.
struct KayitlarView: View {
    @EnvironmentObject private var depo: Depo
    let liste: KayitListesi
    let sec: (Kayit) -> Void

    var body: some View {
        let kayitlar = secilenler
        List {
            Section {
                ForEach(kayitlar) { kayit in
                    Button { sec(kayit) } label: { satir(kayit) }
                        .accessibilityHint("Düzenlemek için aç")
                }
            } header: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Bicim.tl(kayitlar.reduce(0) { $0 + $1.tutar } - dusulen))
                        .font(.genis(28))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(Color.murekkep)
                    Text(kayitlar.isEmpty ? "Bu \(yillik ? "yılda" : "ayda") kayıt kalmadı." : "\(donemAdi), \(kayitlar.count) kayıt")
                        .font(.subheadline)
                        .foregroundStyle(Color.soluk)
                    if dusulen > 0 {
                        Text("Elle yazdığın \(Bicim.tl(dusulen)) nakit harcama bundan düşüldü.").font(.subheadline).foregroundStyle(Color.soluk)
                    }
                    if liste.secim == .kategori(Kategori.sayilmaz) {
                        Text("Bunlar gidere girmez.").font(.subheadline).foregroundStyle(Color.soluk)
                    }
                }
                .textCase(nil)
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 14, trailing: 0))
            }
            .listRowBackground(Color.yuzey)
        }
        .scrollContentBackground(.hidden)
        .foregroundStyle(Color.murekkep)
        .background(Color.zemin.ignoresSafeArea())
        .navigationTitle(baslik)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Nakit çekimden düşülen elle yazılmış harcama; başka listelerde 0.
    private var dusulen: Int {
        guard liste.secim == .kategori(Kategori.nakit) else { return 0 }
        switch liste.donem {
        case .ay(let ay): return AyOzeti(depo.veri, ay).dusulenNakit
        case .yil(let yil): return YilOzeti(depo.veri, yil).dusulenNakit
        }
    }

    private var yillik: Bool {
        if case .yil = liste.donem { return true }
        return false
    }

    private var donemAdi: String {
        switch liste.donem {
        case .ay(let ay): return Bicim.ay(ay)
        case .yil(let yil): return String(yil)
        }
    }

    private var baslik: String {
        switch liste.secim {
        case .kategori(let id): return depo.veri.kategori(id, .gider).ad
        case .gelir: return "Gelir"
        }
    }

    /// Yeniden eskiye; aynı gün içinde son yazılan üstte.
    private var secilenler: [Kayit] {
        depo.veri.kayitlar.enumerated()
            .filter { _, k in
                guard liste.donem.icinde(k.tarih) else { return false }
                switch liste.secim {
                case .kategori(let id): return k.tur == .gider && k.kategori == id
                case .gelir: return k.tur == .gelir
                }
            }
            .sorted { ($0.element.tarih, $0.offset) > ($1.element.tarih, $1.offset) }
            .map(\.element)
    }

    private func satir(_ kayit: Kayit) -> some View {
        // Satırın başı işyeri ya da not; ikisi de yoksa gelirde kategori, giderde tarih.
        let kategori = liste.secim == .gelir ? depo.veri.kategori(kayit.kategori, .gelir).ad : nil
        let gun = kayit.kaynak.map { Bicim.islemGunu($0.islemTarihi, $0.taksit) } ?? Bicim.gun(kayit.tarih)
        var yazilar = [kayit.kaynak?.aciklama, kayit.not.isEmpty ? nil : kayit.not, kategori, gun, kayit.nakit ? "nakit" : nil, kayit.tekrar == nil ? nil : "tekrarlayan"].compactMap { $0 }
        let bas = yazilar.removeFirst()
        return TutarSatiri(tutar: Bicim.tl(kayit.tutar)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(bas)
                if !yazilar.isEmpty {
                    Text(yazilar.joined(separator: ", ")).font(.footnote).foregroundStyle(Color.soluk)
                }
            }
        }
        .foregroundStyle(Color.murekkep)
    }
}
