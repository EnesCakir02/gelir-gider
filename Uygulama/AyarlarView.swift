import SwiftUI

/// Ayarlar'dan açılan sayfalar.
enum AyarSayfasi: Hashable {
    case tekrarlar
    case ekstreler
    case kategoriler
    case kategori(Kategori)
    case yeniKategori(Tur)
    case isyerleri
    case isyeri(String)
    case yedek
}

struct AyarlarView: View {
    @EnvironmentObject private var depo: Depo

    var body: some View {
        let veri = depo.veri
        List {
            Section {
                satir("Tekrarlayan kayıtlar", veri.tekrarlar.count, .tekrarlar)
                satir("Yüklü ekstreler", veri.ekstreler.count, .ekstreler)
            }
            .listRowBackground(Color.yuzey)
            Section {
                satir("Kategoriler", veri.kategoriler.filter(\.degistirilir).count, .kategoriler)
                satir("Öğrenilen işyerleri", veri.ogrenilen.count, .isyerleri)
            }
            .listRowBackground(Color.yuzey)
            Section {
                satir("Yedek ve Excel", 0, .yedek)
            } footer: {
                Text("Gelir Gider \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")").padding(.top, 12)
            }
            .listRowBackground(Color.yuzey)
        }
        .listeGorunumu("Ayarlar", buyuk: true)
    }

    private func satir(_ ad: String, _ adet: Int, _ sayfa: AyarSayfasi) -> some View {
        NavigationLink(value: sayfa) {
            HStack {
                Text(ad)
                Spacer()
                if adet > 0 { Text("\(adet)").monospacedDigit().foregroundStyle(Color.soluk) }
            }
        }
    }
}
