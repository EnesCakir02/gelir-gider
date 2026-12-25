import SwiftUI

struct KategorilerView: View {
    @EnvironmentObject private var depo: Depo

    var body: some View {
        List {
            bolum("Gider", .gider)
            bolum("Gelir", .gelir)
        }
        .listeGorunumu("Kategoriler")
    }

    private func bolum(_ baslik: String, _ tur: Tur) -> some View {
        Section {
            ForEach(depo.veri.kategoriler.filter { $0.tur == tur && $0.degistirilir }) { k in
                NavigationLink(value: AyarSayfasi.kategori(k)) { Text(k.ad) }
            }
            NavigationLink(value: AyarSayfasi.yeniKategori(tur)) { Text("\(baslik) kategorisi ekle").fontWeight(.semibold) }
        } header: {
            Text(baslik).foregroundStyle(Color.soluk)
        }
        .listRowBackground(Color.yuzey)
    }
}

/// Yeni kategori ekleme; var olanın adını değiştirme ve silme.
struct KategoriView: View {
    private enum Uyari: String {
        case bos = "Bir ad yaz."
        case adVar = "Bu adda bir kategori var."
        case yazilamadi = "Kaydedilemedi, hiçbir şey değişmedi. Telefonda boş yer olduğuna bakıp yeniden dene."
    }

    @EnvironmentObject private var depo: Depo
    @Environment(\.dismiss) private var geri
    @FocusState private var odakta: Bool
    private let eski: Kategori?
    private let tur: Tur
    @State private var ad: String
    @State private var uyari: Uyari?
    @State private var silSor = false

    init(_ eski: Kategori) {
        self.eski = eski
        tur = eski.tur
        _ad = State(initialValue: eski.ad)
    }

    init(yeni tur: Tur) {
        eski = nil
        self.tur = tur
        _ad = State(initialValue: "")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                TextField("Kategori adı", text: $ad)
                    .font(.title2.weight(.bold))
                    .focused($odakta)
                    .submitLabel(.done)
                    .onSubmit(kaydet)
                    .frame(minHeight: 56)
                    .overlay(alignment: .bottom) { (uyari == nil ? Color.murekkep : Color.kiremit).frame(height: 2) }
                if let uyari {
                    Label(uyari.rawValue, systemImage: "exclamationmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.kiremit)
                        .padding(.top, 10)
                }
                Button("Kaydet", action: kaydet).buttonStyle(AnaDugme()).padding(.top, 20)
                if let eski {
                    if eski.silinir {
                        Button("Kategoriyi sil", role: .destructive) { silSor = true }
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.kiremit)
                            .frame(maxWidth: .infinity, minHeight: 52)
                    } else {
                        Text("Bu kategori silinemez, uygulama hesapta kullanıyor. Adını değiştirebilirsin.")
                            .font(.footnote)
                            .foregroundStyle(Color.soluk)
                            .padding(.top, 14)
                    }
                }
            }
            .padding(20)
        }
        .foregroundStyle(Color.murekkep)
        .background(Color.zemin.ignoresSafeArea())
        .navigationTitle(eski != nil ? "Kategori" : tur == .gider ? "Yeni gider kategorisi" : "Yeni gelir kategorisi")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { odakta = eski == nil }
        .onChange(of: ad) { _ in uyari = nil }
        .confirmationDialog("\(eski?.ad ?? "") silinsin mi?", isPresented: $silSor, titleVisibility: .visible) {
            Button("Sil", role: .destructive, action: sil)
            Button("Vazgeç", role: .cancel) {}
        } message: {
            let adet = depo.veri.kayitlar.filter { $0.kategori == eski?.id }.count
            Text(adet == 0 ? "Bu kategoride kayıt yok." : "Bu kategorideki \(adet) kayıt silinmez, Diğer kategorisine geçer.")
        }
    }

    private func kaydet() {
        let yeniAd = ad.trimmingCharacters(in: .whitespacesAndNewlines)
        if yeniAd.isEmpty { return uyar(.bos) }
        if depo.veri.kategoriAdiVar(yeniAd, tur, haric: eski?.id) { return uyar(.adVar) }
        let yazildi = depo.degistir { veri in
            guard let eski else { return veri.kategoriEkle(yeniAd, tur) }
            if let yer = veri.kategoriler.firstIndex(where: { $0.id == eski.id }) { veri.kategoriler[yer].ad = yeniAd }
        }
        if yazildi { geri() } else { uyar(.yazilamadi) }
    }

    private func sil() {
        guard let eski else { return }
        if depo.degistir({ $0.kategoriSil(eski.id) }) { geri() } else { uyar(.yazilamadi) }
    }

    private func uyar(_ yeni: Uyari) {
        uyari = yeni
        UIAccessibility.post(notification: .announcement, argument: yeni.rawValue)
    }
}
