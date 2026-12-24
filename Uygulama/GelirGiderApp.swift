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

/// Ay ekranının üstünde açılan pencereler.
enum Pencere: Identifiable {
    case ekle(Gun)
    case duzenle(Kayit)
    case ekstre(URL?)
    case ekstreler

    var id: String {
        switch self {
        case .ekle: return "ekle"
        case .duzenle(let kayit): return kayit.id.uuidString
        case .ekstre(let url): return "ekstre \(url?.absoluteString ?? "")"
        case .ekstreler: return "ekstreler"
        }
    }
}

struct KokView: View {
    @StateObject private var depo: Depo
    @Environment(\.scenePhase) private var sahne
    @State private var bugun = Gun.bugun
    @State private var ay = Gun.bugun.ayi
    @State private var yol: [KayitListesi] = []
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
                    case .ekle(let gun): KayitFormu(gun: gun, bitti: kaydedildi)
                    case .duzenle(let kayit):
                        if let kaynak = kayit.kaynak {
                            EkstreKaydiFormu(kayit: kayit, kaynak: kaynak) { self.pencere = nil }
                        } else {
                            KayitFormu(eski: kayit, bitti: kaydedildi)
                        }
                    case .ekstre(let url): EkstreView(ilk: url, bitti: kaydedildi)
                    case .ekstreler: EkstrelerView()
                    }
                }
                .environmentObject(depo)
            }
            .onOpenURL { pencere = .ekstre($0) }
            .onChange(of: sahne) { yeni in
                if yeni == .active { oneGeldi() }
            }
            #if DEBUG
            .onAppear(perform: ornekEkran)
            #endif
    }

    @ViewBuilder
    private var icerik: some View {
        switch depo.durum {
        case .hazir:
            NavigationStack(path: $yol) {
                AyView(ay: $ay, bugun: bugun) { pencere = $0 }
                    .navigationDestination(for: KayitListesi.self) { liste in
                        KayitlarView(liste: liste) { pencere = .duzenle($0) }
                    }
            }
        case .okunamadi:
            Bilgi(baslik: "Kayıtlar açılamadı", yazi: "Kayıtların duruyor ama şu anda okunamıyor. Telefonun kilidi açıkken yeniden dene.", dugme: "Yeniden dene") { depo.yukle() }
        case .bozuk:
            Bilgi(baslik: "Kayıt dosyası bozulmuş", yazi: "Kayıtların durduğu dosya okunamıyor. Boş başlarsan bu dosya silinmez, telefonda ayrı durur.", dugme: "Boş başla") { depo.bosBasla() }
        case .yeniSurum:
            Bilgi(baslik: "Uygulama eski kaldı", yazi: "Kayıtlarını uygulamanın daha yeni bir sürümü yazmış. Yeni sürümü yükleyince açılırlar; kayıtların duruyor.", dugme: "Yeniden dene") { depo.yukle() }
        }
    }

    private func kaydedildi(_ kayitAyi: Ay?) {
        pencere = nil
        guard let kayitAyi, kayitAyi != ay else { return }
        yol = []
        ay = kayitAyi
    }

    /// Uygulama günlerce açık kalmış olabilir.
    private func oneGeldi() {
        if depo.durum == .okunamadi { depo.yukle() }
        let yeni = Gun.bugun
        if ay == bugun.ayi { ay = yeni.ayi }
        bugun = yeni
    }

    #if DEBUG
    /// Ekran görüntüleri için: -ekran form | duzenle | islem | kategori | gelir | ekstre | ekstreler
    private func ornekEkran() {
        switch UserDefaults.standard.string(forKey: "ekran") {
        case "form": pencere = .ekle(bugun)
        case "duzenle": pencere = depo.veri.kayitlar.first { $0.nakit }.map(Pencere.duzenle)
        case "islem": pencere = depo.veri.kayitlar.first { $0.kaynak?.taksit != nil }.map(Pencere.duzenle)
        case "ekstreler": pencere = .ekstreler
        case "kategori": yol = [KayitListesi(ay: ay, secim: .kategori("market"))]
        case "gelir": yol = [KayitListesi(ay: ay, secim: .gelir)]
        case "ekstre": pencere = .ekstre(UserDefaults.standard.string(forKey: "dosya").map { URL(fileURLWithPath: $0) })
        default: break
        }
    }
    #endif
}
