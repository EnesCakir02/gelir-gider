/// Ayrı yazı tipindeki ı İ ş Ş ğ Ğ harflerini bulmaya yarayan sözcükler. araclar/Gizleme.psm1 ile aynıdır.
enum Sozcukler {
    static let hepsi = """
akbank axess wings ekstre ekstresi ekstreniz ekstrenizin özet özeti
kart kartı kartın kartınız kartınızın kartları kredi numarası numaranız no
hesap hesabı hesabınız hesabınızın hesaplar hareket hareketi hareketler hareketleri
dönem dönemi dönemin dönemiçi borç borcu borcunuz borçlar alacak alacağı bakiye bakiyesi bakiyeniz
önceki devreden devir toplam toplamı tutar tutarı tutarınız genel ara
son ödeme ödemesi ödemeler ödemeleri ödemeniz ödenen ödenecek ödenmesi asgari en az gereken
tarih tarihi tarihleri tarihinde saat saati kesim sonraki bir işlem işlemi işlemler işlemleri
açıklama açıklaması açıklamalar valör detay detayı detayları
limit limiti limitiniz kullanılabilir kullanılan nakit avans çekim çekme yatırma yatan çekilen
taksit taksiti taksitli taksitler taksitlendirme kalan adet adedi peşin
faiz faizi oran oranı oranları akdi gecikme aylık yıllık günlük bsmv kkdf
ücret ücreti ücretler ücretleri vergi vergisi komisyon komisyonu masraf masrafı kesinti
para puan chip chippara kazanılan harcanan harcama harcaması harcamalar harcamalarınız
alışveriş iade iadesi iptal yurt içi dışı yurtiçi yurtdışı döviz kur kuru karşılığı
tl try usd eur havale eft fast swift gönderen gönderici alıcı gelen giden maaş atm pos sanal iban
şube şubesi kodu müşteri sayın dekont referans sıra sayfa fiş kanal kanalı mobil internet
ek asıl başlangıç bitiş açılış kapanış ilk vadesiz vadeli mevduat türü tipi adı soyadı unvanı adres adresi
otomatik talimat talimatı fatura faturası düzenli transfer virman
taksidi taksitin işlemin işleminizin tutarındaki teşekkür teşekkürler teşekkür ederiz ödemeleriniz peşinat
mil kazandığınız harcadığınız devrolan devredilen kartınıza kartınızla dahil hariç anapara
bilgi bilgileri bilgilendirme önemli lütfen değerli sözleşme kampanya hizmet hizmetleri
banka bankası bankamız bankacılık kullanım artı eksi yeni eski ay yıl gün
ve ile için ait arası arasında olan olarak bu
açıklama açıklaması açıklamaları açık açılış aşağıda aşağıdaki aşan aşım aşımı aşması akşam alışveriş alışverişi alışverişler
alışverişleriniz alışverişlerinizde alışverişlerinizi alışverişlerinizden alınan alınır alınacak alınmaktadır alınacaktır altı altında altındaki
anlaşma anlaşmalı arasında arasındaki artış artışı artırım aşamasında aylık ayı ayında ayının ayrı ayrıca ayrıntılı azalış
bağlı bağlantı bağış başarı başarılı başında başına başka başlangıç başlayan başlık başvuru başvurunuz başvurusu
bakım bankacılık bankamızın basım basın bilgileriniz bırakılan bırakınız birleştirme borcunuzun borçlarınız beşiktaş
çağrı çalışma çalışan çarşı çıkan çıkış çıkarılan çıktısı çıkmıştır dağıtım dağılım dağılımı danışma davranış
değer değerli değişen değişiklik değişikliği değişiklikler değişikliklere değişim değişir değişebilir değişmiştir
değiştirme değiştirilmiştir değiştirilebilir değiştirdik değiştirilmesi değil diğer diğerleri dışı dışında dışındaki doğan doğru doğrudan
doğrultusunda doğum düşük düşen düşülür dolayı dolayısıyla eğer eğitim eğlence erişim esnasında eşit eşittir
faizsiz fazla fazlası fazlasını fırsat fırsatı fırsatları fırsatlar fiyatı fiyatları gerçekleşen gerçekleştirilen gerçekleştirdiğiniz gerçekleşmiş
geçmiş gelişme giriş girişi giyim göndermiş gönderilmiştir gıda güvenliği güvenliğiniz hakkı hakkında hakkınız hakları haklarınız hazır
hesabınıza hesaplanır hesaplanmaktadır hesaplanmıştır hesapları hesaplarınız ışığında ısı
imkanı imkanından için ihtiyaç ilişkin ilişkili iletişim internet istanbul ankara izmir işbank işbirliği işlem işlemi işlemin işlemler işlemleri işleminiz
işleminizin işlemleriniz işlemlerinizde işlemlerinizi işlemlerinin işlemlerinde işlemlerden işlemlere işletme işletmesi işyeri işyerleri işyerlerinde işyerlerinden iş
itibarıyla kadar kadıköy kalanı kalmış kampanyası kampanyaları kanalı kanalları kapanış kapsamında karşı karşılaştırma karşılığı karşılık karşılanır kartı kartın kartınız kartınızı
kartınızın kartınızla kartınızdan kartınıza kartları kartların kartlarınız kartlarınızın kartlı katılım katkı kayıp kayıt kayıtlı kazandığınız kazanımı kısa kısım kısmı kısıtlı
kırtasiye kışlık kişi kişisel kimliği kiralık kılavuz koşul koşulları koşullar koruması kullanım kullanımı kullanımınız kullandığınız kullanılan kullanılabilir kullanılmayan kullanmanız
kullanıldığı kullanımına kullanımda kullanıcı kuruluş kuruluşu limiti limitiniz limitlerinizi mağaza mağazacılık mağazası mağazaları mağazalar maaş maaşı masrafı
merkezi miktarı mükellefler nakdi numaralı numaramız numaranız numarası numarasından oluşan oluşabilecek oluşmuştur oluşur olduğu olduğunuz olduğundan olmadığı olması olmasına olmaması olacaktır
oranı oranında oranları oranlarının oranlarını oranının oranıyla ortaklık ödediğiniz ödemesinde ödenmiş ödenmemiş ödenmediği ödeyebileceğiniz özelliği
paylaşım paylaşınız paylaşmayınız paylaşmayın peşin peşinat puanı puanınız rağmen sabancı sağlanan sağlayan sağlamak sağlık sağlıklı satış satışı satın satıcı sayfası sayı sayılı sayısı sayıda
sırasında sınıf sınır sınırı sınırlı sınırları sıra sıfır şahıs şahsi şans şartı şartları şartlar şehir şekilde şekli şifre şifreniz şifrenizi şifresi şikayet şimdi şirket şirketi şirketler şirketleri şti
şu şube şubesi şubeler şubeleri şubelerimiz şubemiz şubelerimizden şubelerimize son sonrası sonrasında sözleşme sözleşmesi sözleşmeniz sözleşmenizin sözleşmeye sözleşmede
taahhüt taksidi taksitlendirme tanımlı tanımlanan tamamı tamamını tamamının tarafından tarafınıza tarafınızdan tarafımıza taşıma taşıt taşıyan teşekkür teşekkürler teşvik ticari tıklayınız tıbbi
toplamı toplamının tutarı tutarın tutarının tutarını tutarında tutarındaki tutarları tutarınız tutarınızın tutarlarının uğramaz ulaşım ulaşabilir ulaşabilirsiniz ulaşan uyarı uyarınca uygulaması uygulamasından uygulanması uygulamaları uygulanmaktadır uygulanacaktır uygulanır unvanı
üyeliği varlık vardır verdiğiniz vergi yabancı yapacağınız yapılacak yapılacaktır yapılan yapılması yapılır yapılmaktadır yapılmıştır yapmanız yaptığınız yararlanabilirsiniz yarısı yasal yatırım yatırma yatırdığınız yatırmanız yatırılan yayımlanan yazılı yazılım yıl yılı yıllık yılında yıldız yaşam yaşamak yaşanan yenilendiği yerleşim yüklediğiniz
zorunluluğu zararı kasım ağustos mayıs aralık nisan haziran alışverişte borcunuzu gecikme değişikliğinin değişiklikleri sözleşmesinde numaralarını iptali itirazı itiraz itirazınız
migros bim şok gıda ticaret tic san sanayi mağazacılık market kitap iletişim turizm inşaat eğitim teknoloji bilişim hizmetleri dijital elektronik yemek restaurant işletmeleri petrol akaryakıt
üsküdar kadıköy şişli beşiktaş bakırköy bahçelievler bağcılar fatih eyüp sultangazi gaziosmanpaşa kağıthane sarıyer beyoğlu maltepe kartal pendik ümraniye ataşehir çekmeköy sancaktepe sultanbeyli tuzla beykoz şile avcılar küçükçekmece büyükçekmece esenyurt beylikdüzü başakşehir zeytinburnu güngören esenler bayrampaşa arnavutköy silivri çatalca adalar
izmir ankara bursa antalya eskişehir diyarbakır şanlıurfa muğla aydın balıkesir çanakkale tekirdağ kırklareli kırıkkale kırşehir niğde nevşehir ağrı iğdır ığdır kahramanmaraş kütahya uşak ısparta karşıyaka kuşadası
ocak şubat mart nisan mayıs haziran temmuz ağustos eylül ekim kasım aralık
""".split(whereSeparator: \.isWhitespace).map(String.init)
}
