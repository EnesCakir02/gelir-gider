import SwiftUI

/// Ekstreden gelen kaydın kategorisi ve notu. Tutar ve tarih ekstrede yazdığı gibi kalır.
struct EkstreKaydiFormu: View {
    let kayit: Kayit
    let kaynak: Kaynak
    let bitti: () -> Void

    @EnvironmentObject private var depo: Depo
    @FocusState private var notOdakta: Bool
    @State private var kategori: String
    @State private var not: String
    @State private var kapsamSor = false
    @State private var yazilamadi = false

    init(kayit: Kayit, kaynak: Kaynak, bitti: @escaping () -> Void) {
        self.kayit = kayit
        self.kaynak = kaynak
        self.bitti = bitti
        _kategori = State(initialValue: kayit.kategori)
        _not = State(initialValue: kayit.not)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(kaynak.aciklama)
                    .font(.title2.weight(.heavy).width(.expanded))
                    .accessibilityAddTraits(.isHeader)
                Text(Bicim.tl(kayit.tutar)).font(.genis(28)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5).padding(.top, 8)
                Text(bilgiler.joined(separator: "\n"))
                    .font(.subheadline)
                    .foregroundStyle(Color.soluk)
                    .padding(.top, 6)
                Text("Kategori").font(.headline).padding(.top, 22).padding(.bottom, 10)
                KategoriSecici(kategoriler: depo.veri.kategoriler.filter(\.ekstredeSecilir), secili: kategori) { kategori = $0 }
                Color.cizgi.frame(height: 1).padding(.top, 20)
                HStack(spacing: 16) {
                    Text("Not").fontWeight(.medium).accessibilityHidden(true)
                    TextField("İsteğe bağlı", text: $not)
                        .multilineTextAlignment(.trailing)
                        .focused($notOdakta)
                        .submitLabel(.done)
                        .accessibilityLabel("Not, isteğe bağlı")
                }
                .frame(minHeight: 52)
                .contentShape(Rectangle())
                .onTapGesture { notOdakta = true }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .top, spacing: 0) {
            Button("Vazgeç", action: bitti)
                .frame(minHeight: 44)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .background(Color.zemin)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { kaydetCubugu }
        .foregroundStyle(Color.murekkep)
        .background(Color.zemin.ignoresSafeArea())
        .interactiveDismissDisabled(kategori != kayit.kategori || temizNot != kayit.not)
        .confirmationDialog("\(kaynak.aciklama) hep böyle mi seçilsin?", isPresented: $kapsamSor, titleVisibility: .visible) {
            Button("Hep böyle olsun") { kaydet(hep: true) }
            Button("Yalnızca bu kayıt") { kaydet(hep: false) }
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Hep dersen bu işyerinin eski kayıtları da değişir, sonraki ekstrelerde de böyle seçilir.")
        }
    }

    private var bilgiler: [String] {
        [
            kaynak.taksit.map { "\($0.sira)/\($0.adet) taksit, toplamı \(Bicim.tl($0.toplam))" },
            "\(Bicim.gun(kaynak.islemTarihi))\(kaynak.taksit == nil ? "" : " alışverişi, \(Ay.adlar[kayit.tarih.ay - 1]) ayına yazıldı")",
            kaynak.kart.map { "\($0) ile biten kart" },
        ].compactMap { $0 }
    }

    private var temizNot: String { not.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var kaydetCubugu: some View {
        VStack(alignment: .leading, spacing: 10) {
            if yazilamadi {
                Label("Kaydedilemedi, hiçbir şey değişmedi. Telefonda boş yer olduğuna bakıp yeniden dene.", systemImage: "exclamationmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.kiremit)
            }
            Button("Kaydet") {
                notOdakta = false
                if kategori == kayit.kategori { kaydet(hep: nil) } else { kapsamSor = true }
            }
            .buttonStyle(AnaDugme())
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.zemin)
    }

    /// hep: işyerinin bütün kayıtları mı, yalnızca bu mu; kategori değişmediyse nil.
    private func kaydet(hep: Bool?) {
        let yazildi = depo.degistir { veri in
            guard let yer = veri.kayitlar.firstIndex(where: { $0.id == kayit.id }) else { return }
            veri.kayitlar[yer].not = temizNot
            guard let hep else { return }
            veri.kayitlar[yer].kategori = kategori
            veri.kayitlar[yer].kaynak?.elleKategori = !hep
            if hep { veri.isyeriniDegistir(kaynak.isyeri, kategori) }
        }
        if yazildi { bitti() } else { yazilamadi = true }
    }
}
