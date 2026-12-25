import SwiftUI
import UniformTypeIdentifiers

/// Yedek alma, geri yükleme ve Excel'e aktarma. Dosyalar yalnızca kullanıcının seçtiği yere gider.
struct YedekView: View {
    private struct Dosya: Identifiable {
        let url: URL
        var id: URL { url }
    }

    @EnvironmentObject private var depo: Depo
    let bugun: Gun
    @State private var paylasilan: Dosya?
    @State private var secici = false
    @State private var yedek: Veri?
    @State private var geriSor = false
    @State private var uyari = (baslik: "", yazi: "")
    @State private var uyar = false

    var body: some View {
        List {
            Section {
                Button("Yedek al") { paylas("Gelir Gider yedeği", "json") { try VeriDosyasi.kodla(depo.veri) } }
                    .disabled(kayitYok && depo.veri.tekrarlar.isEmpty)
            } footer: {
                Text("Kayıtların yalnızca bu telefonda durur, uygulamayı silersen onlar da silinir. Yedek dosyası hepsini geri getirir. Dosya şifresizdir, güvendiğin bir yere kaydet.")
            }
            .listRowBackground(Color.yuzey)
            Section {
                Button("Yedeği geri yükle") { secici = true }
            } footer: {
                Text("Yedekteki kayıtlar telefondakilerin yerine geçer. Önce sorulur.")
            }
            .listRowBackground(Color.yuzey)
            Section {
                Button("Excel'e aktar") { paylas("Gelir Gider", "xlsx") { ExcelTablosu.olustur(depo.veri) } }.disabled(kayitYok)
            } footer: {
                Text("Bütün işlemleri ve ayların toplamlarını tablo olarak yazar. Bu dosya geri yüklenemez.")
            }
            .listRowBackground(Color.yuzey)
        }
        .listeGorunumu("Yedek ve Excel")
        .fileImporter(isPresented: $secici, allowedContentTypes: [.json]) { sonuc in
            #if DEBUG
            NSLog("SECICI yedek: %@", String(describing: sonuc))
            #endif
            if case .success(let url) = sonuc { ac(url) }
        }
        .sheet(item: $paylasilan, onDismiss: paylasilaniSil) { dosya in
            PaylasPenceresi(url: dosya.url) { paylasilan = nil }
                .presentationDetents([.medium, .large])
                .ignoresSafeArea()
        }
        .confirmationDialog("Yedek geri yüklensin mi?", isPresented: $geriSor, titleVisibility: .visible, presenting: yedek) { yedek in
            Button("Geri yükle", role: .destructive) { geriYukle(yedek) }
            Button("Vazgeç", role: .cancel) {}
        } message: { yedek in
            Text(sorusu(yedek))
        }
        .alert(uyari.baslik, isPresented: $uyar) {} message: { Text(uyari.yazi) }
        #if DEBUG
        .onAppear {
            if let yol = UserDefaults.standard.string(forKey: "yedek") { ac(URL(fileURLWithPath: yol)) }
        }
        #endif
    }

    private var kayitYok: Bool { depo.veri.kayitlar.isEmpty }

    // MARK: Paylaşma

    private static var paylasKlasoru: URL { FileManager.default.temporaryDirectory.appendingPathComponent("Paylas") }

    /// Dosyayı geçici klasöre yazar ve paylaş penceresini açar; pencere kapanınca dosya silinir.
    private func paylas(_ ad: String, _ uzanti: String, _ icerik: () throws -> Data) {
        paylasilaniSil()
        let tarih = String(format: "%04d-%02d-%02d", bugun.yil, bugun.ay, bugun.gun)
        let url = Self.paylasKlasoru.appendingPathComponent("\(ad) \(tarih).\(uzanti)")
        do {
            try FileManager.default.createDirectory(at: Self.paylasKlasoru, withIntermediateDirectories: true)
            try icerik().write(to: url, options: [.atomic, .completeFileProtection])
            paylasilan = Dosya(url: url)
        } catch {
            goster("Dosya hazırlanamadı", "Telefonda boş yer olduğuna bakıp yeniden dene.")
        }
    }

    private func paylasilaniSil() { try? FileManager.default.removeItem(at: Self.paylasKlasoru) }

    // MARK: Geri yükleme

    private func ac(_ url: URL) {
        let izin = url.startAccessingSecurityScopedResource()
        defer { if izin { url.stopAccessingSecurityScopedResource() } }
        guard let icerik = try? Data(contentsOf: url) else {
            return goster("Dosya açılamadı", "Dosyalar uygulamasında indirilmiş olduğundan emin ol.")
        }
        do {
            yedek = try VeriDosyasi.coz(icerik)
            geriSor = true
        } catch VeriHatasi.yeniSurum {
            goster("Uygulama eski kaldı", "Bu yedeği uygulamanın daha yeni bir sürümü yazmış. Önce uygulamayı yenile. Kayıtların değişmedi.")
        } catch {
            goster("Bu dosya yedek değil", "Yedek al ile yazılmış dosyayı seç. Kayıtların değişmedi.")
        }
    }

    private func sorusu(_ yedek: Veri) -> String {
        "Yedekte \(yedek.kayitlar.count) kayıt var" + (yedek.kayitlar.map(\.tarih).max().map { ", sonuncusu \(Bicim.gun($0))." } ?? ".")
            + (kayitYok ? "" : " Telefondaki \(depo.veri.kayitlar.count) kaydın yerine geçer. Bu geri alınamaz.")
    }

    private func geriYukle(_ yedek: Veri) {
        let yazildi = depo.degistir { veri in
            veri = yedek
            veri.tekrarlariEkle(bugun)
        }
        if yazildi {
            goster("Yedek geri yüklendi", "Telefonda şimdi \(depo.veri.kayitlar.count) kayıt var.")
        } else {
            goster("Geri yüklenemedi", "Hiçbir şey değişmedi. Telefonda boş yer olduğuna bakıp yeniden dene.")
        }
    }

    private func goster(_ baslik: String, _ yazi: String) {
        uyari = (baslik, yazi)
        uyar = true
    }
}

private struct PaylasPenceresi: UIViewControllerRepresentable {
    let url: URL
    let bitti: () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let pencere = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        pencere.completionWithItemsHandler = { _, _, _, _ in bitti() }
        return pencere
    }

    func updateUIViewController(_ pencere: UIActivityViewController, context: Context) {}
}
