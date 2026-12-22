// Akbank ekstresinin PDF okuyucusu. iPhone'daki okuyucunun ilk örneğidir: aynı kurallar Swift'e taşınır.
// Harfler Type3 yazı tiplerinde EBCDIC (500) koduyla durur. ı, İ, ş, Ş, ğ, Ğ için ise her yazı tipi
// kendi kodunu kullanır; bunlar bilinen sözcüklerden çıkarılır (HarfCozucu).
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;

namespace GelirGider
{
    public sealed class Ad { public string D; }
    public sealed class Ref { public int No; }
    public sealed class Islec { public string D; }
    public sealed class Akis { public Dictionary<string, object> S; public byte[] Ham; }

    public sealed class Harf
    {
        public int Sayfa, Kod;
        public double X, Y, Son;
        public string Yazi;   // yazı tipinin nesne numarası
        public char C;
        public bool Belirsiz; // C henüz bilinmiyor
    }

    public sealed class Parca { public double X1, X2; public string Metin; }
    public sealed class Satir { public int Sayfa; public double Y; public List<Parca> Parcalar = new List<Parca>(); }

    sealed class Cozumleyici
    {
        readonly byte[] b; public int P; readonly bool refOku;
        public Cozumleyici(byte[] veri, int bas, bool refler) { b = veri; P = bas; refOku = refler; }
        static bool Bosluk(int c) { return c == 0 || c == 9 || c == 10 || c == 12 || c == 13 || c == 32; }
        static bool Ayrac(int c) { return "()<>[]{}/%".IndexOf((char)c) >= 0; }
        public void Atla()
        {
            while (P < b.Length)
            {
                if (Bosluk(b[P])) P++;
                else if (b[P] == '%') while (P < b.Length && b[P] != 10 && b[P] != 13) P++;
                else break;
            }
        }
        // Veri bitince null, PDF null'u için DBNull döner.
        public object Oku()
        {
            Atla();
            if (P >= b.Length) return null;
            char c = (char)b[P];
            if (c == '/') { P++; return new Ad { D = AdOku() }; }
            if (c == '(') return Yazi();
            if (c == '<' && P + 1 < b.Length && b[P + 1] == '<') { P += 2; return Sozluk(); }
            if (c == '<') return Onaltilik();
            if (c == '[')
            {
                P++; var l = new List<object>();
                while (true) { Atla(); if (P >= b.Length) return l; if (b[P] == ']') { P++; return l; } l.Add(Oku()); }
            }
            if (c == ']' || c == '>' || c == ')' || c == '{' || c == '}') { P++; return new Islec { D = c.ToString() }; }
            int s = P; while (P < b.Length && !Bosluk(b[P]) && !Ayrac(b[P])) P++;
            var t = Encoding.ASCII.GetString(b, s, P - s);
            double d;
            if (double.TryParse(t, NumberStyles.Float, CultureInfo.InvariantCulture, out d) && (char.IsDigit(c) || c == '-' || c == '+' || c == '.'))
            {
                if (refOku && t.All(char.IsDigit))
                {
                    var m = Regex.Match(Encoding.ASCII.GetString(b, P, Math.Min(16, b.Length - P)), @"^\s+\d+\s+R(?![A-Za-z])");
                    if (m.Success) { P += m.Length; return new Ref { No = (int)d }; }
                }
                return d;
            }
            if (t == "true") return true; if (t == "false") return false; if (t == "null") return DBNull.Value;
            return new Islec { D = t };
        }
        string AdOku()
        {
            var sb = new StringBuilder();
            while (P < b.Length && !Bosluk(b[P]) && !Ayrac(b[P]))
            {
                if (b[P] == '#' && P + 2 < b.Length) { sb.Append((char)Convert.ToInt32("" + (char)b[P + 1] + (char)b[P + 2], 16)); P += 3; }
                else sb.Append((char)b[P++]);
            }
            return sb.ToString();
        }
        Dictionary<string, object> Sozluk()
        {
            var d = new Dictionary<string, object>();
            while (true)
            {
                Atla(); if (P >= b.Length) return d;
                if (b[P] == '>') { P += 2; return d; }
                var k = Oku() as Ad; if (k == null) continue;
                d[k.D] = Oku();
            }
        }
        byte[] Onaltilik()
        {
            P++; var h = new StringBuilder();
            while (P < b.Length && b[P] != '>') { if (Uri.IsHexDigit((char)b[P])) h.Append((char)b[P]); P++; }
            P++; if (h.Length % 2 == 1) h.Append('0');
            var o = new byte[h.Length / 2]; for (int i = 0; i < o.Length; i++) o[i] = Convert.ToByte(h.ToString(i * 2, 2), 16);
            return o;
        }
        byte[] Yazi()
        {
            P++; var o = new List<byte>(); int derinlik = 1;
            while (P < b.Length)
            {
                byte c = b[P++];
                if (c == '\\' && P < b.Length)
                {
                    c = b[P++];
                    if (c >= '0' && c <= '7')
                    {
                        int v = c - '0'; for (int i = 0; i < 2 && P < b.Length && b[P] >= '0' && b[P] <= '7'; i++) v = v * 8 + b[P++] - '0';
                        o.Add((byte)v);
                    }
                    else if (c == 13) { if (P < b.Length && b[P] == 10) P++; }
                    else if (c != 10) { int k = "nrtbf".IndexOf((char)c); o.Add(k < 0 ? c : (byte)"\n\r\t\b\f"[k]); }
                    continue;
                }
                if (c == '(') derinlik++;
                else if (c == ')' && --derinlik == 0) break;
                o.Add(c);
            }
            return o.ToArray();
        }
    }

    public sealed class PdfBelge
    {
        static readonly Encoding L1 = Encoding.GetEncoding(28591);
        static readonly Encoding E500 = Encoding.GetEncoding(500);
        readonly Dictionary<int, object> nesne = new Dictionary<int, object>();
        public readonly List<Harf> Harfler = new List<Harf>();
        public readonly SortedSet<string> Uyarilar = new SortedSet<string>();
        public int DonukHarf, CiftHarf;

        public PdfBelge(byte[] veri)
        {
            var metin = L1.GetString(veri);
            var kalip = new Regex(@"(?<!\d)(\d+)\s+\d+\s+obj\b"); int p = 0;
            for (var m = kalip.Match(metin, p); m.Success; m = kalip.Match(metin, p))
            {
                var c = new Cozumleyici(veri, m.Index + m.Length, true); var o = c.Oku(); c.Atla(); p = Math.Max(c.P, m.Index + m.Length);
                var s = o as Dictionary<string, object>;
                if (s != null && string.CompareOrdinal(metin, c.P, "stream", 0, 6) == 0)
                {
                    int bas = c.P + 6; if (veri[bas] == 13) bas++; if (veri[bas] == 10) bas++;
                    int son = -1; object u; if (s.TryGetValue("Length", out u) && u is double) son = bas + (int)(double)u;
                    if (son < 0 || son > veri.Length || !metin.Substring(son, Math.Min(12, veri.Length - son)).TrimStart().StartsWith("endstream"))
                        son = metin.IndexOf("endstream", bas, StringComparison.Ordinal);
                    if (son < 0) son = veri.Length;
                    var ham = new byte[son - bas]; Array.Copy(veri, bas, ham, 0, ham.Length);
                    o = new Akis { S = s, Ham = ham }; p = son;
                }
                nesne[int.Parse(m.Groups[1].Value)] = o;
            }
            if (Regex.IsMatch(metin, @"/Encrypt\b")) { Uyarilar.Add("şifreli"); return; }
            foreach (var a in nesne.Values.OfType<Akis>().Where(a => AdMi(a.S, "Type", "ObjStm")).ToList())
            {
                var ic = Ac(a); var c = new Cozumleyici(ic, 0, true); int n = (int)Sayi(a.S, "N", 0), ilk = (int)Sayi(a.S, "First", 0);
                var yer = new List<int[]>(); for (int i = 0; i < n; i++) yer.Add(new[] { (int)(double)c.Oku(), (int)(double)c.Oku() });
                foreach (var y in yer) if (!nesne.ContainsKey(y[0])) nesne[y[0]] = new Cozumleyici(ic, ilk + y[1], true).Oku();
            }
            var kok = nesne.Values.OfType<Dictionary<string, object>>().LastOrDefault(d => AdMi(d, "Type", "Catalog"));
            if (kok == null) { Uyarilar.Add("sayfa yok"); return; }
            int sayfa = 0; Gez(Al(kok, "Pages") as Dictionary<string, object>, null, ref sayfa, 0);
            CiftleriAt();
        }

        // Kalın görünsün diye üst üste basılan aynı harfin biri atılır.
        void CiftleriAt()
        {
            var at = new HashSet<Harf>();
            foreach (var g in Harfler.GroupBy(h => h.Sayfa * 256 + h.Kod))
            {
                var l = g.OrderBy(h => h.X).ToList();
                for (int i = 0; i < l.Count; i++) for (int j = i + 1; j < l.Count && l[j].X - l[i].X < 0.8; j++) if (Math.Abs(l[j].Y - l[i].Y) < 0.8) at.Add(l[j]);
            }
            CiftHarf = at.Count; Harfler.RemoveAll(at.Contains);
        }

        object Coz(object o) { for (int i = 0; o is Ref && i < 20; i++) { object x; o = nesne.TryGetValue(((Ref)o).No, out x) ? x : null; } return o; }
        object Al(Dictionary<string, object> d, string k) { object o; return d != null && d.TryGetValue(k, out o) ? Coz(o) : null; }
        bool AdMi(Dictionary<string, object> d, string k, string v) { var a = Al(d, k) as Ad; return a != null && a.D == v; }
        double Sayi(Dictionary<string, object> d, string k, double yoksa) { var o = Al(d, k); return o is double ? (double)o : yoksa; }

        byte[] Ac(Akis a)
        {
            var f = Al(a.S, "Filter"); var l = f as List<object> ?? (f == null ? new List<object>() : new List<object> { f }); var v = a.Ham;
            foreach (var x in l)
            {
                var ad = ((Ad)Coz(x)).D;
                if (ad != "FlateDecode" && ad != "Fl") { Uyarilar.Add("süzgeç " + ad); return new byte[0]; }
                if (Sayi(Al(a.S, "DecodeParms") as Dictionary<string, object>, "Predictor", 1) > 1) Uyarilar.Add("öngörülü sıkıştırma");
                var cikti = new MemoryStream();
                try { using (var z = new DeflateStream(new MemoryStream(v, 2, v.Length - 2), CompressionMode.Decompress)) z.CopyTo(cikti); }
                catch (InvalidDataException) { Uyarilar.Add("yarım sıkıştırma"); }
                v = cikti.ToArray();
            }
            return v;
        }

        void Gez(Dictionary<string, object> d, Dictionary<string, object> kaynak, ref int sayfa, int derinlik)
        {
            if (d == null || derinlik > 40) return;
            kaynak = Al(d, "Resources") as Dictionary<string, object> ?? kaynak;
            var cocuk = Al(d, "Kids") as List<object>;
            if (cocuk != null) { foreach (var c in cocuk) Gez(Coz(c) as Dictionary<string, object>, kaynak, ref sayfa, derinlik + 1); return; }
            sayfa++;
            var ic = Al(d, "Contents"); var l = ic as List<object> ?? new List<object> { ic }; var hepsi = new MemoryStream();
            foreach (var x in l) { var a = Coz(x) as Akis; if (a == null) continue; var v = Ac(a); hepsi.Write(v, 0, v.Length); hepsi.WriteByte(10); }
            Calistir(hepsi.ToArray(), kaynak, new double[] { 1, 0, 0, 1, 0, 0 }, sayfa, 0);
        }

        sealed class YaziTipi { public string No; public bool Iki; public int Ilk; public List<double> En; public double Olcek; }
        readonly Dictionary<object, YaziTipi> tipler = new Dictionary<object, YaziTipi>();
        YaziTipi Tip(Dictionary<string, object> kaynak, string ad)
        {
            var hepsi = Al(kaynak, "Font") as Dictionary<string, object>; var f = Al(hepsi, ad) as Dictionary<string, object>; if (f == null) return null;
            YaziTipi t; if (tipler.TryGetValue(f, out t)) return t;
            var r = hepsi[ad] as Ref; var fm = Al(f, "FontMatrix") as List<object>; var en = Al(f, "Widths") as List<object>;
            t = new YaziTipi {
                No = r != null ? r.No.ToString() : ad, Iki = AdMi(f, "Subtype", "Type0"), Ilk = (int)Sayi(f, "FirstChar", 0),
                En = en == null ? new List<double>() : en.Select(x => { var y = Coz(x); return y is double ? (double)y : 0; }).ToList(),
                Olcek = AdMi(f, "Subtype", "Type3") && fm != null ? (double)Coz(fm[0]) : 0.001 };
            if (t.Iki) Uyarilar.Add("Type0 yazı tipi");
            return tipler[f] = t;
        }

        static double[] Carp(double[] a, double[] b)
        {
            return new[] { a[0] * b[0] + a[1] * b[2], a[0] * b[1] + a[1] * b[3], a[2] * b[0] + a[3] * b[2], a[2] * b[1] + a[3] * b[3],
                a[4] * b[0] + a[5] * b[2] + b[4], a[4] * b[1] + a[5] * b[3] + b[5] };
        }

        sealed class Durum { public double[] M; public YaziTipi F; public double Boy, Tc, Tw, Tz = 1, Tl, Ts; public Durum Kopya() { return (Durum)MemberwiseClone(); } }

        void Calistir(byte[] icerik, Dictionary<string, object> kaynak, double[] ctm, int sayfa, int derinlik)
        {
            var c = new Cozumleyici(icerik, 0, false); var y = new List<object>(); var g = new Durum { M = ctm }; var yigin = new Stack<Durum>();
            double[] tm = { 1, 0, 0, 1, 0, 0 }, tlm = tm;
            Func<int, double> S = i => i < y.Count && y[i] is double ? (double)y[i] : 0;
            Action<double, double> Kay = (dx, dy) => { tlm = Carp(new[] { 1, 0, 0, 1, dx, dy }, tlm); tm = tlm; };
            Action<object> Yaz = o =>
            {
                var b = o as byte[]; if (b == null || g.F == null || g.F.Iki) return;
                foreach (var k in b)
                {
                    int i = k - g.F.Ilk; double w = i >= 0 && i < g.F.En.Count ? g.F.En[i] * g.F.Olcek : 0;
                    double ilerle = (w * g.Boy + g.Tc + (k == 32 ? g.Tw : 0)) * g.Tz;
                    var bas = Carp(new[] { 1, 0, 0, 1, 0, g.Ts }, Carp(tm, g.M));
                    tm = Carp(new[] { 1, 0, 0, 1, ilerle, 0 }, tm); var son = Carp(tm, g.M);
                    if (Math.Abs(bas[1]) > Math.Abs(bas[0])) { DonukHarf++; continue; }
                    var ch = E500.GetString(new[] { k })[0]; bool bilinen = ch >= ' ' && ch <= '~' || "öÖüÜçÇ".IndexOf(ch) >= 0;
                    Harfler.Add(new Harf { Sayfa = sayfa, Kod = k, X = bas[4], Y = bas[5], Son = son[4], Yazi = g.F.No, C = bilinen ? ch : '¿', Belirsiz = !bilinen });
                }
            };
            for (object o = c.Oku(); o != null; o = c.Oku())
            {
                var op = o as Islec; if (op == null) { y.Add(o); continue; }
                switch (op.D)
                {
                    case "q": yigin.Push(g.Kopya()); break;
                    case "Q": if (yigin.Count > 0) g = yigin.Pop(); break;
                    case "cm": g.M = Carp(new[] { S(0), S(1), S(2), S(3), S(4), S(5) }, g.M); break;
                    case "BT": tm = tlm = new double[] { 1, 0, 0, 1, 0, 0 }; break;
                    case "Tf": if (y.Count > 1 && y[0] is Ad) { g.F = Tip(kaynak, ((Ad)y[0]).D); g.Boy = S(1); } break;
                    case "Tm": tm = tlm = new[] { S(0), S(1), S(2), S(3), S(4), S(5) }; break;
                    case "Td": Kay(S(0), S(1)); break;
                    case "TD": g.Tl = -S(1); Kay(S(0), S(1)); break;
                    case "T*": Kay(0, -g.Tl); break;
                    case "Tc": g.Tc = S(0); break;
                    case "Tw": g.Tw = S(0); break;
                    case "Tz": g.Tz = S(0) / 100; break;
                    case "TL": g.Tl = S(0); break;
                    case "Ts": g.Ts = S(0); break;
                    case "Tj": if (y.Count > 0) Yaz(y[0]); break;
                    case "'": Kay(0, -g.Tl); if (y.Count > 0) Yaz(y[0]); break;
                    case "\"": g.Tw = S(0); g.Tc = S(1); Kay(0, -g.Tl); if (y.Count > 2) Yaz(y[2]); break;
                    case "TJ":
                        var l = y.Count > 0 ? y[0] as List<object> : null; if (l == null) break;
                        foreach (var x in l) if (x is double) tm = Carp(new[] { 1, 0, 0, 1, -(double)x / 1000 * g.Boy * g.Tz, 0 }, tm); else Yaz(x);
                        break;
                    case "Do":
                        var xo = y.Count > 0 && y[0] is Ad ? Al(Al(kaynak, "XObject") as Dictionary<string, object>, ((Ad)y[0]).D) as Akis : null;
                        if (xo == null || !AdMi(xo.S, "Subtype", "Form") || derinlik > 8) break;
                        var fm = Al(xo.S, "Matrix") as List<object>;
                        var m = fm == null ? g.M : Carp(fm.Select(v => (double)Coz(v)).ToArray(), g.M);
                        Calistir(Ac(xo), Al(xo.S, "Resources") as Dictionary<string, object> ?? kaynak, m, sayfa, derinlik + 1);
                        break;
                    case "ID": // satır içi resim: EI'ye kadar atla
                        while (c.P + 2 < icerik.Length && !(icerik[c.P] == 'E' && icerik[c.P + 1] == 'I' && icerik[c.P + 2] <= 32 && icerik[c.P - 1] <= 32)) c.P++;
                        c.P += 2; break;
                }
                y.Clear();
            }
        }

        // Aynı yükseklikteki harfleri satır, aralarında boşluk olanları ayrı parça yapar.
        public List<Satir> Satirlar(double yTol, double aralik)
        {
            var sonuc = new List<Satir>();
            foreach (var sayfa in Harfler.GroupBy(h => h.Sayfa).OrderBy(s => s.Key))
            {
                var kume = new List<List<Harf>>();
                foreach (var h in sayfa.OrderByDescending(h => h.Y))
                    if (kume.Count > 0 && kume[kume.Count - 1][0].Y - h.Y <= yTol) kume[kume.Count - 1].Add(h); else kume.Add(new List<Harf> { h });
                foreach (var k in kume)
                {
                    var s = new Satir { Sayfa = sayfa.Key, Y = k[0].Y }; var sb = new StringBuilder(); double bas = 0, son = 0;
                    Action bitir = () => { var t = Regex.Replace(sb.ToString(), " +", " ").Trim(); if (t != "") s.Parcalar.Add(new Parca { X1 = bas, X2 = son, Metin = t }); sb.Clear(); };
                    foreach (var h in k.OrderBy(h => h.X))
                    {
                        if (h.C == ' ') { if (sb.Length > 0) sb.Append(' '); continue; }
                        if (sb.Length > 0 && h.X - son > aralik) bitir();
                        if (sb.Length == 0) bas = h.X;
                        sb.Append(h.C); son = h.Son;
                    }
                    bitir(); if (s.Parcalar.Count > 0) sonuc.Add(s);
                }
            }
            return sonuc;
        }
    }

    // Yazı tipine özel kodları bilinen sözcüklerle eşleştirir: "Tutar?" ancak "Tutarı" olabilir.
    public sealed class HarfCozucu
    {
        static readonly CultureInfo Tr = CultureInfo.GetCultureInfo("tr-TR");
        readonly ILookup<int, string> sozluk;
        public readonly List<string> Rapor = new List<string>();
        public HarfCozucu(IEnumerable<string> sozcukler) { sozluk = sozcukler.Select(s => s.ToLower(Tr)).Distinct().ToLookup(s => s.Length); }

        public void Coz(List<Harf> harfler)
        {
            var sozcukler = Sozcukler(harfler);
            var oy = new Dictionary<string, Dictionary<char, int>>(); // "yazı:kod" -> harf -> oy
            foreach (var s in sozcukler)
            {
                if (!s.Any(h => h.Belirsiz) || s.Count(h => !h.Belirsiz) < 2) continue;
                var uyan = sozluk[s.Count].Select(w => Esle(s, w)).Where(e => e != null).ToList();
                if (uyan.Count == 0 || uyan.Any(e => !e.SequenceEqual(uyan[0]))) continue;
                for (int i = 0; i < s.Count; i++)
                {
                    if (!s[i].Belirsiz || uyan[0][i] == '\0') continue;
                    var k = s[i].Yazi + ":" + s[i].Kod; Dictionary<char, int> d; if (!oy.TryGetValue(k, out d)) oy[k] = d = new Dictionary<char, int>();
                    int n; d.TryGetValue(uyan[0][i], out n); d[uyan[0][i]] = n + 1;
                }
            }
            var karar = new Dictionary<string, char>();
            foreach (var yazi in oy.SelectMany(o => o.Value.Select(v => new { Yazi = o.Key.Split(':')[0], Anahtar = o.Key, Harf = v.Key, Oy = v.Value })).GroupBy(x => x.Yazi))
            {
                var alinan = new HashSet<char>();
                foreach (var x in yazi.OrderByDescending(x => x.Oy)) if (!karar.ContainsKey(x.Anahtar) && alinan.Add(x.Harf)) karar[x.Anahtar] = x.Harf;
            }
            foreach (var yazi in harfler.Where(h => h.Belirsiz).GroupBy(h => h.Yazi).OrderBy(y => y.Key.Length).ThenBy(y => y.Key))
            {
                var bilgi = new List<string>();
                foreach (var kod in yazi.GroupBy(h => h.Kod).OrderBy(k => k.Key))
                {
                    char c; Dictionary<char, int> d; var k = yazi.Key + ":" + kod.Key; string ad = kod.Key.ToString("X2");
                    if (karar.TryGetValue(k, out c)) { oy.TryGetValue(k, out d); bilgi.Add(ad + "=" + c + " (" + d[c] + "/" + d.Values.Sum() + " oy, " + kod.Count() + " yer)"); }
                    else
                    {
                        // Bu yazı tipinde kanıt yok: öbür yazı tipleri aynı kodda anlaşıyorsa o alınır.
                        var oteki = karar.Where(x => x.Key.EndsWith(":" + kod.Key)).Select(x => x.Value).Distinct().ToList();
                        if (oteki.Count == 1) { c = oteki[0]; bilgi.Add(ad + "=" + c + " (tahmin, " + kod.Count() + " yer)"); }
                        else { bilgi.Add(ad + " çözülemedi (" + kod.Count() + " yer)"); continue; }
                    }
                    foreach (var h in kod) { h.C = c; h.Belirsiz = false; }
                }
                Rapor.Add("yazı " + yazi.Key + ": " + string.Join(", ", bilgi));
            }
        }

        static List<List<Harf>> Sozcukler(List<Harf> harfler)
        {
            var l = new List<List<Harf>>(); List<Harf> s = null; Harf once = null;
            foreach (var h in harfler)
            {
                bool harfMi = h.Belirsiz || char.IsLetter(h.C);
                bool bitisik = once != null && once.Yazi == h.Yazi && once.Sayfa == h.Sayfa && Math.Abs(once.Y - h.Y) < 0.5 && Math.Abs(h.X - once.Son) < 1.5;
                if (!harfMi) s = null; else { if (s == null || !bitisik) l.Add(s = new List<Harf>()); s.Add(h); }
                once = h;
            }
            return l;
        }

        // Sözcük uyarsa belirsiz yerlerin harfleri; büyük/küçük kararsızsa '\0'. Uymazsa null.
        static char[] Esle(List<Harf> s, string w)
        {
            var o = new char[s.Count];
            var ic = s.Skip(1).Where(h => !h.Belirsiz).ToList();
            bool buyuk = ic.Count > 0 && ic.All(h => char.IsUpper(h.C)), kucuk = ic.Count > 0 && ic.All(h => char.IsLower(h.C));
            if (!buyuk && !kucuk) return null;
            for (int i = 0; i < w.Length; i++)
            {
                if (!s[i].Belirsiz) { if (char.ToLower(s[i].C, Tr) != w[i]) return null; continue; }
                bool b = buyuk || i == 0;
                // I ve i sıradan kodla yazılır; belirsiz olan yalnızca İ ve ı olabilir.
                if (w[i] == 'i') { if (!b) return null; o[i] = 'İ'; }
                else if (w[i] == 'ı') { if (b) return null; o[i] = 'ı'; }
                else if (w[i] == 'ş' || w[i] == 'ğ') o[i] = buyuk ? char.ToUpper(w[i], Tr) : i == 0 ? '\0' : w[i];
                else return null;
            }
            return o;
        }
    }

    // Okunan tutarların ekstredeki toplamlarla tutup tutmadığı. Rakam yazmaz, yalnızca evet/hayır.
    public static class EkstreKontrol
    {
        sealed class Tutar { public int Sayfa; public double X1, X2, Y; public decimal D; }
        static readonly Regex Kalip = new Regex(@"^(\d{1,3}(?:,\d{3})*\.\d{2})\s*(\(-\)|-)?(?: TL)?$");

        public static List<string> Bak(List<Satir> satirlar)
        {
            var hepsi = new List<Tutar>();
            foreach (var s in satirlar) foreach (var p in s.Parcalar)
            {
                var m = Kalip.Match(p.Metin); if (!m.Success) continue;
                var d = decimal.Parse(m.Groups[1].Value, NumberStyles.Number, CultureInfo.InvariantCulture);
                hepsi.Add(new Tutar { Sayfa = s.Sayfa, X1 = p.X1, X2 = p.X2, Y = s.Y, D = m.Groups[2].Success ? -d : d });
            }
            var genel = Yaninda(satirlar, hepsi, "Genel Toplam"); var borc = Yaninda(satirlar, hepsi, "Dönem Borcu");
            var r = new List<string>();
            if (genel == null) { r.Add("Genel Toplam bulunamadı"); return r; }
            var sutun = hepsi.Where(t => t != genel && (t.Sayfa < genel.Sayfa || t.Y > genel.Y) && t.X1 < genel.X2 && t.X2 > genel.X1 && (borc == null || t.Sayfa > borc.Sayfa || t.Y < borc.Y - 40)).ToList();
            decimal arti = sutun.Where(t => t.D > 0).Sum(t => t.D), eksi = -sutun.Where(t => t.D < 0).Sum(t => t.D);
            r.Add("Tutar sütunu: " + sutun.Count(t => t.D > 0) + " artı, " + sutun.Count(t => t.D < 0) + " eksi");
            if (borc == null) r.Add("Dönem Borcu bulunamadı"); else r.Add("Genel Toplam = Dönem Borcu: " + (genel.D == borc.D ? "evet" : "hayır"));
            if (arti - eksi == genel.D) r.Add("artılar - eksiler = Genel Toplam: evet");
            else if (arti == genel.D) r.Add("artılar = Genel Toplam: evet");
            else
            {
                r.Add("artılar - eksiler = Genel Toplam: hayır");
                for (int i = 0; i < sutun.Count; i++)
                {
                    if (arti - eksi - sutun[i].D == genel.D) r.Add((i + 1) + ". tutar çıkarılınca tutuyor");
                    if (arti - sutun[i].D == genel.D) r.Add("yalnızca artılar, " + (i + 1) + ". tutar çıkarılınca tutuyor");
                }
                if (borc != null && arti - eksi == borc.D) r.Add("artılar - eksiler = Dönem Borcu: evet");
            }
            return r;
        }

        static Tutar Yaninda(List<Satir> satirlar, List<Tutar> hepsi, string baslik)
        {
            foreach (var s in satirlar) foreach (var p in s.Parcalar.Where(p => p.Metin.StartsWith(baslik)))
            {
                var t = hepsi.Where(h => h.Sayfa == s.Sayfa && Math.Abs(h.Y - s.Y) < 5 && h.X1 > p.X1).OrderBy(h => h.X1).FirstOrDefault(); if (t != null) return t;
            }
            return null;
        }
    }
}
