// Akbank ekstresinin PDF okuyucusu. iPhone'daki okuyucunun ilk örneğidir: aynı kurallar Swift'e taşınır.
// Harfler Type3 yazı tiplerinde EBCDIC (500) koduyla durur. ı İ ş Ş ğ Ğ ayrı bir yazı tipindedir (HarfCozucu).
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
        public string Ad;     // yazı tipindeki şekil adı
        public double Alt, Ust, Genis, Boy; // şeklin taban çizgisine göre yeri; şekil bulunamazsa 0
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

        sealed class YaziTipi { public string No; public bool Iki; public int Ilk; public List<double> En; public double Olcek, DikeyOlcek; public Dictionary<int, string> Adlar = new Dictionary<int, string>(); public Dictionary<string, object> Cizim, Kaynak; public Dictionary<int, double[]> Kutu = new Dictionary<int, double[]>(); }
        readonly Dictionary<object, YaziTipi> tipler = new Dictionary<object, YaziTipi>();
        YaziTipi Tip(Dictionary<string, object> kaynak, string ad)
        {
            var hepsi = Al(kaynak, "Font") as Dictionary<string, object>; var f = Al(hepsi, ad) as Dictionary<string, object>; if (f == null) return null;
            YaziTipi t; if (tipler.TryGetValue(f, out t)) return t;
            var r = hepsi[ad] as Ref; var fm = Al(f, "FontMatrix") as List<object>; var en = Al(f, "Widths") as List<object>;
            t = new YaziTipi {
                No = r != null ? r.No.ToString() : ad, Iki = AdMi(f, "Subtype", "Type0"), Ilk = (int)Sayi(f, "FirstChar", 0),
                En = en == null ? new List<double>() : en.Select(x => { var y = Coz(x); return y is double ? (double)y : 0; }).ToList(),
                Olcek = AdMi(f, "Subtype", "Type3") && fm != null ? (double)Coz(fm[0]) : 0.001,
                DikeyOlcek = fm != null && fm.Count > 3 ? (double)Coz(fm[3]) : 0.001, Cizim = Al(f, "CharProcs") as Dictionary<string, object>, Kaynak = Al(f, "Resources") as Dictionary<string, object> ?? kaynak };
            var fark = Al(Al(f, "Encoding") as Dictionary<string, object>, "Differences") as List<object>; int kod = 0;
            foreach (var x in fark ?? new List<object>()) { var o = Coz(x); if (o is double) kod = (int)(double)o; else if (o is Ad) t.Adlar[kod++] = ((Ad)o).D; }
            if (t.Iki) Uyarilar.Add("Type0 yazı tipi");
            return tipler[f] = t;
        }

        // Harfin çizimini kaplayan kutu, yazı tipinin ölçüsüyle: sol, alt, sağ, üst. Çizim yoksa null.
        double[] Kutu(YaziTipi t, int kod)
        {
            double[] k; if (t.Kutu.TryGetValue(kod, out k)) return k;
            string ad; var a = t.Cizim != null && t.Adlar.TryGetValue(kod, out ad) ? Al(t.Cizim, ad) as Akis : null; if (a == null) return t.Kutu[kod] = null;
            var v = Ac(a); var c = new Cozumleyici(v, 0, false); var y = new List<object>(); var m = new double[] { 1, 0, 0, 1, 0, 0 }; var yigin = new Stack<double[]>();
            double[] sinir = { 1e9, 1e9, -1e9, -1e9 }, d1 = null; Func<int, double> S = i => i < y.Count && y[i] is double ? (double)y[i] : 0;
            Action<double, double> Nokta = (px, py) => {
                double qx = (px * m[0] + py * m[2] + m[4]) * t.Olcek, qy = (px * m[1] + py * m[3] + m[5]) * t.DikeyOlcek;
                sinir[0] = Math.Min(sinir[0], qx); sinir[1] = Math.Min(sinir[1], qy); sinir[2] = Math.Max(sinir[2], qx); sinir[3] = Math.Max(sinir[3], qy);
            };
            Action Birim = () => { Nokta(0, 0); Nokta(1, 0); Nokta(0, 1); Nokta(1, 1); };
            for (object o = c.Oku(); o != null; o = c.Oku())
            {
                var op = o as Islec; if (op == null) { y.Add(o); continue; }
                switch (op.D)
                {
                    case "d1": d1 = new[] { S(2) * t.Olcek, S(3) * t.DikeyOlcek, S(4) * t.Olcek, S(5) * t.DikeyOlcek }; break;
                    case "q": yigin.Push(m); break;
                    case "Q": if (yigin.Count > 0) m = yigin.Pop(); break;
                    case "cm": m = Carp(new[] { S(0), S(1), S(2), S(3), S(4), S(5) }, m); break;
                    case "m": case "l": case "c": case "v": case "y": for (int i = 0; i + 1 < y.Count; i += 2) Nokta(S(i), S(i + 1)); break;
                    case "re": Nokta(S(0), S(1)); Nokta(S(0) + S(2), S(1) + S(3)); break;
                    case "Do": Birim(); break;
                    case "ID": Birim(); ResmiAtla(c, v); break;
                }
                y.Clear();
            }
            if (sinir[2] < sinir[0]) sinir = d1 != null && d1[3] > d1[1] ? d1 : null;
            return t.Kutu[kod] = sinir;
        }
        // Satır içi resmin verisini EI'ye kadar geçer.
        static void ResmiAtla(Cozumleyici c, byte[] v)
        {
            while (c.P + 1 < v.Length && !(v[c.P] == 'E' && v[c.P + 1] == 'I' && (c.P + 2 >= v.Length || v[c.P + 2] <= 32) && v[c.P - 1] <= 32)) c.P++;
            c.P += 2;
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
                    var harf = new Harf { Sayfa = sayfa, Kod = k, X = bas[4], Y = bas[5], Son = son[4], Yazi = g.F.No, C = bilinen ? ch : '¿', Belirsiz = !bilinen };
                    double[] kutu; try { kutu = Kutu(g.F, k); } catch (Exception e) { kutu = g.F.Kutu[k] = null; Uyarilar.Add("şekil okunamadı: " + e.GetType().Name); } double olcek = g.Boy * Math.Sqrt(Math.Abs(tm[0] * tm[3] - tm[1] * tm[2])) * Math.Sqrt(Math.Abs(g.M[0] * g.M[3] - g.M[1] * g.M[2])); harf.Boy = olcek;
                    if (kutu != null) { harf.Alt = kutu[1] * olcek; harf.Ust = kutu[3] * olcek; harf.Genis = (kutu[2] - kutu[0]) * olcek; }
                    if (!g.F.Adlar.TryGetValue(k, out harf.Ad)) harf.Ad = "yok";
                    Harfler.Add(harf);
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
                    case "ID": ResmiAtla(c, icerik); break;
                }
                y.Clear();
            }
        }

        // Harfleri yüksekliğine göre satırlara ayırır; satır içinde soldan sağa dizer.
        public static List<List<Harf>> Kumele(List<Harf> harfler, double yTol)
        {
            var kume = new List<List<Harf>>();
            foreach (var h in harfler.OrderBy(h => h.Sayfa).ThenByDescending(h => h.Y))
            {
                var son = kume.Count > 0 ? kume[kume.Count - 1] : null;
                if (son != null && son[0].Sayfa == h.Sayfa && son[0].Y - h.Y <= yTol) son.Add(h); else kume.Add(new List<Harf> { h });
            }
            return kume.Select(k => k.OrderBy(h => h.X).ToList()).ToList();
        }

        // Aynı yükseklikteki harfleri satır, aralarında boşluk olanları ayrı parça yapar.
        public List<Satir> Satirlar(double yTol, double aralik)
        {
            var sonuc = new List<Satir>();
            foreach (var k in Kumele(Harfler, yTol))
            {
                var s = new Satir { Sayfa = k[0].Sayfa, Y = k.Max(h => h.Y) }; var sb = new StringBuilder(); double bas = 0, son = 0;
                Action bitir = () => { var t = Regex.Replace(sb.ToString(), " +", " ").Trim(); if (t != "") s.Parcalar.Add(new Parca { X1 = bas, X2 = son, Metin = t }); sb.Clear(); };
                foreach (var h in k)
                {
                    if (h.C == ' ') { if (sb.Length > 0) sb.Append(' '); continue; }
                    if (sb.Length > 0 && h.X - son > aralik) bitir();
                    if (sb.Length == 0) bas = h.X;
                    sb.Append(h.C); son = h.Son;
                }
                bitir(); if (s.Parcalar.Count > 0) sonuc.Add(s);
            }
            return sonuc;
        }
    }

    // Akbank ı İ ş Ş ğ Ğ harflerini ayrı bir yazı tipinden basar ve kodları metnin boyuna göre değişir;
    // bir kısmı sıradan harf koduyla aynıdır. O yazı tipinin her harfi bilinmeyen sayılır ve iki yoldan
    // bulunur: bilinen sözcükler ("Tutar?" ancak "Tutarı" olabilir) ve harfin şekli (çengel, yükseklik).
    public sealed class HarfCozucu
    {
        static readonly CultureInfo Tr = CultureInfo.GetCultureInfo("tr-TR");
        readonly ILookup<int, string> sozluk;
        public readonly List<string> Rapor = new List<string>();
        public HarfCozucu(IEnumerable<string> sozcukler) { sozluk = sozcukler.Select(s => s.ToLower(Tr)).Distinct().ToLookup(s => s.Length); }

        sealed class Kod { public string Ad; public List<Harf> Yer; public Dictionary<char, int> Sozcuk = new Dictionary<char, int>(), Sekil = new Dictionary<char, int>(); public char Karar; public string Olcu = "şekil yok"; }

        public void Coz(List<Harf> harfler)
        {
            foreach (var y in harfler.GroupBy(h => h.Yazi).Where(y => y.Count(h => h.Belirsiz) * 5 >= y.Count()))
                foreach (var h in y.Where(h => h.C != ' ')) { h.C = '¿'; h.Belirsiz = true; }
            var satirlar = PdfBelge.Kumele(harfler, 1.5); var boylar = Boylar(harfler); var olcu = new Dictionary<Harf, double[]>(); var cizgi = new HashSet<Harf>();
            foreach (var satir in satirlar)
            {
                var bilinen = satir.Where(x => !x.Belirsiz && boylar.ContainsKey(BoyAnahtari(x))).ToList(); if (bilinen.Count == 0) continue;
                foreach (var h in satir.Where(h => h.Belirsiz && h.Ust > h.Alt))
                {
                    var b = boylar[BoyAnahtari(bilinen.OrderBy(x => Math.Abs(x.X - h.X)).First())]; if (b[0] <= 0) continue;
                    // O yazı tipinde harf olmayan ince çizgiler de var; onlar atılır.
                    if (h.Ust - h.Alt < 0.3 * b[0]) cizgi.Add(h); else olcu[h] = b;
                }
            }
            if (cizgi.Count > 0) { harfler.RemoveAll(cizgi.Contains); foreach (var satir in satirlar) satir.RemoveAll(cizgi.Contains); Rapor.Add("atılan çizgi: " + cizgi.Count); }
            var kodlar = harfler.Where(h => h.Belirsiz).GroupBy(h => h.Yazi + ":" + h.Kod).ToDictionary(g => g.Key, g => new Kod { Ad = g.First().Ad, Yer = g.ToList() });
            if (kodlar.Count == 0) return;
            var sozcukler = new List<List<Harf>>();
            foreach (var satir in satirlar) Bol(satir, sozcukler);
            sozcukler = sozcukler.Where(s => s.Any(h => h.Belirsiz)).ToList();
            foreach (var s in sozcukler) SekilOyu(s, olcu, kodlar);
            // Her tur çözülen harfler sonraki turda bilinen sayılır; böylece iki bilinmeyenli sözcükler de çözülür.
            for (int tur = 0; tur < 3; tur++)
            {
                foreach (var k in kodlar.Values) k.Sozcuk.Clear();
                foreach (var s in sozcukler) SozcukOyu(s, kodlar);
                foreach (var k in kodlar.Values)
                {
                    k.Karar = Sec(k);
                    foreach (var h in k.Yer) h.C = k.Karar == '\0' ? '¿' : k.Karar;
                }
            }
            foreach (var y in kodlar.GroupBy(k => k.Key.Split(':')[0]))
            {
                Rapor.Add("yazı " + y.Key + ": " + y.Sum(k => k.Value.Yer.Count) + " yer, " + y.Count() + " kod");
                foreach (var k in y.OrderBy(k => k.Value.Yer[0].Kod))
                {
                    var v = k.Value; bool kusku = v.Karar == '\0' || v.Sozcuk.Keys.Concat(v.Sekil.Keys).Any(c => c != v.Karar);
                    Rapor.Add("  " + v.Yer[0].Kod.ToString("X2") + (v.Karar == '\0' ? " ÇÖZÜLEMEDİ" : " = " + v.Karar) + " | " + v.Yer.Count + " yer | sözcük: " + Yaz(v.Sozcuk) + " | şekil: " + Yaz(v.Sekil)
                        + " | " + v.Olcu + " | ad " + v.Ad + (kusku ? " | " + string.Join(" ", sozcukler.Where(s => s.Any(v.Yer.Contains)).Select(s => Kalip(s, v)).Distinct().Take(6)) : ""));
                }
            }
        }

        static string Yaz(Dictionary<char, int> oy) { return oy.Count == 0 ? "-" : string.Join(" ", oy.OrderByDescending(o => o.Value).Select(o => o.Key + "" + o.Value)); }
        // Rapordaki örnek: sözcüğün harfleri gizli, yalnızca bakılan kodun yeri belli.
        static string Kalip(List<Harf> s, Kod k) { return string.Concat(s.Select(h => k.Yer.Contains(h) ? "[?]" : h.Belirsiz ? "?" : char.IsUpper(h.C) ? "X" : "x")); }

        static char Sec(Kod k)
        {
            char s = Kazanan(k.Sozcuk), b = Kazanan(k.Sekil);
            if (s == '\0' || s == b) return b;
            return b == '\0' || k.Sozcuk[s] >= 2 ? s : b;
        }
        // En çok oy alan, ancak oyların en az üçte ikisi onunsa.
        static char Kazanan(Dictionary<char, int> oy)
        {
            if (oy.Count == 0) return '\0';
            var e = oy.OrderByDescending(o => o.Value).First(); return e.Value * 3 >= oy.Values.Sum() * 2 ? e.Key : '\0';
        }
        static void Ekle(Dictionary<char, int> oy, char c) { int n; oy.TryGetValue(c, out n); oy[c] = n + 1; }

        static void Bol(List<Harf> satir, List<List<Harf>> sonuc)
        {
            List<Harf> s = null; Harf once = null;
            foreach (var h in satir)
            {
                if (!h.Belirsiz && !char.IsLetter(h.C)) s = null;
                else { if (s == null || h.X - once.Son > 1.5) sonuc.Add(s = new List<Harf>()); s.Add(h); }
                once = h;
            }
        }

        // 1: büyük harfli sözcük, 0: küçük, -1: belli değil. İlk harfe bakılmaz.
        static int Bicim(List<Harf> s)
        {
            var ic = s.Skip(1).Where(h => !h.Belirsiz).ToList();
            return ic.Count == 0 ? -1 : ic.All(h => char.IsUpper(h.C)) ? 1 : ic.All(h => char.IsLower(h.C)) ? 0 : -1;
        }

        void SozcukOyu(List<Harf> s, Dictionary<string, Kod> kodlar)
        {
            int bicim = Bicim(s); if (bicim < 0 || s.Count(h => !h.Belirsiz) < 2) return;
            var uyan = sozluk[s.Count].Select(w => Esle(s, w, bicim == 1)).Where(e => e != null).ToList(); if (uyan.Count == 0) return;
            for (int i = 0; i < s.Count; i++)
                if (s[i].Belirsiz && uyan[0][i] != '\0' && uyan.All(e => e[i] == uyan[0][i])) Ekle(kodlar[s[i].Yazi + ":" + s[i].Kod].Sozcuk, uyan[0][i]);
        }

        // Sözcük uyarsa bilinmeyen yerlerin harfleri; büyük/küçük kararsızsa '\0'. Uymazsa null.
        static char[] Esle(List<Harf> s, string w, bool buyuk)
        {
            var o = new char[s.Count];
            for (int i = 0; i < w.Length; i++)
            {
                if (!s[i].Belirsiz) { if (char.ToLower(s[i].C, Tr) != w[i]) return null; continue; }
                bool b = buyuk || i == 0;
                // I ve i sıradan kodla yazılır; bilinmeyen yalnızca İ ve ı olabilir.
                if (w[i] == 'i') { if (!b) return null; o[i] = 'İ'; }
                else if (w[i] == 'ı') { if (b) return null; o[i] = 'ı'; }
                else if (w[i] == 'ş' || w[i] == 'ğ') o[i] = buyuk ? char.ToUpper(w[i], Tr) : i == 0 ? (w[i] == 'ş' ? '\0' : 'Ğ') : w[i];
                else return null;
                // Önceki turda bulunan harfle çelişen sözcük sayılmaz.
                if (s[i].C != '¿' && o[i] != '\0' && s[i].C != o[i]) return null;
            }
            return o;
        }

        // Yazı tipi başına küçük (x) ve büyük (H) harf boyu.
        static Dictionary<string, double[]> Boylar(List<Harf> harfler)
        {
            return harfler.Where(h => !h.Belirsiz && h.Ust > 0).GroupBy(BoyAnahtari).ToDictionary(g => g.Key, g => {
                double k = Orta(g.Where(h => "acemnorsuvxz".IndexOf(h.C) >= 0)), b = Orta(g.Where(h => "ABDEFHIKLMNPRTUVYZ".IndexOf(h.C) >= 0));
                return new[] { k > 0 ? k : b * 0.73, b > 0 ? b : k / 0.73 };
            });
        }
        static string BoyAnahtari(Harf h) { return h.Yazi + ":" + h.Boy.ToString("0.0", CultureInfo.InvariantCulture); }
        static double Orta(IEnumerable<Harf> l) { var u = l.Select(h => h.Ust).OrderBy(x => x).ToList(); return u.Count == 0 ? 0 : u[u.Count / 2]; }

        void SekilOyu(List<Harf> s, Dictionary<Harf, double[]> olcu, Dictionary<string, Kod> kodlar)
        {
            int bicim = Bicim(s);
            for (int i = 0; i < s.Count; i++)
            {
                var h = s[i]; double[] b; if (!olcu.TryGetValue(h, out b)) continue; double kucuk = b[0], buyuk = b[1];
                var kod = kodlar[h.Yazi + ":" + h.Kod]; bool cengel = h.Alt < -0.15 * kucuk, dar = h.Genis < 0.6 * buyuk; char c;
                kod.Olcu = string.Format(CultureInfo.InvariantCulture, "alt {0:0.00} üst {1:0.00} en {2:0.00} H {3:0.00}", h.Alt / kucuk, h.Ust / kucuk, h.Genis / kucuk, buyuk / kucuk);
                if (h.Ust < (kucuk + buyuk) / 2) c = cengel ? 'ş' : 'ı';
                else if (cengel) c = i == 0 || bicim == 1 ? 'Ş' : bicim == 0 ? 'ğ' : '\0';
                else c = h.Ust < buyuk * 1.08 ? '\0' : dar ? 'İ' : 'Ğ';
                if (c != '\0') Ekle(kod.Sekil, c);
            }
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
