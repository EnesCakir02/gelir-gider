# Gizleme aracinin testleri:  powershell -ExecutionPolicy Bypass -File araclar\testler.ps1
$ErrorActionPreference = 'Stop'
$script:Kalan = 0
function Test-Esit([string]$Ad, $Cikan, $Beklenen) {
    if ("$Cikan" -ceq "$Beklenen") { "GEÇTİ  $Ad" }
    else { $script:Kalan++; "KALDI  ${Ad}: beklenen [$Beklenen], çıkan [$Cikan]" }
}
Import-Module "$PSScriptRoot\Gizleme.psm1" -Force -DisableNameChecking

# Gizleme kuralı
@(
    @('genel sözcük kalır, rakam 9 olur', 'Dönem Borcu 11.849,90 TL', 'Dönem Borcu 99.999,99 TL'),
    @('ad gizlenir, ay adı olan ad da', 'SAYIN EYLÜL KAYA', 'SAYIN XXXXX XXXX'),
    @('tarihteki ay kalır', '14 Eylül 2026', '99 Eylül 9999'),
    @('yılın önündeki ay kalır', 'EYLÜL 2026', 'EYLÜL 9999'),
    @('ay adı olan kişinin numarası', 'EYLÜL 5321234567', 'XXXXX 9999999999'),
    @('noktalı büyük harf', 'HESAP KESİM TARİHİ', 'HESAP KESİM TARİHİ'),
    @('noktasız yazılmış büyük harf', 'HESAP KESIM TARIHI', 'HESAP KESIM TARIHI'),
    @('kart numarası', '5400 12** **** 3456', '9999 99** **** 9999'),
    @('işyeri ve taksit', 'MIGROS Kadıköy 3/6 taksit', 'XXXXXX Xxxxxxx 9/9 taksit'),
    @('birleşik harf ve e-posta', "O$([char]0xFB01)s ali@ornek.com", 'Xxxx xxx@xxxxx.xxx'),
    @('sözcük içindeki genel sözcük', 'KARTAL PARASIZ', 'XXXXXX XXXXXXX'),
    @('IBAN', 'TR12 0004 6000', 'XX99 9999 9999'),
    @('eksi işareti ve boşluklar kalır', 'İade    -450,00', 'İade    -999,99'),
    @('listede olmayan işaretler gizlenir', "¢£ § ÷ ¶ $([char]0x0085)$([char]0x0091)$([char]0x00AD)$([char]0x200D)5", '?? ? ? ? ????9'),
    @('bilinen noktalama kalır', '(12/11/2026) %5 *A* "b" a+b=c;', '(99/99/9999) %9 *X* "x" x+x=x;'),
    @('boş metin', '', '')
) | ForEach-Object { Test-Esit $_[0] (ConvertTo-GizliMetin $_[1]) $_[2] }

$ayri = ConvertTo-GizliMetin "KER$([char]0x0049)$([char]0x0307)M $([char]0x0661)"
Test-Esit 'ayrı yazılmış nokta ve yabancı rakam' $ayri 'XXXXX 9'
Test-Esit 'açık kalanlar' ((Get-AcikSozcuk "Dönem Borcu`nXXXX Xxxx dönem 99 TL") -join ',') 'Borcu,Dönem,TL'

# PDF okuma. Yolda bilerek boşluk ve Türkçe harf var.
. "$PSScriptRoot\ornek-pdf.ps1"
$gecici = Join-Path $env:TEMP "gelir gider ığşİ $PID"
[void](New-Item -ItemType Directory $gecici)
try {
    $yazi = 'BT /F1 12 Tf 72 720 Td (Toplam Borcu 1.234,56 TL ALI VELI) Tj ET'
    [OrnekPdf]::Yaz("$gecici\acik.pdf", $yazi, [NullString]::Value)
    [OrnekPdf]::Yaz("$gecici\sifreli ekstre.pdf", $yazi, 'gizli "1"\')
    [OrnekPdf]::Yaz("$gecici\resim.pdf", '72 700 200 50 re f', [NullString]::Value)
    Set-Content "$gecici\bozuk.pdf" 'bu bir PDF degil'

    $acik = Read-PdfMetni "$gecici\acik.pdf" ''
    Test-Esit 'açık PDF' $acik.Durum 'Tamam'
    Test-Esit 'açık PDF metni' $acik.Metin.Trim() 'Toplam Borcu 1.234,56 TL ALI VELI'
    Test-Esit 'şifresiz deneme' (Read-PdfMetni "$gecici\sifreli ekstre.pdf" '').Durum 'SifreGerek'
    Test-Esit 'yanlış şifre' (Read-PdfMetni "$gecici\sifreli ekstre.pdf" 'yanlis').Durum 'SifreGerek'
    $sifreli = Read-PdfMetni "$gecici\sifreli ekstre.pdf" 'gizli "1"\'
    Test-Esit 'doğru şifre' $sifreli.Durum 'Tamam'
    Test-Esit 'şifreli PDF metni' $sifreli.Metin.Trim() 'Toplam Borcu 1.234,56 TL ALI VELI'
    Test-Esit 'yalnızca resim' (Read-PdfMetni "$gecici\resim.pdf" '').Durum 'YaziYok'
    Test-Esit 'bozuk dosya' (Read-PdfMetni "$gecici\bozuk.pdf" '').Durum 'Acilmadi'
    Test-Esit 'olmayan dosya' (Read-PdfMetni "$gecici\yok.pdf" '').Durum 'Acilmadi'
    # Akbank PDF'i: harfler EBCDIC (1026) koduyla, sayfa düzeni boşluklarıyla karışık gelir.
    $satirlar = 'Axess Dönem Borcu', '12,747.50 TL', 'HESAP KESİM TARİHİ: 17/07/2026', 'ŞULE ÇAĞ ĞÜ ıiöüçş 7', '**** **** **** 7417'
    $icerik = 'BT /F1 10 Tf 60 750 Td '
    foreach ($s in $satirlar) { $icerik += [OrnekPdf]::Ebcdic($s) + ' Tj 0 -20 Td ' }
    [OrnekPdf]::Yaz("$gecici\ebcdic.pdf", "$icerik ET", [NullString]::Value, $true)
    $eb = Read-PdfMetni "$gecici\ebcdic.pdf" ''
    Test-Esit 'EBCDIC PDF açılır' $eb.Durum 'Tamam'
    Test-Esit 'EBCDIC çözülür' (($eb.Metin.Trim() -split '\s*\n\s*') -join '|') ($satirlar -join '|')
    Test-Esit 'EBCDIC gizlenir' (((ConvertTo-GizliMetin $eb.Metin).Trim() -split '\s*\n\s*') -join '|') 'Axess Dönem Borcu|99,999.99 TL|HESAP KESİM TARİHİ: 99/99/9999|XXXX XXX XX xxxxxx 9|**** **** **** 9999'
    Test-Esit 'yazı tipi bilgisi' (($eb.Teknik -split "`n") -match 'Type1').Count 1

    # Akbank kart ekstresinin yapısı: ı İ ş Ş ğ Ğ ayrı bir yazı tipinde, metnin boyuna göre başka kodlarda.
    # Bazı kodlar (A2, C1) sıradan bir harfin koduyla aynıdır. 1. yazıda Ğ yalnızca adda, Ş yalnızca "A.Ş." içinde geçer: şeklinden tanınır.
    $ozel = @(@(0xB8, 0xA2, 0xB4, 0xC1, 0x3D, 0xAF), @(0xB7, 0xB9, 0xB6, 0xBA, 0x01, 0xAB))
    $satirlar = @(
        '60|800|0|Kart Numarası', '200|800|0|5400 12** **** 3456', '60|785|0|Dönem Borcu', '200|785|0|6,850.00 TL',
        '60|770|1|Sayın AYLA ÇAĞLAR', '60|755|0|Hesap Kesim Tarihi: 14/12/2026',
        '60|700|0|İşlem Tarihi', '150|700|0|Açıklama', '400|700|0|Tutar (TL)',
        '60|680|0|01/12/2026', '150|680|0|Önceki Dönem Hesap Özeti Bakiyesi', '410|680|0|4,000.00',
        '60|670.4|0|02/12/2026', '150|670|0|ÖDEMENİZ İÇİN TEŞEKKÜRLER', '410|670|0|4,000.00(-)',
        '60|660|0|18/11/2026', '150|660|0|YILDIZ ELEKTRONİK (5,100.00 TL) 4/6.taksit', '410|660|0|850.00', '500|660|0|1700.00x2',
        '60|650|0|25/11/2026', '150|650|0|ALIŞVERİŞ MAĞAZASI İSTANBUL', '405|650|0|6,000.00',
        '60|630|0|Genel Toplam', '405|630|0|6,850.00',
        '60|600|1|Nakit çekim işlemlerinde aylık faiz oranı %3,25 olarak değiştirilmiştir',
        '60|590|0|SÖZLEŞME DEĞİŞİKLİĞİ', '60|580|1|Akbank T.A.Ş. / Genel')
    [OrnekPdf]::Ekstre("$gecici\akbank.pdf", $satirlar, $ozel)
    $ek = Read-EkstrePdf "$gecici\akbank.pdf"
    $duzMetin = ($ek.Satirlar | ForEach-Object { ($_.Parcalar | ForEach-Object { $_.Metin }) -join '|' }) -join "`n"
    Test-Esit 'iki sütun ayrı parça' ($duzMetin -split "`n")[0] 'Kart Numarası|5400 12** **** 3456'
    Test-Esit 'küçük yükseklik farkı aynı satır' ($duzMetin -match '(?m)^02/12/2026\|ÖDEMENİZ İÇİN TEŞEKKÜRLER\|4,000\.00\(-\)$') $true
    Test-Esit 'başlık harfleri' ($duzMetin -match '(?m)^İşlem Tarihi\|Açıklama\|Tutar \(TL\)$') $true
    Test-Esit 'büyük harfler' ($duzMetin -match 'ALIŞVERİŞ MAĞAZASI İSTANBUL') $true
    Test-Esit 'ikinci yazı tipi' ($duzMetin -match 'aylık faiz oranı %3,25 olarak değiştirilmiştir') $true
    Test-Esit 'harf listede yoksa şeklinden' ($duzMetin -match '(?m)^Sayın AYLA ÇAĞLAR$') $true
    Test-Esit 'listede olmayan işyeri' ($duzMetin -match 'YILDIZ ELEKTRONİK') $true
    Test-Esit 'harf olmayan çizgi atılır' ($duzMetin -match '(?m)^SÖZLEŞME DEĞİŞİKLİĞİ$') $true
    Test-Esit 'tek başına duran harf' ($duzMetin -match 'Akbank T\.A\.Ş\. / Genel') $true
    Test-Esit 'çözülemeyen harf kalmaz' ($duzMetin.Contains('¿')) $false
    Test-Esit 'sütunun yeri' ($ek.Satirlar[0].Parcalar[1].X1) 200
    Test-Esit 'toplam kontrolü' ($ek.Kontrol -join '; ') 'Tutar sütunu: 3 artı, 1 eksi; Genel Toplam = Dönem Borcu: evet; artılar - eksiler = Genel Toplam: evet'
    $bozukCizim = [IO.File]::ReadAllBytes("$gecici\akbank.pdf"); $l1 = [Text.Encoding]::GetEncoding(28591)
    $bozukMetin = $l1.GetString($bozukCizim) -replace '(24 0 obj\n<<) ', '$1 /Filter /FlateDecode ' -replace '(25 0 obj\n<< /Length \d+ >>\nstream\n)10', '$1)('
    [IO.File]::WriteAllBytes("$gecici\bozukcizim.pdf", $l1.GetBytes($bozukMetin))
    $bc = Read-EkstrePdf "$gecici\bozukcizim.pdf"
    Test-Esit 'çizim gerçekten bozuldu' ($bozukMetin.Length - $bozukCizim.Length) 21
    Test-Esit 'bozuk harf çizimi okumayı durdurmaz' ($bc.Kontrol -join '; ') ($ek.Kontrol -join '; ')
    Test-Esit 'başka düzendeki PDF' (Read-EkstrePdf "$gecici\acik.pdf").Neden 'Akbank düzeni değil'
    [OrnekPdf]::Yaz("$gecici\kilitli.pdf", $yazi, "")
    Test-Esit 'şifre sormayan kilitli PDF' (Read-EkstrePdf "$gecici\kilitli.pdf").Neden 'Akbank düzeni değil, şifreli'
    Test-Esit 'kilitli PDF eski yolla açılır' (Read-PdfMetni "$gecici\kilitli.pdf" '').Durum 'Tamam'
    Test-Esit 'olmayan dosyanın nedeni' ([bool](Read-EkstrePdf "$gecici\yok.pdf").Neden) $true
    Test-Esit 'okunan ekstrede neden yok' $ek.Neden $null
    $akis = @{ Kart = "$gecici\akbank.pdf"; Hedef = "$gecici\ornek2"; Penceresiz = $true }
    & "$PSScriptRoot\gizle.ps1" @akis 6>$null
    $yazilan = Get-Content -Raw -Encoding UTF8 "$gecici\ornek2\kart.txt"
    Test-Esit 'gizli satır' ($yazilan -match '(?m)^s1 y=660\.0 \| 60-110 99/99/9999 \| 150-360 XXXXXX XXXXXXXXXX \(9,999\.99 TL\) 9/9\.taksit \| 410-440 999\.99 \| 500-545 9999\.99x9\r?$') $true
    Test-Esit 'gizli metinde ad yok' ($yazilan -match 'AYLA|ÇAĞLAR|YILDIZ|850|3456') $false
    & "$PSScriptRoot\gizle.ps1" @akis -Hesap $akis.Kart 6>$null
    Test-Esit 'aynı dosya iki kez seçilirse' (Test-Path "$gecici\ornek2\hesap.txt") $false
    Copy-Item "$gecici\akbank.pdf" "$gecici\kopya.pdf"
    & "$PSScriptRoot\gizle.ps1" @akis -Hesap "$gecici\kopya.pdf" 6>$null
    Test-Esit 'aynı dosyanın kopyası seçilirse' (Test-Path "$gecici\ornek2\hesap.txt") $false
    & "$PSScriptRoot\gizle.ps1" @akis -Hesap "$gecici\acik.pdf" 6>$null
    Test-Esit 'neden çıktıda' ((Get-Content -Encoding UTF8 "$gecici\ornek2\hesap.txt")[0]) 'Yeni okuyucu kullanılmadı: Akbank düzeni değil'
    if ($env:GG_GOSTER) { $yazilan }

    # Telefon testlerinin kullandığı uydurma ekstre bu okuyucuda da tutmalı.
    $uy = Read-EkstrePdf "$PSScriptRoot\..\Testler\uydurma\kart.pdf"
    Test-Esit 'uydurma ekstre' ($uy.Kontrol -join '; ') 'Tutar sütunu: 9 artı, 2 eksi; Genel Toplam = Dönem Borcu: evet; artılar - eksiler = Genel Toplam: evet'

    # Kullanıcı akışı: şifreyi klavye yerine sıradan verir.
    $global:Sifreler = New-Object Collections.Queue
    function global:Read-Host { ConvertTo-SecureString $global:Sifreler.Dequeue() -AsPlainText -Force }
    $akis = @{ Kart = "$gecici\sifreli ekstre.pdf"; Hedef = "$gecici\ornek"; Penceresiz = $true }
    'yanlis', 'yanlis', 'yanlis' | ForEach-Object { $global:Sifreler.Enqueue($_) }
    & "$PSScriptRoot\gizle.ps1" @akis 6>$null
    Test-Esit 'üç yanlış şifrede dosya yazılmaz' (Test-Path "$gecici\ornek\kart.txt") $false
    'yanlis', 'gizli "1"\' | ForEach-Object { $global:Sifreler.Enqueue($_) }
    & "$PSScriptRoot\gizle.ps1" @akis 6>$null
    Test-Esit 'ikinci denemede doğru şifre' (Get-Content -Encoding UTF8 "$gecici\ornek\kart.txt")[3].Trim() 'Toplam Borcu 9.999,99 TL XXX XXXX'
    Test-Esit 'seçilmeyen hesap atlanır' (Test-Path "$gecici\ornek\hesap.txt") $false
} finally { Remove-Item Function:\Read-Host -ErrorAction SilentlyContinue; Remove-Item -Recurse -Force -LiteralPath $gecici }

""
if ($script:Kalan) { "$($script:Kalan) test kaldı"; exit 1 } else { 'Hepsi geçti' }
