import SwiftUI

/// Kullanıcının kategorisini seçtiği işyerleri.
struct IsyerleriView: View {
    @EnvironmentObject private var depo: Depo

    var body: some View {
        List {
            Section {
                ForEach(depo.veri.ogrenilen.keys.sorted(), id: \.self) { isyeri in
                    NavigationLink(value: AyarSayfasi.isyeri(isyeri)) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(depo.veri.isyeriAdi(isyeri))
                            Text(depo.veri.kategori(depo.veri.ogrenilen[isyeri] ?? "", .gider).ad).font(.footnote).foregroundStyle(Color.soluk)
                        }
                    }
                }
            } footer: {
                Text(depo.veri.ogrenilen.isEmpty
                    ? "Bir ekstre işleminin kategorisini seçince o işyeri burada görünür ve sonraki ekstrelerde hatırlanır."
                    : "Kategorisini senin seçtiğin işyerleri. Sonraki ekstrelerde böyle sınıflanırlar.")
            }
            .listRowBackground(Color.yuzey)
        }
        .listeGorunumu("Öğrenilen işyerleri")
    }
}

/// Bir işyerinin kategorisini değiştirme ya da unutma.
struct IsyeriView: View {
    @EnvironmentObject private var depo: Depo
    @Environment(\.dismiss) private var geri
    let isyeri: String
    @State private var yazilamadi = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(depo.veri.isyeriAdi(isyeri)).font(.title2.weight(.heavy).width(.expanded)).accessibilityAddTraits(.isHeader)
                Text("Kategorisini değiştirince eski kayıtları da değişir. Tek tek seçtiklerin kalır.")
                    .font(.subheadline)
                    .foregroundStyle(Color.soluk)
                    .padding(.top, 6)
                KategoriSecici(kategoriler: depo.veri.kategoriler.filter(\.ekstredeSecilir), secili: depo.veri.ogrenilen[isyeri]) { kategori in
                    yazilamadi = !depo.degistir { $0.isyeriniDegistir(isyeri, kategori) }
                }
                .padding(.top, 20)
                Color.cizgi.frame(height: 1).padding(.top, 24)
                Button("Bu işyerini unut", role: .destructive) {
                    if depo.degistir({ $0.ogrenilen[isyeri] = nil }) { geri() } else { yazilamadi = true }
                }
                .fontWeight(.semibold)
                .foregroundStyle(Color.kiremit)
                .frame(minHeight: 52)
                Text("Kayıtları değişmez. Sonraki ekstrede kategorisini uygulama bulur, bulamazsa sana sorar.")
                    .font(.footnote)
                    .foregroundStyle(Color.soluk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
        .foregroundStyle(Color.murekkep)
        .background(Color.zemin.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .yazilamadiUyarisi($yazilamadi)
    }
}

private extension Veri {
    /// Anahtar "GUMUS PETROL"dür; kaydı varsa ekstrede yazdığı gibi gösterilir.
    func isyeriAdi(_ isyeri: String) -> String {
        kayitlar.last { $0.kaynak?.isyeri == isyeri }?.kaynak?.aciklama ?? isyeri
    }
}
