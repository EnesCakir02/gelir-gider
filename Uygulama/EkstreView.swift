import SwiftUI
import UniformTypeIdentifiers

/// Kart ekstresini açar, işlemleri ve toplam kontrolünü gösterir. Hiçbir şey saklamaz.
struct EkstreView: View {
    let ilk: URL?
    @Environment(\.dismiss) private var kapat
    private enum Durum {
        case bos
        case okunuyor
        case okundu(KartEkstresi)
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
                .navigationTitle("Ekstre")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Kapat") { kapat() } }
                    ToolbarItem(placement: .primaryAction) {
                        if case .okundu = durum { Button("Başka ekstre") { secici = true } }
                    }
                }
        }
        .fileImporter(isPresented: $secici, allowedContentTypes: [.pdf]) { sonuc in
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
            Bilgi(baslik: "Kart ekstreni aç", yazi: "Akbank kart ekstrenin PDF'ini seç. Okuyucunun bulduğu işlemleri ekstreyle karşılaştır.\n\nBu sürüm ekstreyi yalnızca okur; işlemler ay hesabına henüz girmez. Hiçbir yere gönderilmez.", dugme: "Ekstre seç") { secici = true }
        case .okunuyor:
            ProgressView("Okunuyor")
        case .okunamadi(let neden):
            Bilgi(baslik: "Bu PDF okunamadı", yazi: neden, dugme: "Başka PDF seç") { secici = true }
        case .okundu(let ekstre):
            SonucView(ekstre: ekstre)
        }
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
                durum = .okundu(ekstre)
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

private struct SonucView: View {
    let ekstre: KartEkstresi

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Label(
                        ekstre.tutuyor ? "Toplam ekstreyle tutuyor" : "Toplam tutmuyor",
                        systemImage: ekstre.tutuyor ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
                    )
                    .font(.title3.weight(.bold))
                    .foregroundStyle(ekstre.tutuyor ? Color.murekkep : Color.kiremit)
                    if !ekstre.tutuyor { Text(neden).foregroundStyle(Color.soluk) }
                }
                .padding(.vertical, 4)
                satir("İşlem sayısı", "\(ekstre.islemler.count)")
                satir("Önceki bakiye", Bicim.tl(ekstre.oncekiBakiye))
                satir("Harcamalar", Bicim.tl(toplam { $0 > 0 }))
                satir("Ödeme ve iadeler", Bicim.tl(toplam { $0 < 0 }))
                satir("Dönem borcu", Bicim.tl(ekstre.donemBorcu))
                satir("Hesap kesim", Bicim.gun(ekstre.kesim))
            }
            .listRowBackground(Color.yuzey)

            if !ekstre.okunamayan.isEmpty {
                Section("Okunamayan satırlar") {
                    ForEach(Array(ekstre.okunamayan.enumerated()), id: \.offset) { Text($0.element) }
                }
                .listRowBackground(Color.yuzey)
            }

            Section("İşlemler") {
                ForEach(Array(ekstre.islemler.enumerated()), id: \.offset) { IslemSatiri(islem: $0.element) }
            }
            .listRowBackground(Color.yuzey)
        }
        .scrollContentBackground(.hidden)
    }

    private var neden: String {
        if ekstre.fark != 0 { return "Okunan işlemlerle dönem borcu arasında \(Bicim.tl(abs(ekstre.fark))) fark var." }
        if ekstre.genelToplam != ekstre.donemBorcu { return "Ekstredeki Genel Toplam, Dönem Borcu'ndan farklı." }
        return "Bazı satırlar okunamadı."
    }

    private func toplam(_ kosul: (Int) -> Bool) -> Int {
        ekstre.islemler.map(\.tutar).filter(kosul).reduce(0, +)
    }

    private func satir(_ ad: String, _ deger: String) -> some View {
        LabeledContent {
            Text(deger).monospacedDigit().foregroundStyle(Color.murekkep)
        } label: {
            Text(ad).foregroundStyle(Color.soluk)
        }
    }
}

private struct IslemSatiri: View {
    let islem: Islem

    var body: some View {
        TutarSatiri(tutar: Bicim.tl(islem.tutar)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(islem.aciklama)
                Text(ayrinti).font(.footnote).foregroundStyle(Color.soluk)
            }
        }
    }

    private var ayrinti: String {
        [
            islem.tarihsiz ? "Tarihi yazmıyor, hesap kesim günü alındı" : Bicim.gun(islem.tarih),
            islem.taksit.map { "\($0.sira)/\($0.adet) taksit, toplamı \(Bicim.tl($0.toplam))" },
            islem.kart.map { "kart \($0)" },
        ].compactMap { $0 }.joined(separator: ", ")
    }
}
