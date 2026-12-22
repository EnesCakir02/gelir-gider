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

function Convert-Ekstre([string]$Ad, [string]$Yol) {
    $sonuc = Read-PdfMetni $Yol ''
    for ($deneme = 1; $sonuc.Durum -eq 'SifreGerek' -and $deneme -le 3; $deneme++) {
        if ($deneme -gt 1) { Write-Host '  Şifre tutmadı.' }
        $sonuc = Read-PdfMetni $Yol (Read-Sifre)
    }
    if ($sonuc.Durum -ne 'Tamam') { Write-Host "  $($aciklama[$sonuc.Durum])"; return }

    $gizli = ConvertTo-GizliMetin $sonuc.Metin
    $acik = (Get-AcikSozcuk $gizli) -join ', '
    $gizli = $gizli -replace "`f", "`r`n===== SAYFA SONU =====`r`n"
    $gizli = "$($sonuc.Teknik -replace "`n", ", ")`r`n`r`n$gizli"
    [void](New-Item -ItemType Directory -Force $Hedef)
    $dosya = Join-Path (Resolve-Path $Hedef) "$Ad.txt"
    [IO.File]::WriteAllText($dosya, $gizli, (New-Object Text.UTF8Encoding $true))
    Write-Host "  Yazıldı: $dosya"
    Write-Host '  Açık kalan sözcükler:'
    Write-Host "  $acik"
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
    $yazilan += @(Convert-Ekstre $is[0] $yol)
}

Write-Host ''
if ($yazilan) {
    Write-Host 'Bitti. Dosyalara göz at; içinde sana ait bir bilgi kaldıysa Claude''a "onaylamıyorum" yaz.'
    if (-not $Penceresiz) { $yazilan | ForEach-Object { Start-Process notepad.exe "`"$_`"" } }
}
else { Write-Host 'Hiç dosya yazılmadı.' }
