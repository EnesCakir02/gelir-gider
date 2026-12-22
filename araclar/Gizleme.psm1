# Ekstre metnini gizler: listede olmayan her harf X/x, her rakam 9 olur.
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

function ConvertTo-GizliMetin([string]$Metin) {
    # Birleşik harfleri ayırır, ayrı yazılmış noktaları birleştirir.
    $duz = $Metin.Normalize([Text.NormalizationForm]::FormKC)
    $cikti = New-Object Text.StringBuilder
    foreach ($m in [regex]::Matches($duz, '[\p{L}\p{M}]+|\p{N}|[^\p{L}\p{M}\p{N}]+')) {
        $parca = $m.Value
        if ($parca -match '^\p{N}') { [void]$cikti.Append('9'); continue }
        if ($parca -notmatch '^[\p{L}\p{M}]') { [void]$cikti.Append($parca); continue }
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
    if ($surec.ExitCode -ne 0) {
        $durum = 'Acilmadi'
        if ($hata.Result -match 'password') { $durum = 'SifreGerek' }
        $metin = ''
    }
    elseif ([regex]::Matches($metin, '[\p{L}\p{N}]').Count -lt 20) { $durum = 'YaziYok' }
    @{ Durum = $durum; Metin = $metin }
}

Export-ModuleMember -Function ConvertTo-GizliMetin, Get-AcikSozcuk, Read-PdfMetni
