import SwiftUI

struct AyView: View {
    @EnvironmentObject private var depo: Depo
    @Binding var ay: Ay
    let bugun: Gun
    let ac: (Pencere) -> Void

    var body: some View {
        let ozet = AyOzeti(depo.veri, ay)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SonucBasligi(gelir: ozet.gelir, gider: ozet.gider, kuruslu: ozet.kurusVar, bos: ozet.bos,
                             donem: "ay", bosYazi: "Kart ekstreni yükle ya da elle yaz, ayın kalanı burada görünsün.")
                Serit(dilimler: Dilim.olustur(ozet)).padding(.top, 16)
                yuklenenler(ozet)
                liste(ozet).padding(.top, 8)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            DonemCubugu(ad: Bicim.ay(ay), birim: "ay", sonVar: ay < sonAy) { ay = ay.onceki } sonraki: { ay = ay.sonraki }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { dugmeler }
        .foregroundStyle(Color.murekkep)
        .background(Color.zemin.ignoresSafeArea())
        .navigationTitle(Bicim.ay(ay))
        .toolbar(.hidden, for: .navigationBar)
    }

    /// Telefonun tarihi geri alınmışsa ileri aylardaki kayıtlara yine ulaşılır.
    private var sonAy: Ay {
        max(bugun.ayi, depo.veri.kayitlar.map(\.tarih.ayi).max() ?? bugun.ayi)
    }

    /// Bu ayın toplamı hangi ekstrelerle hesaplandı.
    @ViewBuilder
    private func yuklenenler(_ ozet: AyOzeti) -> some View {
        let kapsamlar = Kapsam.olustur(depo.veri, ay)
        if !kapsamlar.isEmpty {
            Button { ac(.ekstreler) } label: {
                HStack(spacing: 6) {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(kapsamlar, id: \.kart) { Text(yazi($0, tek: kapsamlar.count == 1)) }
                    }
                    .multilineTextAlignment(.leading)
                    Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).accessibilityHidden(true)
                }
                .font(.footnote)
                .foregroundStyle(Color.soluk)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Yüklü ekstreleri açar")
        } else if !ozet.bos {
            Text("Yalnızca elle yazdığın kayıtlar sayılıyor.")
                .font(.footnote)
                .foregroundStyle(Color.soluk)
                .padding(.top, 10)
        }
    }

    private func yazi(_ k: Kapsam, tek: Bool) -> String {
        let kart = tek ? "Kart" : "\(k.kart ?? "Numarasız") kartı"
        switch k.durum {
        case .tam: return "\(kart) ayın tamamında yüklü"
        case .kadar(let gun): return "\(kart) \(Bicim.guneKadar(gun)) kadar yüklü"
        case .sonrasi(let gun): return "\(kart) \(Bicim.gundenSonra(gun)) sonrası için yüklü"
        case .eksik: return "\(kart) ekstreleri arasında boşluk var"
        case .yok: return "\(kart) ekstresi bu ay için yüklü değil"
        }
    }

    private func liste(_ ozet: AyOzeti) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(ozet.giderler.enumerated()), id: \.element.id) { sira, pay in
                satir(.kategori(pay.id), pay.kategori.ad, pay.tutar, ozet.kurusVar, renk: Dilim.Cesit.harcama(sira: sira).renk)
            }
            if ozet.gelir > 0 {
                if !ozet.giderler.isEmpty { Color.cizgi.frame(height: 1).padding(.vertical, 6) }
                satir(.gelir, "Gelir", ozet.gelir, ozet.kurusVar, renk: .clear)
            }
            if ozet.sayilmayan > 0 {
                NavigationLink(value: KayitListesi(donem: .ay(ay), secim: .kategori(Kategori.sayilmaz))) {
                    HStack(spacing: 6) {
                        Text("Gider sayılmayan \(ozet.sayilmayan) işlem")
                        Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).accessibilityHidden(true)
                        Spacer(minLength: 0)
                    }
                    .font(.footnote)
                    .foregroundStyle(Color.soluk)
                    .padding(.leading, 20)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func satir(_ secim: KayitListesi.Secim, _ ad: String, _ tutar: Int, _ kuruslu: Bool, renk: Color) -> some View {
        NavigationLink(value: KayitListesi(donem: .ay(ay), secim: secim)) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 2).fill(renk).frame(width: 8, height: 26)
                TutarSatiri(tutar: Bicim.sayi(tutar, kuruslu: kuruslu)) { Text(ad).fontWeight(.medium) }
                    .fontWeight(.bold)
            }
            .frame(minHeight: 45)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Kayıtları açar")
    }

    private var dugmeler: some View {
        HStack(spacing: 10) {
            Button("Ekstre yükle") { ac(.ekstre(nil)) }.buttonStyle(AnaDugme())
            Button("Elle ekle") { ac(.ekle(yeniKayitGunu)) }.buttonStyle(AnaDugme(cerceveli: true))
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.zemin)
    }

    /// Geçmiş bir aya bakarken eklenen kayıt o aydan başlar.
    private var yeniKayitGunu: Gun {
        ay < bugun.ayi ? Gun(yil: ay.yil, ay: ay.ay, gun: ay.gunSayisi) : bugun
    }
}
