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
    @('boş metin', '', '')
) | ForEach-Object { Test-Esit $_[0] (ConvertTo-GizliMetin $_[1]) $_[2] }

$ayri = ConvertTo-GizliMetin "KER$([char]0x0049)$([char]0x0307)M $([char]0x0661)"
Test-Esit 'ayrı yazılmış nokta ve yabancı rakam' $ayri 'XXXXX 9'
Test-Esit 'açık kalanlar' ((Get-AcikSozcuk "Dönem Borcu`nXXXX Xxxx dönem 99 TL") -join ',') 'Borcu,Dönem,TL'

""
if ($script:Kalan) { "$($script:Kalan) test kaldı"; exit 1 } else { 'Hepsi geçti' }
