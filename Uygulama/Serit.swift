import SwiftUI

/// Ayın geliri: harcamalar lila dilimler, kalan safran, gelirden fazlası kiremit.
struct Serit: View {
    let dilimler: [Dilim]

    var body: some View {
        GeometryReader { yer in
            let genislikler = Dilim.genislikler(dilimler, toplam: yer.size.width)
            if dilimler.isEmpty {
                Color.yuzey.overlay(alignment: .bottomTrailing) { Rozet(renk: .soluk) }
            } else {
                HStack(spacing: 2) {
                    ForEach(dilimler.indices, id: \.self) { i in
                        DilimView(dilim: dilimler[i]).frame(width: genislikler[i])
                    }
                }
            }
        }
        .frame(height: 148)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(okunus)
        .accessibilityHidden(dilimler.isEmpty)
    }

    private var okunus: String {
        let butun = max(1, dilimler.reduce(0) { $0 + $1.tutar })
        return "Dağılım: " + dilimler.map { "\($0.ad) yüzde \(Int((Double($0.tutar) * 100 / Double(butun)).rounded()))" }.joined(separator: ", ")
    }
}

private struct DilimView: View {
    let dilim: Dilim

    var body: some View {
        dilim.cesit.renk
            .overlay(alignment: .bottomTrailing) {
                if dilim.cesit == .kalan { Rozet(renk: dilim.cesit.yaziRengi) }
            }
            .overlay(alignment: .topLeading) {
                // Sığmayan ad yazılmaz; aşağıdaki listede var.
                ViewThatFits(in: .horizontal) {
                    Text(dilim.ad)
                        .font(.footnote.weight(.semibold))
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundStyle(dilim.cesit.yaziRengi)
                        .padding(.horizontal, 8)
                        .padding(.top, 10)
                    Color.clear
                }
            }
            .clipped()
    }
}

extension Dilim.Cesit {
    var renk: Color {
        switch self {
        case .harcama(let sira):
            switch sira {
            case 0: return Color(acik: 0x3B2450, koyu: 0xDDD0E9)
            case 1: return Color(acik: 0x50356A, koyu: 0xBFABD2)
            case 2: return Color(acik: 0x675084, koyu: 0xA18ABA)
            case 3: return Color(acik: 0x80669B, koyu: 0x866EA0)
            default: return Color(acik: 0x9A80B3, koyu: 0x6D5687)
            }
        case .kalan: return .safran
        case .asim: return .kiremit
        }
    }

    /// Dilimin üstünde en az 4,5'e 1 okunur.
    var yaziRengi: Color {
        switch self {
        case .harcama(let sira) where sira >= 4: return .murekkep
        case .harcama(3): return Color(acik: 0xFFFFFF, koyu: 0x000000)
        case .harcama, .asim: return Color(acik: 0xFFFFFF, koyu: 0x1C1226)
        case .kalan: return Color(acik: 0x2C1A3B, koyu: 0x2C1A3B)
        }
    }
}

/// Banknot süslemesi gibi iç içe dönen elipsler; dilimin sağ alt köşesinden taşar.
private struct Rozet: View {
    let renk: Color

    var body: some View {
        Canvas { cizim, boyut in
            cizim.translateBy(x: boyut.width / 2, y: boyut.height / 2)
            for i in 0..<12 {
                var parca = cizim
                parca.rotate(by: .degrees(Double(i) * 15))
                parca.stroke(Path(ellipseIn: CGRect(x: -72, y: -26, width: 144, height: 52)), with: .color(renk.opacity(0.34)), lineWidth: 0.8)
            }
        }
        .frame(width: 150, height: 150)
        .offset(x: 34, y: 38)
    }
}
