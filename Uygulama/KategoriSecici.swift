import SwiftUI

/// Kategori düğmeleri; seçili olan dolu görünür.
struct KategoriSecici: View {
    let kategoriler: [Kategori]
    var secili: String?
    /// Verilirse sona "Başka" düğmesi gelir.
    var baska: (() -> Void)?
    let sec: (String) -> Void

    var body: some View {
        Akis(bosluk: 8) {
            ForEach(kategoriler) { k in
                HapDugme(yazi: k.ad, secili: k.id == secili) { sec(k.id) }
            }
            if let baska { HapDugme(yazi: "Başka", bas: baska) }
        }
    }
}

struct HapDugme: View {
    let yazi: String
    var secili = false
    let bas: () -> Void

    var body: some View {
        Button(action: bas) {
            Text(yazi)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 15)
                .frame(minHeight: 44)
                .foregroundStyle(secili ? Color.zemin : Color.murekkep)
                .background {
                    if secili {
                        Capsule().fill(Color.murekkep)
                    } else {
                        Capsule().strokeBorder(Color(acik: 0x80669B, koyu: 0x866EA0), lineWidth: 1.5)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(KayanDugme())
        .accessibilityAddTraits(secili ? .isSelected : [])
    }
}

/// Satırın sağındaki altı çizili küçük düğme.
struct MetinDugme: View {
    let yazi: String
    let bas: () -> Void

    var body: some View {
        Button(action: bas) {
            Text(yazi)
                .font(.subheadline.weight(.semibold))
                .underline()
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(KayanDugme())
    }
}

/// Satıra sığdığı kadar dizer, sığmayanı alta geçirir.
struct Akis: Layout {
    let bosluk: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        diz(proposal.width ?? .infinity, subviews).boyut
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (gorunum, yer) in zip(subviews, diz(bounds.width, subviews).yerler) {
            gorunum.place(at: CGPoint(x: bounds.minX + yer.minX, y: bounds.minY + yer.minY), proposal: ProposedViewSize(yer.size))
        }
    }

    private func diz(_ genislik: CGFloat, _ gorunumler: Subviews) -> (boyut: CGSize, yerler: [CGRect]) {
        var x: CGFloat = 0, y: CGFloat = 0, satirBoyu: CGFloat = 0, enGenis: CGFloat = 0
        var yerler: [CGRect] = []
        for gorunum in gorunumler {
            let boyut = gorunum.sizeThatFits(ProposedViewSize(width: genislik, height: nil))
            if x > 0, x + boyut.width > genislik {
                x = 0
                y += satirBoyu + bosluk
                satirBoyu = 0
            }
            yerler.append(CGRect(origin: CGPoint(x: x, y: y), size: boyut))
            enGenis = max(enGenis, x + boyut.width)
            satirBoyu = max(satirBoyu, boyut.height)
            x += boyut.width + bosluk
        }
        return (CGSize(width: enGenis, height: y + satirBoyu), yerler)
    }
}
