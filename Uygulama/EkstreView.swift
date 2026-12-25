import SwiftUI
import UniformTypeIdentifiers

/// Kart ekstresini seçtirir, okur ve Kontrol ekranına verir. PDF'i ve şifresini saklamaz.
struct EkstreView: View {
    let ilk: URL?
    /// Kaydedilen ekstrenin ayı; vazgeçilince nil.
    let bitti: (Ay?) -> Void
    @EnvironmentObject private var depo: Depo
    private enum Durum {
        case bos
        case okunuyor
        case okundu(EkstreTaslagi)
        case okunamadi(String)
    }

    @State private var durum = Durum.bos
    @State private var secici = false
    @State private var sifreSor = false
    @State private var sifre = ""
    @State private var sifreYanlis = false
    /// Yalnızca şifre beklerken tutulur.
    @State private var bekleyen: Data?

    var body: some View {
        NavigationStack {
            icerik
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.zemin.ignoresSafeArea())
                .foregroundStyle(Color.murekkep)
                .navigationTitle(okundu ? "" : "Ekstre")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { bitti(nil) } }
                }
        }
        .interactiveDismissDisabled(okundu)
        .fileImporter(isPresented: $secici, allowedContentTypes: [.pdf]) { sonuc in
            #if DEBUG
            NSLog("SECICI ekstre: %@", String(describing: sonuc))
            #endif
            if case .success(let url) = sonuc { ac(url) }
        }
        .onAppear {
            if case .bos = durum, let ilk { ac(ilk) }
        }
        .alert(sifreYanlis ? "Şifre tutmadı" : "Bu PDF şifreli", isPresented: $sifreSor) {
            SecureField("Şifre", text: $sifre)
            Button("Aç") { if let bekleyen { oku(bekleyen, sifre: sifre) } }
            Button("Vazgeç", role: .cancel) {
                bekleyen = nil
                sifre = ""
                durum = .bos
            }
        } message: {
            Text("Bankanın bu PDF için verdiği şifreyi yaz. Şifre saklanmaz.")
        }
    }

    @ViewBuilder
    private var icerik: some View {
        switch durum {
        case .bos:
            Bilgi(baslik: "Kart ekstreni yükle", yazi: "Akbank kart ekstrenin PDF'ini seç. İşlemler kategorilerine ayrılır, sen bakıp Kaydet'e basınca ay hesabına girer.\n\nPDF saklanmaz, hiçbir yere gönderilmez.", dugme: "Ekstre seç") { secici = true }
        case .okunuyor:
            ProgressView("Okunuyor")
        case .okunamadi(let neden):
            Bilgi(baslik: "Bu PDF okunamadı", yazi: neden, dugme: "Başka PDF seç") { secici = true }
        case .okundu(let taslak):
            KontrolView(taslak: taslak, bitti: bitti)
        }
    }

    private var okundu: Bool {
        if case .okundu = durum { return true }
        return false
    }

    private func ac(_ url: URL) {
        let izin = url.startAccessingSecurityScopedResource()
        defer { if izin { url.stopAccessingSecurityScopedResource() } }
        guard let veri = try? Data(contentsOf: url) else {
            durum = .okunamadi("Dosya açılamadı. Dosyalar uygulamasında indirilmiş olduğundan emin ol.")
            return
        }
        sifreYanlis = false
        oku(veri, sifre: nil)
    }

    private func oku(_ veri: Data, sifre denenen: String?) {
        durum = .okunuyor
        bekleyen = nil
        sifre = ""
        Task {
            let sonuc = await Task.detached { Result { try KartEkstresi.oku(veri, sifre: denenen) } }.value
            switch sonuc {
            case .success(let ekstre):
                durum = .okundu(EkstreTaslagi(ekstre, depo.veri))
            case .failure(PdfHatasi.sifreGerek):
                bekleyen = veri
                sifreYanlis = denenen != nil
                sifreSor = true
            case .failure(let hata):
                durum = .okunamadi(Self.aciklama(hata))
            }
        }
    }

    private static func aciklama(_ hata: Error) -> String {
        switch hata {
        case PdfHatasi.yaziYok:
            return "PDF'te yazı yok, sayfalar resim olarak kaydedilmiş."
        case EkstreHatasi.kartDegil(let eksik):
            return "Akbank kart ekstresine benzemiyor. Bulunamayan: \(eksik.joined(separator: ", ")).\n\nHesap ekstresi bu sürümde henüz okunmuyor."
        default:
            return "Dosya bozuk ya da PDF değil."
        }
    }
}
