import SwiftUI

/// Tutar yazılan kutu. Her tuş geldiği anda işlenir; hızlı yazınca hane kaybolmaz, imleç yerinde kalır.
struct TutarKutusu: UIViewRepresentable {
    @Binding var metin: String
    @Binding var odakta: Bool
    let boy: CGFloat

    private var font: UIFont { .systemFont(ofSize: boy, weight: .heavy, width: .expanded) }
    /// Yanındaki "TL" ile aynı satır çizgisinde durması için.
    var satirCizgisi: CGFloat { font.ascender }

    func makeUIView(context: Context) -> Alan {
        let alan = Alan()
        alan.delegate = context.coordinator
        alan.keyboardType = .decimalPad
        alan.textColor = UIColor(acik: 0x2C1A3B, koyu: 0xF1ECF6)
        alan.tintColor = alan.textColor
        alan.accessibilityLabel = "Tutar, lira"
        return alan
    }

    func updateUIView(_ alan: Alan, context: Context) {
        context.coordinator.kutu = self
        if alan.font != font {
            alan.font = font
            alan.attributedPlaceholder = NSAttributedString(string: "0", attributes: [
                .font: font, .foregroundColor: UIColor(acik: 0xB3A6C0, koyu: 0x5C4A6E),
            ])
        }
        if alan.text != metin { alan.text = metin }
        alan.odakla(odakta)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView alan: Alan, context: Context) -> CGSize? {
        let boyut = ((metin.isEmpty ? "0" : metin) as NSString).size(withAttributes: [.font: font])
        // 4: imlecin yeri
        return CGSize(width: ceil(boyut.width) + 4, height: ceil(font.lineHeight))
    }

    func makeCoordinator() -> Yonetici { Yonetici(kutu: self) }

    final class Alan: UITextField {
        private var acilincaOdaklan = false

        func odakla(_ odakta: Bool) {
            guard window != nil else {
                acilincaOdaklan = odakta
                return
            }
            guard odakta != isFirstResponder else { return }
            // Ekran güncellenirken odak değiştirilmez.
            DispatchQueue.main.async { [weak self] in
                _ = odakta ? self?.becomeFirstResponder() : self?.resignFirstResponder()
            }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil, acilincaOdaklan else { return }
            acilincaOdaklan = false
            becomeFirstResponder()
        }
    }

    final class Yonetici: NSObject, UITextFieldDelegate {
        var kutu: TutarKutusu

        init(kutu: TutarKutusu) { self.kutu = kutu }

        func textField(_ alan: UITextField, shouldChangeCharactersIn aralik: NSRange, replacementString ek: String) -> Bool {
            let sonuc = TutarGirisi.degistir(alan.text ?? "", aralik.location..<(aralik.location + aralik.length), ek)
            alan.text = sonuc.metin
            if let yer = alan.position(from: alan.beginningOfDocument, offset: sonuc.imlec) {
                alan.selectedTextRange = alan.textRange(from: yer, to: yer)
            }
            kutu.metin = sonuc.metin
            return false
        }

        func textFieldDidBeginEditing(_ alan: UITextField) { kutu.odakta = true }
        func textFieldDidEndEditing(_ alan: UITextField) { kutu.odakta = false }
    }
}
