import Foundation

/// Sıkıştırmadan ZIP yazar; .xlsx, içinde birkaç XML duran bir ZIP'tir.
struct ZipDosyasi {
    private var icerik = Data()
    private var dizin = Data()
    private var adet = 0

    mutating func ekle(_ ad: String, _ veri: Data) {
        let yer = icerik.count
        // Gereken sürüm, bayrak (adlar UTF-8), yöntem (sıkıştırmasız), saat ve tarih (1 Ocak 1980), sağlama, iki boy, ad boyu, ek alan
        var ortak = Data()
        ortak.kucuktenBuyuge(20, 2)
        ortak.kucuktenBuyuge(0x0800, 2)
        ortak.kucuktenBuyuge(0, 2)
        ortak.kucuktenBuyuge(0, 2)
        ortak.kucuktenBuyuge(0x0021, 2)
        ortak.kucuktenBuyuge(Int(Self.saglama(veri)), 4)
        ortak.kucuktenBuyuge(veri.count, 4)
        ortak.kucuktenBuyuge(veri.count, 4)
        ortak.kucuktenBuyuge(ad.utf8.count, 2)
        ortak.kucuktenBuyuge(0, 2)

        icerik.kucuktenBuyuge(0x0403_4B50, 4)
        icerik += ortak + Data(ad.utf8) + veri

        dizin.kucuktenBuyuge(0x0201_4B50, 4)
        dizin.kucuktenBuyuge(20, 2)
        dizin += ortak
        // Açıklama boyu, disk, iç ve dış özellikler
        dizin.kucuktenBuyuge(0, 2)
        dizin.kucuktenBuyuge(0, 2)
        dizin.kucuktenBuyuge(0, 2)
        dizin.kucuktenBuyuge(0, 4)
        dizin.kucuktenBuyuge(yer, 4)
        dizin += Data(ad.utf8)
        adet += 1
    }

    var veri: Data {
        var son = Data()
        son.kucuktenBuyuge(0x0605_4B50, 4)
        son.kucuktenBuyuge(0, 2)
        son.kucuktenBuyuge(0, 2)
        son.kucuktenBuyuge(adet, 2)
        son.kucuktenBuyuge(adet, 2)
        son.kucuktenBuyuge(dizin.count, 4)
        son.kucuktenBuyuge(icerik.count, 4)
        son.kucuktenBuyuge(0, 2)
        return icerik + dizin + son
    }

    /// CRC-32
    static func saglama(_ veri: Data) -> UInt32 {
        ~veri.reduce(~UInt32(0)) { tablo[Int(($0 ^ UInt32($1)) & 0xFF)] ^ ($0 >> 8) }
    }

    private static let tablo: [UInt32] = (0..<256).map { i in
        (0..<8).reduce(UInt32(i)) { c, _ in c & 1 == 1 ? 0xEDB8_8320 ^ (c >> 1) : c >> 1 }
    }
}

private extension Data {
    mutating func kucuktenBuyuge(_ sayi: Int, _ bayt: Int) {
        for i in 0..<bayt { append(UInt8(truncatingIfNeeded: sayi >> (8 * i))) }
    }
}
