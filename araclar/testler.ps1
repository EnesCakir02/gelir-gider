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
    [OrnekPdf]::Yaz("$gecici\acik.pdf", $yazi, $null)
    [OrnekPdf]::Yaz("$gecici\sifreli ekstre.pdf", $yazi, 'gizli "1"\')
    [OrnekPdf]::Yaz("$gecici\resim.pdf", '72 700 200 50 re f', $null)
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
    [OrnekPdf]::Yaz("$gecici\ebcdic.pdf", "$icerik ET", $null, $true)
    $eb = Read-PdfMetni "$gecici\ebcdic.pdf" ''
    Test-Esit 'EBCDIC PDF açılır' $eb.Durum 'Tamam'
    Test-Esit 'EBCDIC çözülür' (($eb.Metin.Trim() -split '\s*\n\s*') -join '|') ($satirlar -join '|')
    Test-Esit 'EBCDIC gizlenir' (((ConvertTo-GizliMetin $eb.Metin).Trim() -split '\s*\n\s*') -join '|') 'Axess Dönem Borcu|99,999.99 TL|HESAP KESİM TARİHİ: 99/99/9999|XXXX XXX XX xxxxxx 9|**** **** **** 9999'
    Test-Esit 'yazı tipi bilgisi' (($eb.Teknik -split "`n") -match 'Type1').Count 1

    # Kullanıcı akışı: şifreyi klavye yerine sıradan verir.
    $global:Sifreler = New-Object Collections.Queue
    function global:Read-Host { ConvertTo-SecureString $global:Sifreler.Dequeue() -AsPlainText -Force }
    $akis = @{ Kart = "$gecici\sifreli ekstre.pdf"; Hedef = "$gecici\ornek"; Penceresiz = $true }
    'yanlis', 'yanlis', 'yanlis' | ForEach-Object { $global:Sifreler.Enqueue($_) }
    & "$PSScriptRoot\gizle.ps1" @akis 6>$null
    Test-Esit 'üç yanlış şifrede dosya yazılmaz' (Test-Path "$gecici\ornek\kart.txt") $false
    'yanlis', 'gizli "1"\' | ForEach-Object { $global:Sifreler.Enqueue($_) }
    & "$PSScriptRoot\gizle.ps1" @akis 6>$null
    Test-Esit 'ikinci denemede doğru şifre' (Get-Content -Encoding UTF8 "$gecici\ornek\kart.txt")[2].Trim() 'Toplam Borcu 9.999,99 TL XXX XXXX'
    Test-Esit 'seçilmeyen hesap atlanır' (Test-Path "$gecici\ornek\hesap.txt") $false
} finally { Remove-Item Function:\Read-Host -ErrorAction SilentlyContinue; Remove-Item -Recurse -Force -LiteralPath $gecici }

""
if ($script:Kalan) { "$($script:Kalan) test kaldı"; exit 1 } else { 'Hepsi geçti' }
