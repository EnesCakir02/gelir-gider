import SwiftUI

/// Hangi ayın hangi kayıtları. Ay burada durur; açılan ekran başka aydan kalma değer kullanamaz.
struct KayitListesi: Hashable {
    enum Secim: Hashable {
        case kategori(String)
        case gelir
    }

    let ay: Ay
    let secim: Secim
}

/// Ay ekranında dokunulan kategorinin (ya da gelirin) o aydaki kayıtları.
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
                    Text(kayitlar.isEmpty ? "Bu ayda kayıt kalmadı." : "\(Bicim.ay(liste.ay)), \(kayitlar.count) kayıt")
                        .font(.subheadline)
                        .foregroundStyle(Color.soluk)
                    if dusulen > 0 {
                        Text("Elle yazdığın \(Bicim.tl(dusulen)) nakit harcama bundan düşüldü.").font(.subheadline).foregroundStyle(Color.soluk)
                    }
                    if liste.secim == .kategori(Kategori.sayilmaz) {
                        Text("Bunlar ayın giderine girmez.").font(.subheadline).foregroundStyle(Color.soluk)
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
        liste.secim == .kategori(Kategori.nakit) ? AyOzeti(depo.veri, liste.ay).dusulenNakit : 0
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
                guard k.tarih.ayi == liste.ay else { return false }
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
        var yazilar = [kayit.kaynak?.aciklama, kayit.not.isEmpty ? nil : kayit.not, kategori, gun, kayit.nakit ? "nakit" : nil].compactMap { $0 }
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
