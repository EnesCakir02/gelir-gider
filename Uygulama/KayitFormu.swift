import SwiftUI

/// Elle gelir ya da gider yazma; var olan kaydı düzeltme ve silme.
struct KayitFormu: View {
    private enum Uyari {
        case tutar, kategori, yazilamadi

        var yazi: String {
            switch self {
            case .tutar: return "Tutarı yaz."
            case .kategori: return "Bir kategori seç."
            case .yazilamadi: return "Kaydedilemedi, hiçbir şey değişmedi. Telefonda boş yer olduğuna bakıp yeniden dene."
            }
        }
    }
    private enum Alan { case tutar, not }

    private let eski: Kayit?
    /// Kaydedilen kaydın ayı; vazgeçilince nil.
    private let bitti: (Ay?) -> Void

    @EnvironmentObject private var depo: Depo
    @FocusState private var odak: Alan?
    @State private var tur: Tur
    @State private var tutar: String
    @State private var oncekiTutar: String
    @State private var kategori: String?
    @State private var tarih: Date
    @State private var not: String
    @State private var nakit: Bool
    @State private var uyari: Uyari?
    @State private var silSor = false

    init(gun: Gun, bitti: @escaping (Ay?) -> Void) {
        self.init(eski: nil, gun: gun, bitti: bitti)
    }

    init(eski: Kayit, bitti: @escaping (Ay?) -> Void) {
        self.init(eski: eski, gun: eski.tarih, bitti: bitti)
    }

    private init(eski: Kayit?, gun: Gun, bitti: @escaping (Ay?) -> Void) {
        self.eski = eski
        self.bitti = bitti
        let metin = eski.map { TutarGirisi.metin($0.tutar) } ?? ""
        _tur = State(initialValue: eski?.tur ?? .gider)
        _tutar = State(initialValue: metin)
        _oncekiTutar = State(initialValue: metin)
        _kategori = State(initialValue: eski?.kategori)
        _tarih = State(initialValue: gun.tarih)
        _not = State(initialValue: eski?.not ?? "")
        _nakit = State(initialValue: eski.map { $0.tur == .gelir || $0.nakit } ?? true)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(eski == nil ? "Elle ekle" : "Kaydı düzenle")
                    .font(.title2.weight(.heavy).width(.expanded))
                    .accessibilityAddTraits(.isHeader)
                turSecici.padding(.top, 14)
                tutarKutusu.padding(.top, 18)
                Text("Kategori").font(.headline).padding(.top, 20).padding(.bottom, 10)
                kategoriler
                ayrintilar.padding(.top, 20)
                if eski != nil {
                    Button("Kaydı sil", role: .destructive) { silSor = true }
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.kiremit)
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .top, spacing: 0) {
            Button("Vazgeç") { bitti(nil) }
                .frame(minHeight: 44)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .background(Color.zemin)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { kaydetCubugu }
        .foregroundStyle(Color.murekkep)
        .background(Color.zemin.ignoresSafeArea())
        .interactiveDismissDisabled(degisti)
        .confirmationDialog("Bu kayıt silinsin mi?", isPresented: $silSor, titleVisibility: .visible) {
            Button("Sil", role: .destructive, action: sil)
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text("Geri alınamaz.")
        }
        .onAppear {
            if eski == nil { odak = .tutar }
        }
    }

    // MARK: Parçalar

    private var turSecici: some View {
        HStack(spacing: 0) {
            turDugmesi("Gider", .gider)
            turDugmesi("Gelir", .gelir)
        }
        .background(Color(acik: 0xDCD3E5, koyu: 0x33244A), in: Capsule())
    }

    private func turDugmesi(_ ad: String, _ deger: Tur) -> some View {
        Button {
            guard tur != deger else { return }
            tur = deger
            kategori = eski?.tur == deger ? eski?.kategori : nil
        } label: {
            Text(ad)
                .font(.subheadline.weight(.bold))
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(tur == deger ? Color.zemin : Color.murekkep)
                .background { if tur == deger { Capsule().fill(Color.murekkep) } }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(tur == deger ? .isSelected : [])
    }

    private var tutarKutusu: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            TextField("0", text: $tutar)
                .font(.genis(tutar.count > 10 ? 28 : tutar.count > 7 ? 40 : 54))
                .monospacedDigit()
                .keyboardType(.decimalPad)
                .focused($odak, equals: .tutar)
                .fixedSize()
                .accessibilityLabel("Tutar, lira")
            Text("TL").font(.genis(24, .bold)).accessibilityHidden(true)
            Spacer(minLength: 0)
        }
        .frame(height: 72)
        .overlay(alignment: .bottom) { (uyari == .tutar ? Color.kiremit : Color.murekkep).frame(height: 2) }
        .contentShape(Rectangle())
        .onTapGesture { odak = .tutar }
        .onChange(of: tutar) { yeni in
            let duzgun = TutarGirisi.duzelt(yeni, onceki: oncekiTutar)
            oncekiTutar = duzgun
            if duzgun != yeni { tutar = duzgun }
            if uyari == .tutar { uyari = nil }
        }
    }

    private var kategoriler: some View {
        Akis(bosluk: 8) {
            ForEach(depo.veri.kategoriler.filter { $0.tur == tur && $0.elleSecilir }) { k in
                let secili = k.id == kategori
                Button {
                    kategori = k.id
                    if uyari == .kategori { uyari = nil }
                } label: {
                    Text(k.ad)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 15)
                        .frame(minHeight: 44)
                        .foregroundStyle(secili ? Color.zemin : Color.murekkep)
                        .background {
                            if secili {
                                Capsule().fill(Color.murekkep)
                            } else {
                                Capsule().strokeBorder(Color(acik: 0x80669B, koyu: 0x866EA0), lineWidth: 1.5)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(secili ? .isSelected : [])
            }
        }
    }

    private var ayrintilar: some View {
        VStack(spacing: 0) {
            Color.cizgi.frame(height: 1)
            DatePicker(selection: $tarih, in: ...Date(), displayedComponents: .date) { Text("Tarih").fontWeight(.medium) }
                .environment(\.calendar, Gun.takvim)
                .frame(minHeight: 52)
            Color.cizgi.frame(height: 1)
            HStack(spacing: 16) {
                Text("Not").fontWeight(.medium).accessibilityHidden(true)
                TextField("İsteğe bağlı", text: $not)
                    .multilineTextAlignment(.trailing)
                    .focused($odak, equals: .not)
                    .submitLabel(.done)
                    .accessibilityLabel("Not, isteğe bağlı")
            }
            .frame(minHeight: 52)
            .contentShape(Rectangle())
            .onTapGesture { odak = .not }
            if tur == .gider {
                Color.cizgi.frame(height: 1)
                Toggle(isOn: $nakit) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Nakit ödedim").fontWeight(.medium)
                        Text("Ekstredeki nakit çekimden düşülür").font(.footnote).foregroundStyle(Color.soluk)
                    }
                }
                .tint(Color(acik: 0x2C1A3B, koyu: 0x866EA0))
                .frame(minHeight: 66)
            }
        }
    }

    private var kaydetCubugu: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let uyari {
                Label(uyari.yazi, systemImage: "exclamationmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.kiremit)
            }
            Button("Kaydet", action: kaydet).buttonStyle(AnaDugme())
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.zemin)
    }

    // MARK: İşler

    private var degisti: Bool {
        guard let eski else { return !tutar.isEmpty || !not.isEmpty || kategori != nil }
        return taslak != eski
    }

    /// Ekrandakinin kayda dönüşmüş hâli; eksik varsa nil.
    private var taslak: Kayit? {
        guard let kurus = TutarGirisi.kurus(tutar), let kategori else { return nil }
        return Kayit(
            id: eski?.id ?? UUID(), tur: tur, tutar: kurus, kategori: kategori, tarih: Gun(tarih),
            not: not.trimmingCharacters(in: .whitespacesAndNewlines), nakit: tur == .gider && nakit
        )
    }

    private func kaydet() {
        guard let kayit = taslak else {
            uyar(TutarGirisi.kurus(tutar) == nil ? .tutar : .kategori)
            return
        }
        if depo.kaydet(kayit) { bitti(kayit.tarih.ayi) } else { uyar(.yazilamadi) }
    }

    private func sil() {
        guard let eski else { return }
        if depo.sil(eski.id) { bitti(nil) } else { uyar(.yazilamadi) }
    }

    private func uyar(_ yeni: Uyari) {
        uyari = yeni
        odak = yeni == .tutar ? .tutar : nil
        UIAccessibility.post(notification: .announcement, argument: yeni.yazi)
    }
}

/// Satıra sığdığı kadar dizer, sığmayanı alta geçirir.
private struct Akis: Layout {
    let bosluk: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        diz(proposal.width ?? .infinity, subviews).boyut
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (gorunum, yer) in zip(subviews, diz(bounds.width, subviews).yerler) {
            gorunum.place(at: CGPoint(x: bounds.minX + yer.minX, y: bounds.minY + yer.minY), proposal: ProposedViewSize(yer.size))
        }
    }

    private func diz(_ genislik: CGFloat, _ gorunumler: Subviews) -> (boyut: CGSize, yerler: [CGRect]) {
        var x: CGFloat = 0, y: CGFloat = 0, satirBoyu: CGFloat = 0, enGenis: CGFloat = 0
        var yerler: [CGRect] = []
        for gorunum in gorunumler {
            let boyut = gorunum.sizeThatFits(ProposedViewSize(width: genislik, height: nil))
            if x > 0, x + boyut.width > genislik {
                x = 0
                y += satirBoyu + bosluk
                satirBoyu = 0
            }
            yerler.append(CGRect(origin: CGPoint(x: x, y: y), size: boyut))
            enGenis = max(enGenis, x + boyut.width)
            satirBoyu = max(satirBoyu, boyut.height)
            x += boyut.width + bosluk
        }
        return (CGSize(width: enGenis, height: y + satirBoyu), yerler)
    }
}
