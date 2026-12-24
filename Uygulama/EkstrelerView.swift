import SwiftUI

/// Yüklenmiş ekstreler; birini işlemleriyle birlikte silmek için.
struct EkstrelerView: View {
    @EnvironmentObject private var depo: Depo
    @Environment(\.dismiss) private var kapat
    @State private var silinecek: Ekstre?
    @State private var silSor = false
    @State private var silinemedi = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(depo.veri.ekstreler.sorted { ($0.kesim, $0.kart ?? "") > ($1.kesim, $1.kart ?? "") }) { satir($0) }
                } footer: {
                    Text(depo.veri.ekstreler.isEmpty ? "Yüklü ekstre kalmadı." : "PDF'ler saklanmaz, yalnızca içlerinden okunan işlemler durur.")
                }
                .listRowBackground(Color.yuzey)
            }
            .scrollContentBackground(.hidden)
            .background(Color.zemin.ignoresSafeArea())
            .foregroundStyle(Color.murekkep)
            .navigationTitle("Yüklü ekstreler")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Kapat") { kapat() } } }
        }
        .confirmationDialog(silinecek.map { "\(Bicim.ay($0.kesim.ayi)) ekstresi silinsin mi?" } ?? "", isPresented: $silSor, titleVisibility: .visible, presenting: silinecek) { ekstre in
            Button("Ekstreyi sil", role: .destructive) { silinemedi = !depo.degistir { $0.ekstreSil(ekstre.id) } }
            Button("Vazgeç", role: .cancel) {}
        } message: { ekstre in
            Text("\(islemSayisi(ekstre)) işlemi de silinir, bunlara yazdığın notlar gider." + (ekstre.birlesen.isEmpty ? "" : " Yerini aldığı elle yazılmış kayıtlar geri gelir.")
                + " PDF'i sonra yeniden yükleyebilirsin.")
        }
        .alert("Silinemedi", isPresented: $silinemedi) {} message: {
            Text("Hiçbir şey değişmedi. Telefonda boş yer olduğuna bakıp yeniden dene.")
        }
    }

    private func satir(_ e: Ekstre) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(Bicim.ay(e.kesim.ayi)) kart ekstresi").fontWeight(.semibold)
            Text([
                e.kart.map { "\($0) ile biten kart" },
                "\(Bicim.kisaGun(e.baslangic)) ile \(Bicim.kisaGun(e.kesim)) arası, \(islemSayisi(e)) işlem",
                "Dönem borcu \(Bicim.tl(e.donemBorcu))",
            ].compactMap { $0 }.joined(separator: "\n"))
                .font(.subheadline)
                .foregroundStyle(Color.soluk)
            if !e.tuttu {
                Label(e.fark == 0 ? "Toplam tutmadı" : "Toplam tutmadı, fark \(Bicim.tl(abs(e.fark)))", systemImage: "exclamationmark.triangle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.kiremit)
            }
            Button("Sil") {
                silinecek = e
                silSor = true
            }
            .buttonStyle(.borderless)
            .fontWeight(.semibold)
            .foregroundStyle(Color.kiremit)
            .frame(minHeight: 44)
            .accessibilityLabel("\(Bicim.ay(e.kesim.ayi)) ekstresini sil")
        }
        .padding(.top, 6)
    }

    private func islemSayisi(_ e: Ekstre) -> Int { depo.veri.kayitlar.filter { $0.kaynak?.ekstre == e.id }.count }
}
