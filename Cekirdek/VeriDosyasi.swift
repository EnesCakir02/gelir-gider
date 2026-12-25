import Foundation

enum VeriHatasi: Error, Equatable {
    /// İçi anlaşılmıyor.
    case bozuk
    /// Uygulamanın daha yeni bir sürümü yazmış.
    case yeniSurum
}

/// Bütün kayıtların durduğu tek JSON dosyası.
struct VeriDosyasi {
    let klasor: URL
    var adres: URL { klasor.appendingPathComponent("kayitlar.json") }

    /// Dosya hiç yoksa nil; okunamayan dosya "yok" sayılmaz, hata olur.
    func oku() throws -> Veri? {
        let icerik: Data
        do {
            icerik = try Data(contentsOf: adres)
        } catch let hata as CocoaError where hata.code == .fileReadNoSuchFile {
            return nil
        }
        return try Self.coz(icerik)
    }

    /// Kayıt dosyasının ya da yedeğin içi; ikisi aynı biçimdedir.
    static func coz(_ icerik: Data) throws -> Veri {
        struct Surum: Decodable { let surum: Int }
        let okuyucu = JSONDecoder()
        guard let s = try? okuyucu.decode(Surum.self, from: icerik) else { throw VeriHatasi.bozuk }
        guard s.surum <= Veri.guncelSurum else { throw VeriHatasi.yeniSurum }
        guard let veri = try? okuyucu.decode(Veri.self, from: icerik) else { throw VeriHatasi.bozuk }
        return veri
    }

    static func kodla(_ veri: Veri) throws -> Data {
        let yazici = JSONEncoder()
        yazici.outputFormatting = .sortedKeys
        return try yazici.encode(veri)
    }

    func yaz(_ veri: Veri) throws {
        var klasor = klasor
        try FileManager.default.createDirectory(at: klasor, withIntermediateDirectories: true)
        // Dosya her yazmada yenisiyle değiştiği için yedek dışı işareti klasörde durur.
        var ozellik = URLResourceValues()
        ozellik.isExcludedFromBackup = true
        try klasor.setResourceValues(ozellik)

        #if os(iOS)
        let secenek: Data.WritingOptions = [.atomic, .completeFileProtection]
        #else
        let secenek: Data.WritingOptions = .atomic
        #endif
        try Self.kodla(veri).write(to: adres, options: secenek)
    }

    /// Bozuk dosyayı silmeden yoldan çeker.
    func kenaraAl() throws {
        let ad = "kayitlar-bozuk-\(Int(Date().timeIntervalSince1970)).json"
        try FileManager.default.moveItem(at: adres, to: klasor.appendingPathComponent(ad))
    }
}
