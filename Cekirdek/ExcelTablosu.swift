import Foundation

/// Kayıtları Excel'de açılan bir tabloya (.xlsx) yazar. Tutarlar sayı, günler tarih olarak durur; süzülüp toplanabilir.
enum ExcelTablosu {
    private enum Hucre {
        case bos
        case baslik(String)
        case yazi(String)
        case tutar(Int)
        case gun(Gun)
    }

    private struct Sayfa {
        let ad: String
        let genislikler: [Int]
        let satirlar: [[Hucre]]
    }

    static func olustur(_ veri: Veri) -> Data {
        let sayfalar = [islemler(veri), aylar(veri)]
        var yazilar = Yazilar()
        var zip = ZipDosyasi()
        func ekle(_ ad: String, _ xml: String) { zip.ekle(ad, Data((#"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>"# + "\n" + xml).utf8)) }

        ekle("[Content_Types].xml", """
            <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">\
            <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>\
            <Default Extension="xml" ContentType="application/xml"/>\
            <Override PartName="/xl/workbook.xml" ContentType="\(tur).sheet.main+xml"/>\
            \(sayfalar.indices.map { #"<Override PartName="/xl/worksheets/sheet\#($0 + 1).xml" ContentType="\#(tur).worksheet+xml"/>"# }.joined())\
            <Override PartName="/xl/styles.xml" ContentType="\(tur).styles+xml"/>\
            <Override PartName="/xl/sharedStrings.xml" ContentType="\(tur).sharedStrings+xml"/></Types>
            """)
        ekle("_rels/.rels", baglar([("officeDocument", "xl/workbook.xml")]))
        ekle("xl/workbook.xml", """
            <workbook xmlns="\(ana)" xmlns:r="\(iliski)"><bookViews><workbookView/></bookViews><sheets>\
            \(sayfalar.indices.map { #"<sheet name="\#(kacis(sayfalar[$0].ad))" sheetId="\#($0 + 1)" r:id="rId\#($0 + 1)"/>"# }.joined())\
            </sheets></workbook>
            """)
        ekle("xl/_rels/workbook.xml.rels", baglar(sayfalar.indices.map { ("worksheet", "worksheets/sheet\($0 + 1).xml") } + [("styles", "styles.xml"), ("sharedStrings", "sharedStrings.xml")]))
        ekle("xl/styles.xml", bicimler)
        for (i, sayfa) in sayfalar.enumerated() { ekle("xl/worksheets/sheet\(i + 1).xml", xml(sayfa, &yazilar)) }
        ekle("xl/sharedStrings.xml", yazilar.xml)
        return zip.veri
    }

    // MARK: Sayfalar

    private static func islemler(_ veri: Veri) -> Sayfa {
        let basliklar = ["Tarih", "Tür", "Kategori", "Açıklama", "Not", "Tutar (TL)", "Ödeme", "Taksit", "Alışveriş günü", "Nereden"]
        let satirlar = veri.kayitlar.enumerated().sorted { ($0.element.tarih, $0.offset) < ($1.element.tarih, $1.offset) }.map { _, k -> [Hucre] in
            let sayilmaz = k.kategori == Kategori.sayilmaz
            let tur = sayilmaz ? "Gider sayılmaz" : k.tur == .gelir ? "Gelir" : "Gider"
            let kategori = sayilmaz ? "" : veri.kategori(k.kategori, k.tur).ad
            let odeme = k.kaynak?.kart.map { "Kart \($0)" } ?? (k.nakit ? "Nakit" : "")
            let taksit = k.kaynak?.taksit.map { "\($0.sira)/\($0.adet)" } ?? ""
            let nereden = k.kaynak != nil ? "Ekstre" : k.tekrar != nil ? "Tekrarlayan" : "Elle"
            var alisveris = Hucre.bos
            if let kaynak = k.kaynak, kaynak.taksit != nil { alisveris = .gun(kaynak.islemTarihi) }
            return [
                .gun(k.tarih), .yazi(tur), .yazi(kategori), .yazi(k.kaynak?.aciklama ?? ""), .yazi(k.not),
                .tutar(k.tutar), .yazi(odeme), .yazi(taksit), alisveris, .yazi(nereden),
            ]
        }
        return Sayfa(ad: "İşlemler", genislikler: [12, 14, 18, 34, 24, 14, 12, 8, 14, 12], satirlar: [basliklar.map(Hucre.baslik)] + satirlar)
    }

    /// Ay ekranındaki toplamlar. Elle yazılan nakit çekimden düşüldüğü için işlemlerin düz toplamından az olabilir.
    private static func aylar(_ veri: Veri) -> Sayfa {
        let satirlar = Set(veri.kayitlar.map(\.tarih.ayi)).sorted().compactMap { ay -> [Hucre]? in
            let ozet = AyOzeti(veri, ay)
            guard !ozet.bos else { return nil }
            let gelirVar = ozet.gelir > 0
            return [.yazi("\(Ay.adlar[ay.ay - 1]) \(ay.yil)"), gelirVar ? .tutar(ozet.gelir) : .bos, .tutar(ozet.gider), gelirVar ? .tutar(ozet.kalan) : .bos]
        }
        return Sayfa(ad: "Aylar", genislikler: [16, 14, 14, 14], satirlar: [["Ay", "Gelir (TL)", "Gider (TL)", "Kalan (TL)"].map(Hucre.baslik)] + satirlar)
    }

    // MARK: XML

    private static let ana = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
    private static let iliski = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
    private static let tur = "application/vnd.openxmlformats-officedocument.spreadsheetml"

    /// Hücre biçimleri sırayla: yazı, tutar (1.234,56), tarih, kalın başlık.
    private static let bicimler = """
        <styleSheet xmlns="\(ana)">\
        <fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts>\
        <fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>\
        <borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>\
        <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>\
        <cellXfs count="4"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>\
        <xf numFmtId="4" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>\
        <xf numFmtId="14" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>\
        <xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/></cellXfs>\
        <cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>
        """

    private static func baglar(_ hedefler: [(tur: String, yer: String)]) -> String {
        #"<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">"#
            + hedefler.enumerated().map { #"<Relationship Id="rId\#($0 + 1)" Type="\#(iliski)/\#($1.tur)" Target="\#($1.yer)"/>"# }.joined()
            + "</Relationships>"
    }

    private static func xml(_ sayfa: Sayfa, _ yazilar: inout Yazilar) -> String {
        var satirlar = ""
        for (i, satir) in sayfa.satirlar.enumerated() {
            satirlar += #"<row r="\#(i + 1)">"#
            for (j, hucre) in satir.enumerated() { satirlar += xml(hucre, "\(sutun(j))\(i + 1)", &yazilar) }
            satirlar += "</row>"
        }
        let sutunlar = sayfa.genislikler.enumerated().map { #"<col min="\#($0 + 1)" max="\#($0 + 1)" width="\#($1)" customWidth="1"/>"# }.joined()
        return """
            <worksheet xmlns="\(ana)"><sheetViews><sheetView workbookViewId="0">\
            <pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>\
            <cols>\(sutunlar)</cols><sheetData>\(satirlar)</sheetData>\
            <autoFilter ref="A1:\(sutun(sayfa.genislikler.count - 1))\(sayfa.satirlar.count)"/></worksheet>
            """
    }

    private static func xml(_ hucre: Hucre, _ yer: String, _ yazilar: inout Yazilar) -> String {
        switch hucre {
        case .bos, .yazi(""): return ""
        case .baslik(let s): return #"<c r="\#(yer)" s="3" t="s"><v>\#(yazilar.sira(s))</v></c>"#
        case .yazi(let s): return #"<c r="\#(yer)" t="s"><v>\#(yazilar.sira(s))</v></c>"#
        case .tutar(let kurus):
            let sayi = "\(kurus < 0 ? "-" : "")\(abs(kurus) / 100).\(String(format: "%02d", abs(kurus) % 100))"
            return #"<c r="\#(yer)" s="1"><v>\#(sayi)</v></c>"#
        // Excel günleri 30 Aralık 1899'dan sayar.
        case .gun(let g): return #"<c r="\#(yer)" s="2"><v>\#(g.gunFarki(Gun(yil: 1899, ay: 12, gun: 30)))</v></c>"#
        }
    }

    private static func sutun(_ i: Int) -> String { String(UnicodeScalar(UInt8(65 + i))) }

    /// XML'de yeri olmayan karakterler atılır, özel olanlar kaçırılır.
    fileprivate static func kacis(_ s: String) -> String {
        String(String.UnicodeScalarView(s.unicodeScalars.filter { ($0.value >= 0x20 || $0 == "\t" || $0 == "\n") && $0.value != 0xFFFE && $0.value != 0xFFFF }))
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    /// Hücrelerdeki yazılar bir kez yazılır, hücrede sırası durur.
    private struct Yazilar {
        private var siralar: [String: Int] = [:]
        private var liste: [String] = []

        mutating func sira(_ s: String) -> Int {
            if let var_ = siralar[s] { return var_ }
            siralar[s] = liste.count
            liste.append(s)
            return liste.count - 1
        }

        var xml: String {
            #"<sst xmlns="\#(ana)" uniqueCount="\#(liste.count)">"# + liste.map { #"<si><t xml:space="preserve">\#(kacis($0))</t></si>"# }.joined() + "</sst>"
        }
    }
}
