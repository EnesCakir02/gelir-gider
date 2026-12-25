import SwiftUI

/// Her ay kendiliğinden eklenen kayıtların listesi.
struct TekrarlarView: View {
    @EnvironmentObject private var depo: Depo
    let ac: (Pencere) -> Void

    var body: some View {
        List {
            Section {
                ForEach(depo.veri.tekrarlar.sorted { ($0.bitti ? 1 : 0, $0.siradakiGun) < ($1.bitti ? 1 : 0, $1.siradakiGun) }) { t in
                    Button { ac(.tekrar(t)) } label: { satir(t) }
                        .accessibilityHint("Düzenlemek için aç")
                }
                Button("Tekrarlayan kayıt ekle") { ac(.tekrarEkle) }.fontWeight(.semibold)
            } footer: {
                Text("Ekstrede görünmeyen aylık kalemler içindir, elden ödenen kira gibi. Günü gelince kendiliğinden eklenir.")
            }
            .listRowBackground(Color.yuzey)
        }
        .listeGorunumu("Tekrarlayan kayıtlar")
    }

    private func satir(_ t: Tekrar) -> some View {
        let kategori = depo.veri.kategori(t.kategori, t.tur).ad
        let son = t.bitis.map { "son kayıt \(Bicim.ay($0))" }
        let durum = t.bitti ? "Bitti, \(son ?? "")" : ["\(t.gunYazisi), sıradaki \(Bicim.gun(t.siradakiGun))", son].compactMap { $0 }.joined(separator: ", ")
        return TutarSatiri(tutar: Bicim.tl(t.tutar)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(t.not.isEmpty ? kategori : t.not)
                Text((t.not.isEmpty ? "" : "\(kategori). ") + (t.tur == .gelir ? "Gelir. " : "") + durum).font(.footnote).foregroundStyle(Color.soluk)
            }
        }
        .foregroundStyle(Color.murekkep)
    }
}
