# Ekstre metnini gizler: listede olmayan her harf X/x, her rakam 9, tanınmayan her işaret ? olur.
# Yeni sözcük eklerken kişi, işyeri ya da yer adı olamayacağından emin ol.

$script:Turkce = [Globalization.CultureInfo]::GetCultureInfo('tr-TR')

$script:GenelSozcukler = @'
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
'@

$script:Aylar = 'ocak şubat mart nisan mayıs haziran temmuz ağustos eylül ekim kasım aralık'

# KESİM, KESIM ve Kesim aynı sözcük sayılır.
function Get-Anahtar([string]$Sozcuk) {
    $Sozcuk.ToLower($script:Turkce).Replace([char]0x0131, 'i')
}

function New-Kume([string]$Sozcukler) {
    $kume = New-Object 'Collections.Generic.HashSet[string]'
    foreach ($s in $Sozcukler -split '\s+') { if ($s) { [void]$kume.Add((Get-Anahtar $s)) } }
    , $kume
}

$script:Genel = New-Kume $script:GenelSozcukler
$script:Ay = New-Kume $script:Aylar

$script:Noktalama = " `r`n`f.,:;/-+*()%&=@#_!<>'`"" + [char]0x20BA + [char]0x2013 + [char]0x2212

function ConvertTo-GizliMetin([string]$Metin) {
    # Birleşik harfleri ayırır, ayrı yazılmış noktaları birleştirir.
    $duz = $Metin.Normalize([Text.NormalizationForm]::FormKC)
    $cikti = New-Object Text.StringBuilder
    foreach ($m in [regex]::Matches($duz, '[\p{L}\p{M}]+|\p{N}|[^\p{L}\p{M}\p{N}]')) {
        $parca = $m.Value
        if ($parca -match '^\p{N}') { [void]$cikti.Append('9'); continue }
        if ($parca -notmatch '^[\p{L}\p{M}]') {
            # Tanınmayan işaret, çözülememiş bir harf olabilir.
            [void]$cikti.Append($(if ($script:Noktalama.IndexOf([char]$parca) -ge 0) { $parca } else { '?' }))
            continue
        }
        $anahtar = Get-Anahtar $parca
        $kalir = $script:Genel.Contains($anahtar)
        if (-not $kalir -and $script:Ay.Contains($anahtar)) {
            # Eylül, Nisan gibi adlar kişi adı da olabilir; ay yalnızca tarihin içindeyse kalır.
            $once = $duz.Substring(0, $m.Index)
            $sonra = $duz.Substring($m.Index + $m.Length)
            $kalir = $once -match '(^|[^0-9])[0-9]{1,2}[ .\-/]$' -or $sonra -match '^[ .\-/](19|20)[0-9]{2}([^0-9]|$)'
        }
        if ($kalir) { [void]$cikti.Append($parca); continue }
        foreach ($h in $parca.ToCharArray()) {
            [void]$cikti.Append($(if ([char]::IsUpper($h)) { 'X' } else { 'x' }))
        }
    }
    $cikti.ToString()
}

# Gizli metinde açık kalan farklı sözcükler: kullanıcının bakması gereken tek liste.
function Get-AcikSozcuk([string]$GizliMetin) {
    $gorulen = @{}
    foreach ($m in [regex]::Matches($GizliMetin, '[\p{L}\p{M}]+')) {
        $anahtar = Get-Anahtar $m.Value
        if ($m.Value -cnotmatch '^[Xx]+$' -and -not $gorulen.ContainsKey($anahtar)) { $gorulen[$anahtar] = $m.Value }
    }
    $gorulen.Values | Sort-Object -Culture 'tr-TR'
}

# Akbank PDF'inde harfler banka ana bilgisayarının koduyla (EBCDIC) durur ve pdftotext
# onları çözmeden verir: "Axess" yerine "Á§…¢¢", boşluk yerine "@".
$script:Ebcdic = [Text.Encoding]::GetEncoding(1026)
$script:BaytKarsiligi = @{}
foreach ($b in 0..255) { $script:BaytKarsiligi[[char]$b] = [byte]$b }
foreach ($b in 0x80..0x9F) {
    $script:BaytKarsiligi[[Text.Encoding]::GetEncoding(1252).GetString([byte[]]$b)[0]] = [byte]$b
}

function ConvertFrom-Ebcdic([string]$Satir) {
    $cikti = New-Object Text.StringBuilder
    foreach ($h in $Satir.ToCharArray()) {
        # Boşluk ve sayfa sonu metinden değil, pdftotext'in sayfa düzeninden gelir.
        if ($h -eq ' ' -or $h -eq "`f" -or -not $script:BaytKarsiligi.ContainsKey($h)) { [void]$cikti.Append($h) }
        else { [void]$cikti.Append($script:Ebcdic.GetString([byte[]]$script:BaytKarsiligi[$h])) }
    }
    $cikti.ToString()
}

function Measure-GenelSozcuk([string]$Satir) {
    @([regex]::Matches($Satir, '[\p{L}\p{M}]{2,}') | Where-Object { $script:Genel.Contains((Get-Anahtar $_.Value)) }).Count
}

# Her satırda hangi okuma daha çok tanıdık sözcük veriyorsa o alınır; eşitse belgenin geneline uyulur.
function Resolve-HarfKodu([string]$Metin) {
    $satirlar = foreach ($s in $Metin -split '\r?\n') {
        $cozuk = ConvertFrom-Ebcdic $s
        @{ Duz = $s; Cozuk = $cozuk; Fark = (Measure-GenelSozcuk $cozuk) - (Measure-GenelSozcuk $s) }
    }
    $genelFark = ($satirlar | ForEach-Object { $_.Fark } | Measure-Object -Sum).Sum
    $sayi = 0
    $sonuc = foreach ($s in $satirlar) {
        $fark = if ($s.Fark) { $s.Fark } else { $genelFark }
        if ($fark -gt 0) { $sayi++; $s.Cozuk } else { $s.Duz }
    }
    @{ Metin = $sonuc -join "`r`n"; EbcdicSatir = $sayi; Satir = @($satirlar).Count }
}

# Okuyucuyu yazmak için gereken yazı tipi bilgisi. Yalnızca buradaki sabit adlar sayılır.
function Get-PdfTeknik([string]$Yol) {
    $latin = [Text.Encoding]::GetEncoding(28591)
    $ham = $latin.GetString([IO.File]::ReadAllBytes($Yol))
    $hepsi = New-Object Text.StringBuilder $ham
    foreach ($m in [regex]::Matches($ham, '/ObjStm\b[^>]*>>\s*stream\r?\n')) {
        try {
            $bas = $m.Index + $m.Length + 2
            $bayt = $latin.GetBytes($ham.Substring($bas, $ham.IndexOf('endstream', $bas) - $bas))
            $akis = New-Object IO.Compression.DeflateStream ((New-Object IO.MemoryStream (, $bayt)), [IO.Compression.CompressionMode]::Decompress)
            [void]$hepsi.Append((New-Object IO.StreamReader $akis, $latin).ReadToEnd())
        } catch { }
    }
    $metin = $hepsi.ToString()
    foreach ($ad in 'Type0', 'Type1', 'Type1C', 'Type3', 'TrueType', 'CIDFontType0', 'CIDFontType2', 'ToUnicode',
        'Differences', 'WinAnsiEncoding', 'MacRomanEncoding', 'Identity-H', 'FontFile', 'FontFile2', 'FontFile3', 'Encrypt', 'ObjStm') {
        $n = [regex]::Matches($metin, "/$ad\b(?!-)").Count
        if ($n) { "${ad}: $n" }
    }
}

function Find-PdfToText {
    $komut = Get-Command pdftotext.exe -ErrorAction SilentlyContinue
    if ($komut) { return $komut.Source }
    foreach ($yol in 'ucrt64', 'mingw64') {
        $aday = "$env:ProgramFiles\Git\$yol\bin\pdftotext.exe"
        if (Test-Path $aday) { return $aday }
    }
    throw 'pdftotext bulunamadı. Git for Windows kurulu olmalı.'
}

function ConvertTo-Arguman([string]$Deger) {
    # Windows komut satırı kuralı: tırnaktan ve sondan önceki ters eğik çizgiler ikilenir.
    '"' + (($Deger -replace '(\\*)"', '$1$1\"') -replace '(\\+)$', '$1$1') + '"'
}

# Gizlenmemiş metin yalnızca bellekte kalır. Durum: Tamam, SifreGerek, YaziYok, Acilmadi
function Read-PdfMetni([string]$Yol, [string]$Sifre) {
    $bilgi = New-Object Diagnostics.ProcessStartInfo (Find-PdfToText)
    $bilgi.Arguments = '-layout -enc UTF-8 '
    if ($Sifre) { $bilgi.Arguments += '-upw ' + (ConvertTo-Arguman $Sifre) + ' ' }
    $bilgi.Arguments += (ConvertTo-Arguman $Yol) + ' -'
    $bilgi.UseShellExecute = $false
    $bilgi.CreateNoWindow = $true
    $bilgi.RedirectStandardOutput = $true
    $bilgi.RedirectStandardError = $true
    $bilgi.StandardOutputEncoding = [Text.Encoding]::UTF8
    $surec = [Diagnostics.Process]::Start($bilgi)
    $hata = $surec.StandardError.ReadToEndAsync()
    $metin = $surec.StandardOutput.ReadToEnd()
    $surec.WaitForExit()
    $durum = 'Tamam'
    $teknik = ''
    if ($surec.ExitCode -ne 0) {
        $durum = 'Acilmadi'
        if ($hata.Result -match 'password') { $durum = 'SifreGerek' }
        $metin = ''
    }
    else {
        $kod = Resolve-HarfKodu $metin
        $metin = $kod.Metin
        $teknik = (@("EBCDIC satır: $($kod.EbcdicSatir) / $($kod.Satir)") + @(Get-PdfTeknik $Yol)) -join "`n"
        if ([regex]::Matches($metin, '[\p{L}\p{N}]').Count -lt 20) { $durum = 'YaziYok' }
    }
    @{ Durum = $durum; Metin = $metin; Teknik = $teknik }
}

# Harf kodlarını çıkarmak için ekstrede geçmesi beklenen, içinde ı İ ş ğ olan sözcükler.
# Gizli çıktıda açık kalmazlar; yalnızca $GenelSozcukler açık kalır.
$script:IpucuSozcukleri = @'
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
'@

# Akbank düzenindeki PDF'i satır ve sütunlarıyla okur. Okuyamazsa yalnızca Neden döner;
# neden, ekstreden metin içermesin diye hatanın türü ve yeridir.
function Read-EkstrePdf([string]$Yol) {
    if (-not ('GelirGider.PdfBelge' -as [type])) {
        Add-Type -Path "$PSScriptRoot\PdfOkuyucu.cs" -ReferencedAssemblies System.dll, System.Core.dll
    }
    try { $belge = New-Object GelirGider.PdfBelge (, [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $Yol -ErrorAction Stop))) } catch {
        $hata = $_.Exception.GetBaseException()
        return @{ Neden = "$($hata.GetType().Name) $(if ($hata.TargetSite) { $hata.TargetSite.Name })" }
    }
    if ($belge.Harfler.Count -lt 100) { return @{ Neden = (@("Akbank düzeni değil") + $belge.Uyarilar) -join ', ' } }
    $sozcukler = [string[]](($script:GenelSozcukler, $script:IpucuSozcukleri, $script:Aylar) -join ' ' -split '\s+' | Where-Object { $_ })
    $cozucu = New-Object GelirGider.HarfCozucu (, $sozcukler)
    $cozucu.Coz($belge.Harfler)
    $satirlar = $belge.Satirlar(1.5, 6)
    $duz = ($satirlar | ForEach-Object { $_.Parcalar } | ForEach-Object { $_.Metin }) -join "`n"
    if ((Measure-GenelSozcuk $duz) -lt 5) { return @{ Neden = (@("Akbank düzeni değil") + $belge.Uyarilar) -join ', ' } }
    @{
        Satirlar = $satirlar
        Rapor    = @($cozucu.Rapor) + @($belge.Uyarilar) + @("harf: $($belge.Harfler.Count), dönük: $($belge.DonukHarf), çift basım: $($belge.CiftHarf)")
        Kontrol  = [GelirGider.EkstreKontrol]::Bak($satirlar)
    }
}

# Her satır: sayfa, yükseklik ve parçaların yeriyle birlikte gizli metni.
function Format-GizliEkstre($Ekstre) {
    $n = [Globalization.CultureInfo]::InvariantCulture
    foreach ($s in $Ekstre.Satirlar) {
        $parcalar = foreach ($p in $s.Parcalar) { "$([int]$p.X1)-$([int]$p.X2) $(ConvertTo-GizliMetin $p.Metin)" }
        "s$($s.Sayfa) y=$($s.Y.ToString('0.0', $n)) | $($parcalar -join ' | ')"
    }
}

Export-ModuleMember -Function ConvertTo-GizliMetin, Get-AcikSozcuk, Read-PdfMetni, Read-EkstrePdf, Format-GizliEkstre
