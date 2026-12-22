# Akbank kart ve hesap PDF'inden kişisel bilgisi gizlenmiş örnek üretir. Gizle.cmd ile başlatılır.
param([string]$Kart, [string]$Hesap, [string]$Hedef = "$PSScriptRoot\..\ornek", [switch]$Penceresiz)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Import-Module "$PSScriptRoot\Gizleme.psm1" -Force -DisableNameChecking
Add-Type -AssemblyName System.Windows.Forms

function Select-Pdf([string]$Baslik) {
    $pencere = New-Object Windows.Forms.OpenFileDialog -Property @{ Title = $Baslik; Filter = 'PDF dosyası (*.pdf)|*.pdf' }
    $ust = New-Object Windows.Forms.Form -Property @{ TopMost = $true }
    try { if ($pencere.ShowDialog($ust) -eq 'OK') { $pencere.FileName } } finally { $ust.Dispose() }
}

function Read-Sifre {
    $girilen = Read-Host '  Bu PDF şifreli. Şifresini yaz (ekranda görünmez)' -AsSecureString
    (New-Object Net.NetworkCredential '', $girilen).Password
}

$aciklama = @{
    SifreGerek = 'Şifre üç kez tutmadı. Aracı yeniden başlatıp tekrar deneyebilirsin.'
    YaziYok    = 'Bu PDF''te yazı yok, sayfalar resim. Bunu Claude''a söyle.'
    Acilmadi   = 'Dosya açılamadı ya da PDF değil. Başka bir dosya dene.'
}

function Get-GizliCikti([string]$Yol) {
    $ekstre = Read-EkstrePdf $Yol
    if (-not $ekstre.Neden) {
        $satirlar = @(Format-GizliEkstre $ekstre)
        Write-Host "  Kontrol: $($ekstre.Kontrol -join '; ')"
        return @{ Acik = Get-AcikSozcuk (($satirlar -replace '^s\d+ y=\S+') -join "`n")
            Metin = (@($ekstre.Kontrol) + $ekstre.Rapor + '' + $satirlar) -join "`r`n" }
    }
    # Akbank düzeninde değilse ya da şifreliyse düz metin olarak okunur.
    $sonuc = Read-PdfMetni $Yol ''
    for ($deneme = 1; $sonuc.Durum -eq 'SifreGerek' -and $deneme -le 3; $deneme++) {
        if ($deneme -gt 1) { Write-Host '  Şifre tutmadı.' }
        $sonuc = Read-PdfMetni $Yol (Read-Sifre)
    }
    if ($sonuc.Durum -ne 'Tamam') { Write-Host "  $($aciklama[$sonuc.Durum])"; return }

    $gizli = ConvertTo-GizliMetin $sonuc.Metin
    $acik = Get-AcikSozcuk $gizli
    $gizli = $gizli -replace "`f", "`r`n===== SAYFA SONU =====`r`n"
    $gizli = "Yeni okuyucu kullanılmadı: $($ekstre.Neden)`r`n$($sonuc.Teknik -replace "`n", ", ")`r`n`r`n$gizli"
    @{ Acik = $acik; Metin = $gizli }
}

function Convert-Ekstre([string]$Ad, [string]$Yol) {
    $cikti = Get-GizliCikti $Yol
    if (-not $cikti) { return }
    [void](New-Item -ItemType Directory -Force $Hedef)
    $dosya = Join-Path (Resolve-Path $Hedef) "$Ad.txt"
    [IO.File]::WriteAllText($dosya, $cikti.Metin, (New-Object Text.UTF8Encoding $true))
    Write-Host "  Yazıldı: $dosya"
    Write-Host '  Açık kalan sözcükler:'
    Write-Host "  $($cikti.Acik -join ', ')"
    $dosya
}

Write-Host ''
Write-Host 'Ekstre gizleme: harfler X, rakamlar 9 olur. Yalnızca genel banka sözcükleri kalır.'
Write-Host 'PDF''lerin değişmez ve hiçbir yere gönderilmez.'
$yazilan = @()
foreach ($is in @(@('kart', 'Kredi kartı ekstresi', $Kart), @('hesap', 'Hesap ekstresi', $Hesap))) {
    Write-Host ''
    Write-Host $is[1]
    $yol = $is[2]
    if (-not $yol -and -not $Penceresiz) { $yol = Select-Pdf "$($is[1]) PDF'ini seç" }
    if (-not $yol) { Write-Host '  Atlandı.'; continue }
    $ozet = (Get-FileHash -LiteralPath $yol -ErrorAction SilentlyContinue).Hash
    if ($ozet -and $ozet -eq $kartOzeti) { Write-Host '  Bu, kart için seçtiğin PDF''in aynısı. Atlandı.'; continue }
    if ($is[0] -eq 'kart') { $kartOzeti = $ozet }
    $yazilan += @(Convert-Ekstre $is[0] $yol)
}

Write-Host ''
if ($yazilan) {
    Write-Host 'Bitti. Dosyalara göz at; içinde sana ait bir bilgi kaldıysa Claude''a "onaylamıyorum" yaz.'
    if (-not $Penceresiz) { $yazilan | ForEach-Object { Start-Process notepad.exe "`"$_`"" } }
}
else { Write-Host 'Hiç dosya yazılmadı.' }
