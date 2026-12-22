# Testler/uydurma içindeki PDF'leri üretir. Ad, işyeri ve rakamların hepsi uydurmadır;
# yalnızca düzen (sütunların yeri, tarih ve tutar yazımı) gerçek ekstreye benzer.
. "$PSScriptRoot\ornek-pdf.ps1"
$hedef = "$PSScriptRoot\..\Testler\uydurma"
[void](New-Item -ItemType Directory -Force $hedef)
$hedef = (Resolve-Path $hedef).Path

function Sag([int]$Sag, [double]$Y, [string]$Metin) { "$($Sag - 5 * $Metin.Length)|$($Y.ToString([cultureinfo]::InvariantCulture))|0|$Metin" }
function Islem([double]$Y, [string]$Tarih, [string]$Aciklama, [string]$Tutar, [string]$Kalan) {
    $s = $Y.ToString([cultureinfo]::InvariantCulture)
    if ($Tarih) { "43|$s|0|$Tarih" }
    "104|$s|0|$Aciklama"
    if ($Tutar) { Sag $(if ($Tutar.EndsWith('(-)')) { 471 } else { 456 }) $Y $Tutar }
    if ($Kalan) { Sag 535 $Y $Kalan }
}
$baslik = '30|527|0|İşlem Tarihi', '104|527|0|Dönem İçi İşlemler', '380|527|0|Borç Tutarı (TL)', '474|527|0|Kalan Borç / Taksit', '540|535|0|Dönem İçi', '540|519|0|Chip-para'
$sayfaAlti = '43|40.1|1|Akbank T.A.Ş. / Genel Müdürlük: Uydurma Mah. No:1 İstanbul', '520|40.1|0|Sayfa 1 / 3'

$satirlar = @(
    '300|755.8|1|Axess Kredi Kartı Hesap Özeti'
    '42|731.5|0|Müşteri No'; Sag 257 731.5 '10000001'; '351|731.5|0|DENEME KULLANICI'
    '42|722.6|0|Kart Numarası'; Sag 257 722.6 '5400 12** **** 3456'; '351|720|0|ÖRNEK MAH. IŞIK SK. NO:1'
    '42|713|0|Dönem Borcu'; Sag 257 713 '2,880.94 TL'
    '42|702.7|0|Son Ödeme Tarihi'; Sag 257 702.7 '24/12/2026'
    '42|694.1|0|En Az Ödeme Tutarı'; Sag 257 694.1 '1,152.38 TL'
    '42|683.3|0|Ekstre Dönemi'; Sag 257 683.3 '15/11/2026-14/12/2026'
    '42|673.7|0|Hesap Kesim Tarihi'; Sag 257 673.7 '14/12/2026'
    '42|663.4|0|Bir Sonraki Hesap Kesim'; Sag 257 663.4 '14/01/2027'
    '42|644.4|0|Kart Limiti'; Sag 257 644.4 '50,000.00 TL'
    '257|545.5|1|Hesap Özeti Detayları'
    $baslik
    Islem 512.6 '' 'Önceki Dönem Hesap Özeti Bakiyesi'; Sag 456 511 '4,000.00'
    Islem 500.4 '02/12/2026' 'İNTERNET Şb-Ödemeniz için Teşekkürler' '4,000.00(-)'
    Islem 489.8 '' '**** **** **** 3456 DENEME KULLANICI Harcamaları'
    Islem 480 '18/09/2026' 'YILDIZ ELEKTRONİK (5,100.00 TL) 4/6.taksit' '850.00' '850.00x2'
    Islem 469.7 '' 'Şimdi, alışveriş ve taksit fırsatları devam...'
    Islem 458.4 '16/11/2026' 'KAĞITHANE ŞARKÜTERİ' '245.50'
    Islem 446.6 '20/11/2026' 'KÖŞE KAHVE' '120.00'
    Islem 434.9 '20/11/2026' 'KÖŞE KAHVE' '120.00'
    Islem 423.1 '25/11/2026' 'ÇAĞRI GİYİM' '399.90(-)'
    Islem 411.4 '' 'Alışveriş Faizi' '35.10'
    Islem 399.6 '' '**** **** **** 4321 Sanal Kart Harcamaları'
    Islem 387.8 '01/12/2026' 'DİJİTAL/abone.com.tr' '99.99'
    $sayfaAlti
    'SAYFA'
    $baslik
    Islem 512.6 '03/12/2026' 'GÜMÜŞ PETROL      ANKARA   TR' '1,500.00'
    Islem 501 '10/12/2026' 'IŞIK ECZANESİ' '310.25'
    '45|480|0|Genel Toplam'; Sag 456 480 '2,880.94'; Sag 517 480 '1,700.00'; Sag 568 480 '12.50'
    '42|440|0|SÖZLEŞME DEĞİŞİKLİĞİ'
    $sayfaAlti
    'SAYFA'
    '42|751.4|1|Aylık nakit çekim işlemlerinde akdi faiz oranı %3,25, gecikme faiz oranı %3,55 olarak uygulanır.'
    '42|729.4|1|01/01/2027 tarihinden sonra oranlar 1,000.00 TL üzeri borçlarda değişebilir.'
)
$ozel = @(@(0xB8, 0xA2, 0xB4, 0xC1, 0x3D, 0xAF), @(0xB7, 0xB9, 0xB6, 0xBA, 0x01, 0xAB))
[OrnekPdf]::Ekstre("$hedef\kart.pdf", [string[]]$satirlar, $ozel)
$yazi = 'BT /F1 12 Tf 72 720 Td (Toplam Borcu 1.234,56 TL) Tj ET'
[OrnekPdf]::Yaz("$hedef\sifreli.pdf", $yazi, 'deneme')
[OrnekPdf]::Yaz("$hedef\baska.pdf", $yazi, [NullString]::Value)
[OrnekPdf]::Yaz("$hedef\resim.pdf", '72 700 200 50 re f', [NullString]::Value)
