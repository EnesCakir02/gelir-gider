import Combine
import Foundation

/// Uygulamanın tüm verisi. Ana iş parçacığında kullanılır.
/// Dosyaya yazılamayan değişiklik ekranda da görünmez.
final class Depo: ObservableObject {
    enum Durum: Equatable {
        case hazir
        /// Telefon kilitliyken açılmış olabilir; yeniden denenir.
        case okunamadi
        case bozuk
        case yeniSurum
    }

    @Published private(set) var veri = Veri()
    @Published private(set) var durum = Durum.hazir
    private let dosya: VeriDosyasi

    init(klasor: URL) {
        dosya = VeriDosyasi(klasor: klasor)
        yukle()
    }

    func yukle() {
        do {
            veri = try dosya.oku() ?? Veri()
            durum = .hazir
        } catch VeriHatasi.bozuk {
            durum = .bozuk
        } catch VeriHatasi.yeniSurum {
            durum = .yeniSurum
        } catch {
            durum = .okunamadi
        }
    }

    /// Yeni kaydı ekler, aynı kimlikli kaydı değiştirir. Yazılamadıysa false.
    func kaydet(_ kayit: Kayit) -> Bool {
        degistir { veri in
            if let yer = veri.kayitlar.firstIndex(where: { $0.id == kayit.id }) {
                veri.kayitlar[yer] = kayit
            } else {
                veri.kayitlar.append(kayit)
            }
        }
    }

    func sil(_ id: UUID) -> Bool {
        degistir { $0.kayitlar.removeAll { $0.id == id } }
    }

    /// Tekrarlayan kayıtların günü gelenlerini ekler; gelmediyse dosyaya dokunmaz. Yazılamazsa sonraki açılışta yine dener.
    func gunuGelenleriEkle(_ bugun: Gun) {
        guard veri.tekrarlar.contains(where: { !$0.gunuGelenler(bugun).isEmpty }) else { return }
        _ = degistir { $0.tekrarlariEkle(bugun) }
    }

    /// Yalnızca bozuk dosyada: eskisini kenara alıp boş başlar.
    func bosBasla() {
        guard durum == .bozuk else { return }
        try? dosya.kenaraAl()
        yukle()
    }

    /// Değişikliği dosyaya yazar; yazılamazsa hiçbir şey değişmez ve false döner.
    func degistir(_ is_: (inout Veri) -> Void) -> Bool {
        guard durum == .hazir else { return false }
        var yeni = veri
        is_(&yeni)
        do { try dosya.yaz(yeni) } catch { return false }
        veri = yeni
        return true
    }
}
