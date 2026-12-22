# Testler icin kucuk PDF'ler uretir (istenirse 40 bit RC4 ile sifreli). Yalnizca testler.ps1 kullanir.
Add-Type -ReferencedAssemblies System.dll -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;

public static class OrnekPdf
{
    static readonly byte[] Dolgu = {
        0x28,0xBF,0x4E,0x5E,0x4E,0x75,0x8A,0x41,0x64,0x00,0x4E,0x56,0xFF,0xFA,0x01,0x08,
        0x2E,0x2E,0x00,0xB6,0xD0,0x68,0x3E,0x80,0x2F,0x0C,0xA9,0xFE,0x64,0x53,0x69,0x7A };
    static readonly Encoding L1 = Encoding.GetEncoding(28591);

    static byte[] Rc4(byte[] key, byte[] data)
    {
        var s = new byte[256]; for (int i = 0; i < 256; i++) s[i] = (byte)i;
        for (int i = 0, j = 0; i < 256; i++) { j = (j + s[i] + key[i % key.Length]) & 255; var t = s[i]; s[i] = s[j]; s[j] = t; }
        var o = new byte[data.Length];
        for (int n = 0, a = 0, b = 0; n < data.Length; n++)
        { a = (a + 1) & 255; b = (b + s[a]) & 255; var t = s[a]; s[a] = s[b]; s[b] = t; o[n] = (byte)(data[n] ^ s[(s[a] + s[b]) & 255]); }
        return o;
    }
    static byte[] Doldur(string p) { var b = L1.GetBytes(p); var o = new byte[32]; for (int i = 0; i < 32; i++) o[i] = i < b.Length ? b[i] : Dolgu[i - b.Length]; return o; }
    static byte[] Md5(params byte[][] p) { var m = new MemoryStream(); foreach (var x in p) m.Write(x, 0, x.Length); using (var h = MD5.Create()) return h.ComputeHash(m.ToArray()); }
    static byte[] Ilk(byte[] b, int n) { var o = new byte[n]; Array.Copy(b, o, n); return o; }
    static string Hex(byte[] b) { return "<" + BitConverter.ToString(b).Replace("-", "") + ">"; }

    static string HamKodlama()
    {
        var sb = new StringBuilder("/Encoding << /Type /Encoding /Differences [1");
        for (int i = 1; i < 256; i++) sb.Append(" /g" + i);
        sb.Append("] >> /FirstChar 1 /LastChar 255 /Widths [");
        for (int i = 1; i < 256; i++) sb.Append("600 ");
        return sb + "] ";
    }

    // Metni EBCDIC (1026) kodlariyla yazar.
    public static string Ebcdic(string metin)
    {
        var sb = new StringBuilder("<");
        foreach (var b in Encoding.GetEncoding(1026).GetBytes(metin)) sb.Append(b.ToString("X2"));
        return sb + ">";
    }


    // Akbank ekstresi gibi: Type3 yazı tipleri, sıkıştırılmış akışlar, sözlükler nesne akışında.
    // ıİşŞğĞ metnin yazı tipinde değil, ayrı bir yazı tipinde (F2) durur ve sayfaya en son basılır.
    // ozel[n]: n. yazı tipiyle yazılan metnin "ıİşŞğĞ" harflerinin F2'deki kodları.
    // satir: "x|y|yazı|metin"; "SAYFA" yeni sayfa açar.
    public static void Ekstre(string yol, string[] satirlar, int[][] ozel)
    {
        var tr = System.Globalization.CultureInfo.InvariantCulture; var sayfalar = new List<StringBuilder[]>();
        foreach (var s in satirlar)
        {
            if (sayfalar.Count == 0 || s == "SAYFA") sayfalar.Add(new[] { new StringBuilder("q 0.5 0 0 0.5 0 0 cm\n"), new StringBuilder() });
            if (s == "SAYFA") continue;
            var icerik = sayfalar[sayfalar.Count - 1][0]; var sonra = sayfalar[sayfalar.Count - 1][1];
            var p = s.Split(new[] { '|' }, 4); int f = int.Parse(p[2]), x = 2 * int.Parse(p[0]); var y = (2 * double.Parse(p[1], tr)).ToString(tr);
            string parca = ""; int bas = 0;
            for (int i = 0; i <= p[3].Length; i++)
            {
                int o = i < p[3].Length ? "ıİşŞğĞ".IndexOf(p[3][i]) : -1;
                if (o == 1 && p[3] == "SÖZLEŞME DEĞİŞİKLİĞİ") sonra.Append("BT /F2 1 Tf 1 0 0 1 " + (x + 10 * i + 5) + " " + y + " Tm <02> Tj ET\n");
                if (i < p[3].Length && o < 0) { if (parca == "") bas = i; parca += Encoding.GetEncoding(500).GetBytes(p[3].Substring(i, 1))[0].ToString("X2"); continue; }
                if (parca != "") icerik.Append("BT /F" + f + " 1 Tf 1 0 0 1 " + (x + 10 * bas) + " " + y + " Tm <" + parca + "> Tj ET\n"); parca = "";
                if (o >= 0) sonra.Append("BT /F2 1 Tf 1 0 0 1 " + (x + 10 * i) + " " + y + " Tm <" + ozel[f][o].ToString("X2") + "> Tj ET\n");
            }
        }
        // Nesneler: 1 katalog, 2 sayfa listesi, 5 nesne akışı, 6 7 9 yazı tipleri, 10 dizin, 20.. harf çizimleri, 30.. sayfalar
        var duz = new SortedDictionary<int, string>(); var akislar = new SortedDictionary<int, KeyValuePair<string, byte[]>>(); string cocuk = "";
        for (int i = 0; i < sayfalar.Count; i++)
        {
            cocuk += (30 + 2 * i) + " 0 R ";
            duz[30 + 2 * i] = "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents " + (31 + 2 * i) + " 0 R >>";
            akislar[31 + 2 * i] = new KeyValuePair<string, byte[]>("/Filter /FlateDecode ", Sikistir(L1.GetBytes(sayfalar[i][0].ToString() + sayfalar[i][1] + "Q")));
        }
        duz[1] = "<< /Type /Catalog /Pages 2 0 R >>";
        duz[2] = "<< /Type /Pages /Kids [" + cocuk + "] /Count " + sayfalar.Count + " /Resources << /Font << /F0 6 0 R /F1 7 0 R /F2 9 0 R >> >> >>";
        // Harf kutuları: küçük, büyük, sonra ı İ ş Ş ğ Ğ, en son harf olmayan çizgi. Biri resim, öbürleri çizim.
        string[] kutu = { "10 0 0 0 8 5 d1 0 0 8 5 re f", "10 0 0 0 8 7 d1 0 0 8 7 re f", "10 0 d0 0 0 2 5 re f", "10 0 d0 q 2 0 0 9 0 0 cm BI /W 1 /H 1 /IM true ID x EI Q",
            "10 0 d0 0 0 m 7 5 l 7 -2 l f", "10 0 d0 0 -2 8 9 re f", "10 0 d0 0 -2 7 9 re f", "10 0 d0 0 0 9 9 re f", "10 0 d0 0 0 8 0.1 re f" };
        for (int i = 0; i < kutu.Length; i++) akislar[20 + i] = new KeyValuePair<string, byte[]>("", L1.GetBytes(kutu[i]));
        var en = new StringBuilder(); for (int i = 0; i < 256; i++) en.Append("10 ");
        for (int f = 0; f < 3; f++)
        {
            var ad = new StringBuilder(); var cizim = new StringBuilder();
            for (int k = 0; k < 256; k++)
            {
                ad.Append("/g" + k + " "); char c = Encoding.GetEncoding(500).GetString(new[] { (byte)k })[0]; int no = -1;
                if (f < 2) no = "acemnorsuvxz".IndexOf(c) >= 0 ? 0 : c >= 'A' && c <= 'Z' ? 1 : -1;
                else foreach (var o in ozel) for (int i = 0; i < 6; i++) if (o[i] == k) no = 2 + i;
                if (f == 2 && k == 2) no = 8;
                if (no >= 0) cizim.Append("/g" + k + " " + (20 + no) + " 0 R ");
            }
            duz[f == 2 ? 9 : 6 + f] = "<< /Type /Font /Subtype /Type3 /FontMatrix [1 0 0 1 0 0] /FontBBox [0 0 10 10] /FirstChar 0 /LastChar 255 /Widths [" + en + "] /Encoding << /Type /Encoding /Differences [0 " + ad + "] >> /CharProcs << " + cizim + ">> >>";
        }
        var basl = new StringBuilder(); var gov = new StringBuilder(); var icteki = new List<int>();
        foreach (var n in duz) { icteki.Add(n.Key); basl.Append(n.Key + " " + gov.Length + " "); gov.Append(n.Value + "\n"); }
        akislar[5] = new KeyValuePair<string, byte[]>("/Type /ObjStm /N " + duz.Count + " /First " + basl.Length + " /Filter [/FlateDecode] ", Sikistir(L1.GetBytes(basl.ToString() + gov)));
        var d = new MemoryStream(); Action<string> yz = t => { var b = L1.GetBytes(t); d.Write(b, 0, b.Length); }; var yer = new Dictionary<int, long>();
        yz("%PDF-1.5\n");
        foreach (var n in akislar)
        {
            yer[n.Key] = d.Length; yz(n.Key + " 0 obj\n<< " + n.Value.Key + "/Length " + n.Value.Value.Length + " >>\nstream\n"); d.Write(n.Value.Value, 0, n.Value.Value.Length); yz("\nendstream\nendobj\n");
        }
        long dizinYeri = d.Length; yer[10] = dizinYeri; int adet = 32 + 2 * sayfalar.Count; var dizin = new MemoryStream();
        for (int n = 0; n < adet; n++)
        {
            int tur = yer.ContainsKey(n) ? 1 : icteki.Contains(n) ? 2 : 0; long a = tur == 1 ? yer[n] : tur == 2 ? 5 : 0; int c = tur == 2 ? icteki.IndexOf(n) : tur == 0 ? 65535 : 0;
            dizin.WriteByte((byte)tur); for (int k = 3; k >= 0; k--) dizin.WriteByte((byte)(a >> (8 * k))); dizin.WriteByte((byte)(c >> 8)); dizin.WriteByte((byte)c);
        }
        yz("10 0 obj\n<< /Type /XRef /Size " + adet + " /W [1 4 2] /Root 1 0 R /Length " + dizin.Length + " >>\nstream\n"); d.Write(dizin.ToArray(), 0, (int)dizin.Length);
        yz("\nendstream\nendobj\nstartxref\n" + dizinYeri + "\n%%EOF\n"); File.WriteAllBytes(yol, d.ToArray());
    }
    static byte[] Sikistir(byte[] b)
    {
        var m = new MemoryStream(); m.WriteByte(0x78); m.WriteByte(0x9C);
        using (var z = new System.IO.Compression.DeflateStream(m, System.IO.Compression.CompressionMode.Compress, true)) z.Write(b, 0, b.Length);
        uint s1 = 1, s2 = 0; foreach (var x in b) { s1 = (s1 + x) % 65521; s2 = (s2 + s1) % 65521; }
        foreach (var x in new[] { s2 >> 8, s2, s1 >> 8, s1 }) m.WriteByte((byte)x);
        return m.ToArray();
    }

    // sifre null: sifresiz.
    public static void Yaz(string yol, string icerik, string sifre, bool hamKod = false)
    {
        var govde = L1.GetBytes(icerik); const int izin = -4; string ek = ""; var id = Ilk(Md5(govde), 16);
        if (sifre != null)
        {
            var o = Rc4(Ilk(Md5(Doldur("sahip")), 5), Doldur(sifre));
            var k = Ilk(Md5(Doldur(sifre), o, BitConverter.GetBytes(izin), id), 5);
            govde = Rc4(Ilk(Md5(k, new byte[] { 4, 0, 0, 0, 0 }), 10), govde);
            ek = "/Encrypt << /Filter /Standard /V 1 /R 2 /O " + Hex(o) + " /U " + Hex(Rc4(k, Dolgu)) + " /P " + izin + " >> ";
        }
        var nesneler = new List<string> {
            "<< /Type /Catalog /Pages 2 0 R >>",
            "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>",
            "<< /Length " + govde.Length + " >>\nstream\n" + L1.GetString(govde) + "\nendstream",
            "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica " + (hamKod ? HamKodlama() : "") + ">>" };
        var sb = new StringBuilder("%PDF-1.4\n"); var yer = new List<int>();
        for (int i = 0; i < nesneler.Count; i++) { yer.Add(sb.Length); sb.Append((i + 1) + " 0 obj\n" + nesneler[i] + "\nendobj\n"); }
        int x = sb.Length; sb.Append("xref\n0 6\n0000000000 65535 f \n");
        foreach (var y in yer) sb.Append(y.ToString("0000000000") + " 00000 n \n");
        sb.Append("trailer\n<< /Size 6 /Root 1 0 R /ID [" + Hex(id) + Hex(id) + "] " + ek + ">>\nstartxref\n" + x + "\n%%EOF\n");
        File.WriteAllBytes(yol, L1.GetBytes(sb.ToString()));
    }
}
'@
