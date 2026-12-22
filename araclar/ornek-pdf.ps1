# Testler icin kucuk PDF'ler uretir (istenirse 40 bit RC4 ile sifreli). Yalnizca testler.ps1 kullanir.
Add-Type -TypeDefinition @'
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
