import SwiftUI

@main
struct GelirGiderApp: App {
    var body: some Scene {
        WindowGroup {
            KokView(depo: Self.depo())
                .environment(\.locale, Bicim.tr)
                .tint(Color.murekkep)
        }
    }

    private static func depo() -> Depo {
        #if DEBUG
        if let ornek = UserDefaults.standard.string(forKey: "ornek") { return Ornek.depo(ornek) }
        #endif
        let destek = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let klasor = destek.appendingPathComponent("Kayitlar")
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "bosalt") { try? FileManager.default.removeItem(at: klasor) }
        #endif
        return Depo(klasor: klasor)
    }
}

/// Sekmelerin üstünde açılan pencereler.
enum Pencere: Identifiable {
    case ekle(Gun)
    case duzenle(Kayit)
    case tekrarEkle
    case tekrar(Tekrar)
    case ekstre(URL?)
    case ekstreler

    var id: String {
        switch self {
        case .ekle: return "ekle"
        case .duzenle(let kayit): return kayit.id.uuidString
        case .tekrarEkle: return "tekrarEkle"
        case .tekrar(let tekrar): return tekrar.id.uuidString
        case .ekstre(let url): return "ekstre \(url?.absoluteString ?? "")"
        case .ekstreler: return "ekstreler"
        }
    }
}

struct KokView: View {
    enum Sekme { case ay, yil, ayarlar }

    @StateObject private var depo: Depo
    @Environment(\.scenePhase) private var sahne
    @State private var bugun = Gun.bugun
    @State private var ay = Gun.bugun.ayi
    @State private var yil = Gun.bugun.yil
    @State private var yilBolumu = YilView.Bolum.aylar
    @State private var sekme = Sekme.ay
    @State private var ayYolu: [KayitListesi] = []
    @State private var yilYolu: [KayitListesi] = []
    @State private var ayarYolu: [AyarSayfasi] = []
    @State private var pencere: Pencere?

    init(depo: @autoclosure @escaping () -> Depo) {
        _depo = StateObject(wrappedValue: depo())
    }

    var body: some View {
        icerik
            .environmentObject(depo)
            .sheet(item: $pencere) { pencere in
                Group {
                    switch pencere {
                    case .ekle(let gun): KayitFormu(.yeni(gun, tekrarli: false), bitti: kaydedildi)
                    case .tekrarEkle: KayitFormu(.yeni(bugun, tekrarli: true)) { _ in self.pencere = nil }
                    case .tekrar(let tekrar): KayitFormu(.tekrar(tekrar)) { _ in self.pencere = nil }
                    case .duzenle(let kayit):
                        if let kaynak = kayit.kaynak {
                            EkstreKaydiFormu(kayit: kayit, kaynak: kaynak) { self.pencere = nil }
                        } else {
                            // Yıl ekranındaki listede kalınır.
                            KayitFormu(.kayit(kayit)) { kaydedildi(sekme == .ay ? $0 : nil) }
                        }
                    case .ekstre(let url): EkstreView(ilk: url, bitti: kaydedildi)
                    case .ekstreler:
                        NavigationStack {
                            EkstrelerView().toolbar { ToolbarItem(placement: .cancellationAction) { Button("Kapat") { self.pencere = nil } } }
                        }
                    }
                }
                .environmentObject(depo)
            }
            .onOpenURL { pencere = .ekstre($0) }
            .onChange(of: sahne) { yeni in
                if yeni == .active { oneGeldi() }
            }
            .onChange(of: depo.durum) { _ in depo.gunuGelenleriEkle(bugun) }
            .onAppear { depo.gunuGelenleriEkle(bugun) }
            #if DEBUG
            .onAppear(perform: ornekEkran)
            #endif
    }

    @ViewBuilder
    private var icerik: some View {
        switch depo.durum {
        case .hazir:
            TabView(selection: $sekme) {
                NavigationStack(path: $ayYolu) {
                    AyView(ay: $ay, bugun: bugun) { pencere = $0 }
                        .navigationDestination(for: KayitListesi.self) { liste in
                            KayitlarView(liste: liste) { pencere = .duzenle($0) }
                        }
                }
                .sekme("Ay", "rectangle.split.2x1.fill", .ay)
                NavigationStack(path: $yilYolu) {
                    YilView(yil: $yil, bolum: $yilBolumu, bugun: bugun) { secilen in
                        ay = secilen
                        ayYolu = []
                        sekme = .ay
                    }
                    .navigationDestination(for: KayitListesi.self) { liste in
                        KayitlarView(liste: liste) { pencere = .duzenle($0) }
                    }
                }
                .sekme("Yıl", "align.horizontal.left.fill", .yil)
                NavigationStack(path: $ayarYolu) {
                    AyarlarView().navigationDestination(for: AyarSayfasi.self, destination: ayarSayfasi)
                }
                .sekme("Ayarlar", "slider.horizontal.3", .ayarlar)
            }
        case .okunamadi:
            Bilgi(baslik: "Kayıtlar açılamadı", yazi: "Kayıtların duruyor ama şu anda okunamıyor. Telefonun kilidi açıkken yeniden dene.", dugme: "Yeniden dene") { depo.yukle() }
        case .bozuk:
            Bilgi(baslik: "Kayıt dosyası bozulmuş", yazi: "Kayıtların durduğu dosya okunamıyor. Boş başlarsan bu dosya silinmez, telefonda ayrı durur.", dugme: "Boş başla") { depo.bosBasla() }
        case .yeniSurum:
            Bilgi(baslik: "Uygulama eski kaldı", yazi: "Kayıtlarını uygulamanın daha yeni bir sürümü yazmış. Yeni sürümü yükleyince açılırlar; kayıtların duruyor.", dugme: "Yeniden dene") { depo.yukle() }
        }
    }

    @ViewBuilder
    private func ayarSayfasi(_ sayfa: AyarSayfasi) -> some View {
        switch sayfa {
        case .tekrarlar: TekrarlarView { pencere = $0 }
        case .ekstreler: EkstrelerView()
        case .kategoriler: KategorilerView()
        case .kategori(let kategori): KategoriView(kategori)
        case .yeniKategori(let tur): KategoriView(yeni: tur)
        case .isyerleri: IsyerleriView()
        case .isyeri(let isyeri): IsyeriView(isyeri: isyeri)
        case .yedek: YedekView(bugun: bugun)
        }
    }

    private func kaydedildi(_ kayitAyi: Ay?) {
        pencere = nil
        guard let kayitAyi else { return }
        // Paylaş menüsünden gelen ekstre başka sekmedeyken de açılır.
        sekme = .ay
        guard kayitAyi != ay else { return }
        ayYolu = []
        ay = kayitAyi
    }

    /// Uygulama günlerce açık kalmış olabilir.
    private func oneGeldi() {
        if depo.durum == .okunamadi { depo.yukle() }
        let yeni = Gun.bugun
        if ay == bugun.ayi { ay = yeni.ayi }
        if yil == bugun.yil { yil = yeni.yil }
        bugun = yeni
        depo.gunuGelenleriEkle(yeni)
    }

    #if DEBUG
    /// Ekran görüntüleri için: -ekran form | tekrar-form | duzenle | tekrar | islem | kategori | gelir | ekstre | ekstreler
    /// yil | yil-kategoriler | yil-kategori | ayarlar | tekrarlar | kategoriler | isyerleri | isyeri | yedek
    private func ornekEkran() {
        switch UserDefaults.standard.string(forKey: "ekran") {
        case "form": pencere = .ekle(bugun)
        case "tekrar-form": pencere = .tekrarEkle
        case "tekrar": pencere = depo.veri.tekrarlar.first.map(Pencere.tekrar)
        case "yil": sekme = .yil
        case "yil-kategoriler": (sekme, yilBolumu) = (.yil, .kategoriler)
        case "yil-kategori": (sekme, yilYolu) = (.yil, [KayitListesi(donem: .yil(yil), secim: .kategori("market"))])
        case "ayarlar": sekme = .ayarlar
        case "tekrarlar": (sekme, ayarYolu) = (.ayarlar, [.tekrarlar])
        case "kategoriler": (sekme, ayarYolu) = (.ayarlar, [.kategoriler])
        case "isyerleri": (sekme, ayarYolu) = (.ayarlar, [.isyerleri])
        case "isyeri": (sekme, ayarYolu) = (.ayarlar, [.isyeri("KOSE KAHVE")])
        case "yedek": (sekme, ayarYolu) = (.ayarlar, [.yedek])
        case "duzenle": pencere = depo.veri.kayitlar.first { $0.nakit }.map(Pencere.duzenle)
        case "islem": pencere = depo.veri.kayitlar.first { $0.kaynak?.taksit != nil }.map(Pencere.duzenle)
        case "ekstreler": pencere = .ekstreler
        case "kategori": ayYolu = [KayitListesi(donem: .ay(ay), secim: .kategori("market"))]
        case "gelir": ayYolu = [KayitListesi(donem: .ay(ay), secim: .gelir)]
        case "ekstre": pencere = .ekstre(UserDefaults.standard.string(forKey: "dosya").map { URL(fileURLWithPath: $0) })
        default: break
        }
    }
    #endif
}

private extension View {
    func sekme(_ ad: String, _ simge: String, _ sekme: KokView.Sekme) -> some View {
        tabItem { Label(ad, systemImage: simge) }
            .tag(sekme)
            .toolbarBackground(Color.zemin, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
    }
}
