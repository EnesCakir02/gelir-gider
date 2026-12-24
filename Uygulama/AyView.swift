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
                AyBasligi(ozet: ozet)
                Serit(dilimler: Dilim.olustur(ozet)).padding(.top, 16)
                yuklenenler(ozet)
                liste(ozet).padding(.top, 8)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
        .safeAreaInset(edge: .top, spacing: 0) { ayCubugu }
        .safeAreaInset(edge: .bottom, spacing: 0) { dugmeler }
        .foregroundStyle(Color.murekkep)
        .background(Color.zemin.ignoresSafeArea())
        .navigationTitle(Bicim.ay(ay))
        .toolbar(.hidden, for: .navigationBar)
    }

    private var ayCubugu: some View {
        HStack(spacing: 0) {
            Text(Bicim.ay(ay))
                .font(.title3.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            ayDugmesi("Önceki ay", "chevron.left") { ay = ay.onceki }
            ayDugmesi("Sonraki ay", "chevron.right", kapali: ay >= sonAy) { ay = ay.sonraki }
        }
        .padding(.leading, 20)
        .padding(.trailing, 8)
        .background(Color.zemin)
    }

    private func ayDugmesi(_ ad: String, _ simge: String, kapali: Bool = false, bas: @escaping () -> Void) -> some View {
        Button(action: bas) {
            Image(systemName: simge)
                .font(.system(size: 19, weight: .semibold))
                .frame(width: 44, height: 44)
                .foregroundStyle(kapali ? Color(acik: 0xB3A6C0, koyu: 0x5C4A6E) : Color.murekkep)
                .contentShape(Rectangle())
        }
        .disabled(kapali)
        .accessibilityLabel(ad)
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
                NavigationLink(value: KayitListesi(ay: ay, secim: .kategori(Kategori.sayilmaz))) {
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
        NavigationLink(value: KayitListesi(ay: ay, secim: secim)) {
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
            Button("Ekstre yükle") { ac(.ekstre(nil)) }.buttonStyle(AnaDugme(cerceveli: true))
            Button("Elle ekle") { ac(.ekle(yeniKayitGunu)) }.buttonStyle(AnaDugme())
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

/// Ayın tek cümlelik sonucu.
private struct AyBasligi: View {
    let ozet: AyOzeti
    @ScaledMetric(relativeTo: .largeTitle) private var buyuk: CGFloat = 54
    @ScaledMetric(relativeTo: .title2) private var kucuk: CGFloat = 24

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if ozet.bos {
                Text("Henüz kayıt yok").font(.genis(kucuk * 1.2))
            } else {
                (Text(parcalar.lira).font(.genis(buyuk)).tracking(-1.5) + Text(parcalar.son).font(.genis(kucuk, .bold)))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .foregroundStyle(ozet.gelir > 0 && ozet.kalan < 0 ? Color.kiremit : Color.murekkep)
            }
            Text(aciklama)
                .font(.subheadline)
                .foregroundStyle(Color.soluk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// Lira büyük, kuruş ve gerisi küçük yazılır.
    private var parcalar: (lira: String, son: String) {
        let gelirVar = ozet.gelir > 0
        let p = Bicim.sayi(gelirVar ? ozet.kalan : ozet.gider, kuruslu: ozet.kurusVar).split(separator: ",")
        let sozcuk = !gelirVar ? "harcandı" : ozet.kalan < 0 ? "" : "kaldı"
        return (String(p[0]), (p.count > 1 ? "," + p[1] : "") + " TL " + sozcuk)
    }

    private var aciklama: String {
        let gelir = Bicim.tl(ozet.gelir, kuruslu: ozet.kurusVar), gider = Bicim.tl(ozet.gider, kuruslu: ozet.kurusVar)
        if ozet.bos { return "Kart ekstreni yükle ya da elle yaz, ayın kalanı burada görünsün." }
        if ozet.gelir == 0 { return "Bu ay için gelir yazılmadı." }
        if ozet.giderler.isEmpty { return "Bu ay için gider yazılmadı." }
        return ozet.kalan < 0 ? "\(gelir) gelire karşılık \(gider) harcandı." : "\(gelir) gelirin \(gider)'si harcandı."
    }
}
