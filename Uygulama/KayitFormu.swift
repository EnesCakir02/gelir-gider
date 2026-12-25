import SwiftUI

/// Elle gelir ya da gider yazma, her ay tekrarlatma; var olan kaydı ya da tekrarı düzeltme ve silme.
struct KayitFormu: View {
    enum Is {
        case yeni(Gun, tekrarli: Bool)
        case kayit(Kayit)
        case tekrar(Tekrar)
    }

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

    private let eski: Kayit?
    private let eskiTekrar: Tekrar?
    private let ilkGun: Gun
    /// Kaydedilen kaydın ayı; vazgeçilince nil.
    private let bitti: (Ay?) -> Void

    @EnvironmentObject private var depo: Depo
    @FocusState private var notOdakta: Bool
    @State private var tutarOdakta: Bool
    @State private var tur: Tur
    @State private var tutar: String
    @State private var kategori: String?
    @State private var tarih: Date
    @State private var not: String
    @State private var nakit: Bool
    @State private var tekrarli: Bool
    @State private var bitis: Ay?
    @State private var uyari: Uyari?
    @State private var silSor = false

    init(_ is_: Is, bitti: @escaping (Ay?) -> Void) {
        self.bitti = bitti
        // Tekrar da ekranda sıradaki kaydı gibi durur.
        var ornek: Kayit?
        switch is_ {
        case .yeni(let gun, let tekrarli):
            (eski, eskiTekrar, ilkGun) = (nil, nil, gun)
            _tekrarli = State(initialValue: tekrarli)
        case .kayit(let k):
            (eski, eskiTekrar, ilkGun) = (k, nil, k.tarih)
            _tekrarli = State(initialValue: false)
            ornek = k
        case .tekrar(let t):
            (eski, eskiTekrar, ilkGun) = (nil, t, t.siradakiGun)
            _tekrarli = State(initialValue: true)
            ornek = Kayit(tur: t.tur, tutar: t.tutar, kategori: t.kategori, tarih: t.siradakiGun, not: t.not, nakit: t.nakit)
        }
        _tur = State(initialValue: ornek?.tur ?? .gider)
        _tutar = State(initialValue: ornek.map { TutarGirisi.metin($0.tutar) } ?? "")
        _tutarOdakta = State(initialValue: ornek == nil)
        _kategori = State(initialValue: ornek?.kategori)
        _tarih = State(initialValue: ilkGun.tarih)
        _not = State(initialValue: ornek?.not ?? "")
        _nakit = State(initialValue: ornek.map { $0.tur == .gelir || $0.nakit } ?? true)
        _bitis = State(initialValue: eskiTekrar?.bitis)
    }

    private var yeni: Bool { eski == nil && eskiTekrar == nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(yeni ? "Elle ekle" : eski != nil ? "Kaydı düzenle" : "Tekrarı düzenle")
                    .font(.title2.weight(.heavy).width(.expanded))
                    .accessibilityAddTraits(.isHeader)
                IkiliSecici(secenekler: [("Gider", Tur.gider), ("Gelir", .gelir)], secili: tur) { yeni in
                    tur = yeni
                    kategori = eskiTur == yeni ? eski?.kategori ?? eskiTekrar?.kategori : nil
                }
                .padding(.top, 14)
                tutarKutusu.padding(.top, 18)
                Text("Kategori").font(.headline).padding(.top, 20).padding(.bottom, 10)
                kategoriler
                ayrintilar.padding(.top, 20)
                if eski?.tekrar != nil, depo.veri.tekrarlar.contains(where: { $0.id == eski?.tekrar }) {
                    Text("Bu kayıt her ay kendiliğinden ekleniyor. Buradaki değişiklik yalnızca bu kaydı etkiler; tekrarı Ayarlar'dan değiştirebilirsin.")
                        .font(.footnote)
                        .foregroundStyle(Color.soluk)
                        .padding(.top, 14)
                }
                if !yeni {
                    Button(eski != nil ? "Kaydı sil" : "Tekrarı sil", role: .destructive) { silSor = true }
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
        .confirmationDialog(eski != nil ? "Bu kayıt silinsin mi?" : "Bu tekrar silinsin mi?", isPresented: $silSor, titleVisibility: .visible) {
            Button("Sil", role: .destructive, action: sil)
            Button("Vazgeç", role: .cancel) {}
        } message: {
            Text(eski != nil ? "Geri alınamaz." : "Yenileri eklenmez. Daha önce eklenmiş kayıtlar durur.")
        }
    }

    // MARK: Parçalar

    private var eskiTur: Tur? { eski?.tur ?? eskiTekrar?.tur }

    private var tutarKutusu: some View {
        let kutu = TutarKutusu(metin: $tutar, odakta: $tutarOdakta, boy: tutar.count > 10 ? 28 : tutar.count > 7 ? 40 : 54)
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            kutu
                .fixedSize()
                .alignmentGuide(.firstTextBaseline) { $0[.top] + kutu.satirCizgisi }
            Text("TL").font(.genis(24, .bold)).accessibilityHidden(true)
            Spacer(minLength: 0)
        }
        .frame(height: 72)
        .overlay(alignment: .bottom) { (uyari == .tutar ? Color.kiremit : Color.murekkep).frame(height: 2) }
        .contentShape(Rectangle())
        .onTapGesture { tutarOdakta = true }
        .onChange(of: tutar) { _ in
            if uyari == .tutar { uyari = nil }
        }
    }

    private var kategoriler: some View {
        KategoriSecici(kategoriler: depo.veri.kategoriler.filter { $0.tur == tur && $0.elleSecilir }, secili: kategori) {
            kategori = $0
            if uyari == .kategori { uyari = nil }
        }
    }

    private var ayrintilar: some View {
        VStack(spacing: 0) {
            Color.cizgi.frame(height: 1)
            DatePicker(selection: $tarih, in: tarihler, displayedComponents: .date) {
                Text(!tekrarli ? "Tarih" : yeni ? "İlk kayıt" : "Sıradaki kayıt").fontWeight(.medium)
            }
            .environment(\.calendar, Gun.takvim)
            .frame(minHeight: 52)
            .onChange(of: tarih) { yeniTarih in
                if let bitis, bitis < Gun(yeniTarih).ayi { self.bitis = Gun(yeniTarih).ayi }
            }
            Color.cizgi.frame(height: 1)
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
            if yeni {
                Color.cizgi.frame(height: 1)
                Toggle(isOn: $tekrarli) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Her ay tekrarla").fontWeight(.medium)
                        Text("Ekstrede görünmeyen aylık kalemler için").font(.footnote).foregroundStyle(Color.soluk)
                    }
                }
                .tint(Color(acik: 0x2C1A3B, koyu: 0x866EA0))
                .frame(minHeight: 66)
                .onChange(of: tekrarli) { acik in
                    if !acik { tarih = min(tarih, Gun.bugun.tarih) }
                }
            }
            if tekrarli {
                Color.cizgi.frame(height: 1)
                HStack(spacing: 16) {
                    Text("Bitiş").fontWeight(.medium).accessibilityHidden(true)
                    Spacer(minLength: 0)
                    Picker("Bitiş", selection: $bitis) {
                        Text("Bitmez").tag(Ay?.none)
                        ForEach(bitisler, id: \.self) { Text(Bicim.ay($0)).tag(Ay?.some($0)) }
                    }
                    .labelsHidden()
                    .tint(Color.murekkep)
                }
                .frame(minHeight: 52)
                Text(tekrarOzeti)
                    .font(.footnote)
                    .foregroundStyle(Color.soluk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 2)
            }
        }
    }

    /// Kayıt ileri tarihli olamaz; tekrar olabilir ama eklenmiş aylara geri dönemez.
    private var tarihler: ClosedRange<Date> {
        let ilk = eskiTekrar?.eklenen?.sonraki.gun(1) ?? Gun(yil: 2000, ay: 1, gun: 1)
        let bugun = Gun.bugun
        return ilk.tarih...(tekrarli ? max(ilkGun, Gun(yil: bugun.yil + 5, ay: 12, gun: 31)) : max(ilkGun, bugun)).tarih
    }

    private var bitisler: [Ay] {
        let aylar = Array(sequence(first: tekrar.sirada) { $0.sonraki }.prefix(61))
        guard let bitis, !aylar.contains(bitis) else { return aylar }
        return [bitis] + aylar
    }

    private var tekrarOzeti: String {
        let t = tekrar, gunler = t.gunuGelenler(.bugun)
        if t.bitti { return "Bitti, yenisi eklenmiyor. Sürmesi için bitişi değiştir." }
        let simdi = gunler.count > 1 ? "Kaydedince günü geçmiş \(gunler.count) kayıt hemen eklenir."
            : gunler.count == 1 ? "Kaydedince \(Bicim.gun(gunler[0])) kaydı hemen eklenir." : "Sıradaki: \(Bicim.gun(t.siradakiGun))."
        return "\(t.gunYazisi) eklenir. \(simdi)" + (yeni ? "" : " Eklenmiş kayıtlar değişmez.")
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
        if let eski { return taslak != eski }
        if let eskiTekrar { return tekrar != eskiTekrar }
        return !tutar.isEmpty || !not.isEmpty || kategori != nil
    }

    private var temizNot: String { not.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Ekrandakinin kayda dönüşmüş hâli; eksik varsa nil.
    private var taslak: Kayit? {
        guard let kurus = TutarGirisi.kurus(tutar), let kategori else { return nil }
        return Kayit(
            id: eski?.id ?? UUID(), tur: tur, tutar: kurus, kategori: kategori, tarih: Gun(tarih),
            not: temizNot, nakit: tur == .gider && nakit, tekrar: eski?.tekrar
        )
    }

    /// Ekrandakinin tekrara dönüşmüş hâli; tutar ve kategori eksik olabilir.
    private var tekrar: Tekrar {
        var t = eskiTekrar ?? Tekrar(tur: tur, tutar: 0, kategori: "", gun: Gun(tarih).gun, sirada: Gun(tarih).ayi)
        doldur(&t)
        return t
    }

    private func doldur(_ t: inout Tekrar) {
        t.tur = tur
        t.tutar = TutarGirisi.kurus(tutar) ?? 0
        t.kategori = kategori ?? ""
        t.not = temizNot
        t.nakit = tur == .gider && nakit
        if Gun(tarih) != ilkGun { t.gunuDegistir(Gun(tarih)) }
        t.bitis = bitis
    }

    private func kaydet() {
        guard let kayit = taslak else {
            uyar(TutarGirisi.kurus(tutar) == nil ? .tutar : .kategori)
            return
        }
        if tekrarli { return tekrariKaydet() }
        if depo.kaydet(kayit) { bitti(kayit.tarih.ayi) } else { uyar(.yazilamadi) }
    }

    private func tekrariKaydet() {
        let yeniTekrar = tekrar, gunler = yeniTekrar.gunuGelenler(.bugun)
        let yazildi = depo.degistir { veri in
            if let yer = veri.tekrarlar.firstIndex(where: { $0.id == yeniTekrar.id }) {
                // Form açıkken günü gelip eklenmiş olabilir; sırası depodakinden alınır.
                doldur(&veri.tekrarlar[yer])
            } else {
                veri.tekrarlar.append(yeniTekrar)
            }
            veri.tekrarlariEkle(.bugun)
        }
        if yazildi { bitti(gunler.last?.ayi) } else { uyar(.yazilamadi) }
    }

    private func sil() {
        let yazildi = depo.degistir { veri in
            veri.kayitlar.removeAll { $0.id == eski?.id }
            veri.tekrarlar.removeAll { $0.id == eskiTekrar?.id }
        }
        if yazildi { bitti(nil) } else { uyar(.yazilamadi) }
    }

    private func uyar(_ yeni: Uyari) {
        uyari = yeni
        notOdakta = false
        tutarOdakta = yeni == .tutar
        UIAccessibility.post(notification: .announcement, argument: yeni.yazi)
    }
}
