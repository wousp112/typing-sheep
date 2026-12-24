// 桌面小羊（Windows）。一叠图 + 这一个文件，用 Windows 自带的 csc.exe 就能编（只用 C# 5 的写法）。
// 不装键盘钩子，不读按键：只问系统“上一次有人动键盘鼠标是什么时候”，再排除掉鼠标，不知道敲的是什么。不联网。
using System; using System.Collections.Generic; using System.Globalization; using System.IO;

// ===== 羊的脑子（和 Mac 版 Pet.swift 一模一样）=====
class Input { public double Now, MX, MY, Idle, GX, GY; public int Keys, Hour = 12, Day, Month = 1, Dom = 1; public bool HasMouse, Down; }     // GX GY：鼠标在整个屏幕上的位置，单位和画布一样
// Body：绕着坐垫中心压扁弹起。别的：先绕 (PX,PY) 放大，再绕它逆时针转 R，最后挪 X Y。Flip：整张画布左右翻过来
class Seg { public double Fps, S, G, AX, AY; public int N; public List<double[]> Piv = new List<double[]>(); }          // 录好的一段动作
class Item { public string N; public double X, Y, SX = 1, SY = 1, A = 1, R, PX, PY; public bool Body, Flip; public Item(string n) { N = n; } public Item(string n, double x, double y) { N = n; X = x; Y = y; } }
class Level { public double G, Cov, OX, OY, DX, ZY, HY, Head, Mouth, Seat, W, Top, Near; public double[] Reach; public bool Can; }
class Key { public double X, Z, W, D, V; public int Row; public bool Mod; }
class Paw { public double S, T, X, Z, H = 0.25, X0, Z0, H0, D = 0.05; public int St, K = -1; public bool Miss; public Paw(double s) { S = s; X = s * 0.42; } }   // St：0 悬着 1 落下 2 按住 3 抬起
static class M {
    public static double Cl(double x) { return Math.Min(1, Math.Max(0, x)); } public static double Cl(double x, double a, double b) { return Math.Min(b, Math.Max(a, x)); }
    public static double Mix(double a, double b, double t) { return a + (b - a) * t; }
}
// 打字的手：来一次按键，就派一只爪子去找一颗键，按到底再抬起来
class Hands {
    public const double Travel = 0.075; public Key[] Keys; public Paw[] P = { new Paw(-1), new Paw(1) }; public double F, Last = -9; uint s = 7; int q, side; double drift; static readonly double[] RowW = { -0.7, 0.35, 0.75, 0.25 };
    public Hands(Key[] k) { Keys = k; }
    double Rnd() { s = unchecked(s * 1664525u + 1013904223u); return s / 4294967296.0; }
    public void Press(double t) { double g = t - Last; Last = t; F += (M.Cl((1 / Math.Max(g, 0.03) - 3.5) / 9) - F) * (g > 0.8 ? 1 : 0.35); q = Math.Min(q + 1, 4); }
    int Pick(int i, double[] reach) {
        drift += 0.55 + 0.35 * Rnd(); Paw p = P[i], o = P[1 - i]; double c = p.S * 0.44 + 0.40 * Math.Sin(drift * 0.62), bs = -99; int best = 0;
        for (int j = 0; j < Keys.Length; j++) {
            if (j == p.K) continue; Key k = Keys[j]; double r = reach[j], v = (r > 0 ? 3.0 : 0) + Math.Min(r, 0.5) * 2 - Math.Abs(k.X - c) * 1.7;
            v += RowW[k.Row]; v -= k.Mod ? 0.5 : 0; v += Rnd() * 0.95; v -= Math.Abs(k.X - o.X) < 0.34 ? 2 : 0; v -= (k.X - o.X) * p.S < 0 ? 3 : 0; v -= k.X * p.S < -0.34 ? 9 : 0;
            if (v > bs) { bs = v; best = j; }
        }
        return best;
    }
    static bool Free(Paw p) { return p.St == 0 || (p.St == 3 && p.H > 0.025); }
    public List<int> Step(double dt, double t, double[] reach) {
        List<int> o = new List<int>();
        while (q > 0) {
            int i = side; if (!Free(P[i])) { if (P[1 - i].St == 0) i = 1 - i; else break; }
            q--; int k = Pick(i, reach); Paw p = P[i]; p.K = k; p.Miss = reach[k] <= 0; p.St = 1; p.T = 0; p.X0 = p.X; p.Z0 = p.Z; p.H0 = p.H;
            p.D = (p.Miss ? 0.07 : M.Mix(0.075, 0.034, F)) + 0.05 * M.Cl(Math.Sqrt((Keys[k].X - p.X) * (Keys[k].X - p.X) + (Keys[k].Z - p.Z) * (Keys[k].Z - p.Z)) - 0.3); side = 1 - i;
        }
        foreach (Paw p in P) {
            p.T += dt; double H = p.Miss ? (t - Last > 0.22 ? 0.09 : 0.34) : M.Mix(0.27, 0.06, Math.Sqrt(F));
            if (p.St == 1) {
                double u = M.Cl(p.T / p.D), e = 1 - (1 - u) * (1 - u), h = p.H; p.X = M.Mix(p.X0, Keys[p.K].X, e); p.Z = M.Mix(p.Z0, Keys[p.K].Z, e); p.H = M.Mix(p.H0, -Travel, u * u);
                if (h > 0 && (p.H <= 0 || u >= 1)) o.Add(p.Miss ? 2 : 1); if (u >= 1) { p.St = 2; p.T = 0; }
            } else if (p.St == 2) { p.H = -Travel; if (p.T > M.Mix(0.075, 0.034, F)) { p.St = 3; p.T = 0; p.H0 = p.H; } }
            else if (p.St == 3) { double u = M.Cl(p.T / M.Mix(0.20, 0.055, F)); p.H = M.Mix(p.H0, H, 1 - (1 - u) * (1 - u)); if (u >= 1) p.St = 0; }
            else { double to = H * (t - Last > 0.6 ? 0.55 : 1); p.H += (to - p.H) * Math.Min(1, dt * 9); if (Math.Abs(p.H - to) < 0.002) p.H = to; }
        }
        for (int j = 0; j < Keys.Length; j++) {                      // 键帽：被压着就跟着蹄子走，松开自己弹回来
            double d = 0; Key k = Keys[j];
            foreach (Paw p in P) if (p.H < 0 && !p.Miss) { double dx = Math.Max(0, Math.Abs(k.X - p.X) - k.W / 2), dz = Math.Max(0, Math.Abs(k.Z - p.Z) - 0.08); d = Math.Max(d, j == p.K ? -p.H : -p.H - (dx * dx + dz * dz) / 0.42 - 0.012); }
            if (d > 0 && d >= k.D) { k.D = d; k.V = 0; } else if (k.D != 0 || k.V != 0) { double v = k.V + (-k.D * 5200 - k.V * 62) * dt, e = k.D + v * dt; if (e < d) { e = d; v = 0; } if (Math.Abs(e) < 0.0005 && Math.Abs(v) < 0.05) { e = 0; v = 0; } k.D = e; k.V = v; }
        }
        return o;
    }
    public bool Busy { get { return q > 0 || P[0].St != 0 || P[1].St != 0; } }
}
class Pet {
    public const double FULL = 6000, CW = 940, CH = 780, AX = 470;   // 敲多少下长成大毛球（好改的那个数）；画布大小；羊的中线
    public readonly Level[] Lv; public readonly Hands Hands; readonly Dictionary<string, double[]> paws; public double Typed, Full = FULL; public Func<double> Rnd; public Action<string> Sound = delegate { }; public int L; public bool Dragging, ByeDone;
    readonly Dictionary<string, Seg> segs;
    // 正在演录好的一段：剪、后（收尾）、吊（被拎着）、落（松手掉到垫子上）、抖、扒（扒着窗沿）、坠（一直掉到桌面底下）
    public string Act = ""; string actN = "", night = ""; double actT; public bool Scarf, NearLeft, Perched, GripDone; public double EdgeX, EdgeY; public int Count;
    bool flip, wearing; double th, om, hx, hy, hu, hv, tx, ty, sx0, sy0, fy, fv, fx, shakeAt = -1, appear = 9, nightT, nightEnd = -9999, nextLamb; int nightDay = -1; List<double> lambs = new List<double>();
    public const double GRIPX = 528.8, GRIPY = 491.5;               // 扒窗沿最后一格，羊坐着的那一点在画布哪里
    class S { public string N; public double T; public S(string n, double t) { N = n; T = t; } } class Fluff { public double X, Y, VX, VY, T; public int K; }
    double frac, last, started = -1, lastKey = -99, sq = 1, sv, sqT = 1, off, seqT, stuff, stuffAt = 1.6, talk, smile, wow, nextBlink = 2, blinkT = 9, nextLook = 7, lookT, nextYawn, dep, dv, over, px, lastMove = -9, lx, ly, lastBaa = -99; bool missed, petting; string seqName = "", look = ""; List<S> seq = new List<S>(); List<Fluff> fl = new List<Fluff>();
    static readonly double[] Lift = { -0.075, 0.03, 0.13, 0.25 }, U = { -0.2, 0.03, 0.27, 0.5, 0.73, 0.97, 1.2 };
    public Pet(Level[] l, Key[] k, Dictionary<string, double[]> p, Dictionary<string, Seg> sg, double typed) { segs = sg; Lv = l; Hands = new Hands(k); paws = p; Typed = typed; Random r = new Random(); Rnd = r.NextDouble; }
    // 长毛的曲线：开头快一点，几十下就看得出来；越往后越慢
    public void Place(bool first) { frac = Math.Pow(M.Cl(Typed / Full), 0.6) * (Lv.Length - 1); int l = Math.Min(Lv.Length - 1, (int)(frac + 1e-9)); if (l != L) { if (!first) { off += Lv[L].OY - Lv[l].OY; sv += 1.1; } L = l; } }
    public bool Typing { get { return last - lastKey < 0.9 || Hands.Busy; } }
    public int Fast { get { return Act != "" || night != "" || Typing || Dragging || seq.Count > 0 || fl.Count > 0 || petting ? 2 : (Math.Abs(sq - sqT) > 0.002 || Math.Abs(sv) > 0.02 || blinkT < 0.3 || smile > 0 || wow > 0 || Math.Abs(off) > 0.2 ? 1 : 0); } }
    void Say(string n, params object[] s) { seqName = n; seq = new List<S>(); for (int i = 0; i < s.Length; i += 2) seq.Add(new S((string)s[i], (double)s[i + 1])); seqT = 0; look = ""; }
    // 毛够长（第 6 档起）才真剪；太短就抱着毛摇头
    public void AskShear() {
        if (seqName == "睡" || Act != "") return;
        if (L >= 6) { Start("剪", L >= 10 ? "剪大" : "剪中"); flip = NearLeft; Typed = 0; Sound("剪毛"); return; }
        Say("不", "不1", 0.28, "不0", 0.20, "不2", 0.24, "不0", 0.24, "不2", 0.24, "不0", 0.24, "不2", 0.24, "不1", 0.9); talk = 2.6; sv -= 0.5;
    }
    void Start(string a, string n) { Act = a; actN = n; actT = 0; seq.Clear(); seqName = ""; look = ""; petting = false; dep = 0; dv = 0; night = ""; flip = false; }
    double G { get { return L + 1 < Lv.Length ? M.Mix(Lv[L].G, Lv[L + 1].G, frac - L) : Lv[L].G; } }
    double Wide(double g) { for (int i = 1; i < Lv.Length; i++) if (g <= Lv[i].G || i == Lv.Length - 1) return M.Mix(Lv[i - 1].W, Lv[i].W, M.Cl((g - Lv[i - 1].G) / (Lv[i].G - Lv[i - 1].G))); return Lv[0].W; }
    string Near(string k, out double f) { string b = ""; double d = 9; for (int i = 0; i < 9; i++) { Seg s; if (!segs.TryGetValue(k + i, out s)) break; if (Math.Abs(s.G - G) < d) { d = Math.Abs(s.G - G); b = k + i; } } f = Wide(G) / Wide(segs[b].G); return b; }   // 毛长最接近的那一套，和它要放大多少
    public bool CanLift { get { return Act == "" || Act == "落" || Act == "抖"; } }
    public void PickUp(Input i) { Start("吊", ""); Dragging = true; Perched = false; th = 0; om = 0; hx = i.GX / 200; hy = i.GY / 200; hu = 0; hv = 0; sx0 = AX; sy0 = Lv[L].Top + 24; tx = sx0; ty = sy0; wow = 0; }
    public void SleepNow() { Say("睡", "脸半", 0.12, "脸哈1", 0.2, "脸哈2", 0.8, "脸闭", 0.7); }
    // 松手。返回窗口要跟着挪多少，挪完羊就在垫子正上方，自己掉下去
    public double[] Dropped() {
        Dragging = false; if (Act != "吊") return new double[] { 0, 0 }; double f; string n = Near(HasScarf ? "吊围" : "吊", out f); double s = Lv[L].Seat, y = s + (segs[n].Piv[4][1] - s) * f; double[] d = { tx - AX, ty - y };
        Start("落", ""); fy = -110 * f; fv = 0; fx = Math.Sin(th) * 170 * f; return d;
    }
    public void ShiftFall(double d) { fy = Math.Min(-4, fy + d); }       // 落脚点抬高了 d，少掉一截
    string GripSet { get { return actN.StartsWith("扒围") ? "扒围" : "扒"; } }
    public void Slip(int side) { double f; Start("扒", Near(Scarf && L < 6 ? "扒围" : "扒", out f)); flip = side < 0; }
    public void Plunge() { Start("坠", ""); Perched = false; fx = 0; }
    public void Landed() { Act = ""; sv -= 2.8; sq = Math.Min(sq, 1); wow = 0.5; shakeAt = last + 0.6; appear = 0; }
    public int GripSide { get { return flip ? -1 : 1; } }
    public double[] EdgeOut() { Seg s = segs[actN]; double f; Near(GripSet, out f); double e = flip ? 2 * AX - EdgeX : EdgeX, x = e + (GRIPX - s.AX) * f - AX, y = EdgeY + (GRIPY - s.AY) * f - Lv[L].Seat; return new double[] { flip ? -x : x, y }; }
    bool HasScarf { get { return Scarf || wearing; } }
    static double R(double x) { return Math.Round(x, MidpointRounding.AwayFromZero); }

    public List<Item> Step(Input i) {
        if (started < 0) { started = i.Now; last = i.Now; lastKey = i.Now - 50; nextBlink = i.Now + 2; nextLook = i.Now + 6; Place(true); }
        double dt = Math.Min(0.12, Math.Max(0, i.Now - last)); last = i.Now; bool sleeping = seqName == "睡";
        if (i.Keys > 0) { Typed = Math.Min(Full, Typed + i.Keys); lastKey = i.Now; if (Act != "剪") Place(false); if (!sleeping) for (int k = 0; k < Math.Min(3, i.Keys); k++) Hands.Press(i.Now); }
        wearing = (i.Month == 1 && i.Dom >= 26) || (i.Month == 2 && i.Dom <= 21); if (Scarf && L >= 6 && Act == "") Scarf = false;        // 春节前后也戴；毛长厚了就摘
        if (Act == "剪" && actT + dt >= segs[actN].N / segs[actN].Fps) { Act = "后"; actT = 0; Scarf = true; Place(true); sv += 0.9; smile = 1.2; }
        Level v = Lv[L]; const int n = 4;
        for (int j = 0; j < n; j++) foreach (int h in Hands.Step(dt / n, i.Now - dt + dt * (j + 1) / n, v.Reach)) { sv -= h == 1 ? 0.24 * (1 - 0.6 * Hands.F) : 0.36; if (h == 2) missed = true; }
        bool busy = i.Now - lastKey < 0.9, on = false;
        if (i.HasMouse && !i.Down && !Dragging && !sleeping && Act == "") {      // 摸头：手停在头上动一动，毛陷下去；松手弹回来
            double rx = v.W * 0.32, cy = v.Top + (v.Head - v.Top) * 0.42, ry = (v.Head - v.Top) * 0.62, a = (i.MX - AX) / rx, b = (i.MY - cy) / ry; on = a * a + b * b < 1;
            if ((i.MX - lx) * (i.MX - lx) + (i.MY - ly) * (i.MY - ly) > 4) { lastMove = i.Now; lx = i.MX; ly = i.MY; } px = M.Cl(a * 1.3, -1, 1);
        }
        over = on ? (i.Now - lastMove < 0.5 ? over + dt : over) : 0;
        bool press = on && over > 0.25 && i.Now - lastMove < (busy ? 0.3 : 5) && seq.Count == 0;
        if (press && !petting) { petting = true; look = ""; if (i.Now - lastBaa > 8) { lastBaa = i.Now; Sound("咩"); } }
        if (petting) { for (int k = 0; k < 4; k++) { dv += (((press ? 1 : 0) - dep) * 230 - dv * 13) * dt / 4; dep += dv * dt / 4; } if (!press && dep < 0.12) { petting = false; dep = 0; dv = 0; smile = 0.7; sv += 1.6; } }
        if (seq.Count == 0 && !petting && !Dragging && Act == "" && v.Cov > 0.3) {   // 毛盖住嘴，憋久了：噗
            if (busy) stuff += dt;
            if (stuff > stuffAt) { stuff = 0; stuffAt = 5 + Rnd() * 5; Say("噗", "噗0", 0.42, "噗1", 0.17, "噗2", 0.05, "噗3", 0.13, "噗4", 0.13, "噗5", 1.1, "噗6", 0.12, "噗7", 0.14); }
        }
        if (i.Idle > 180 && seq.Count == 0 && !petting && !Dragging && Act == "" && night == "") { if (nextYawn == 0) nextYawn = i.Now; if (i.Now >= nextYawn) { nextYawn = i.Now + 55 + Rnd() * 45; Say("哈欠", "脸半", 0.18, "脸哈1", 0.28, "脸哈2", 1.0, "脸哈1", 0.2, "脸闭", 0.6, "脸半", 0.18); } } else if (i.Idle < 60) nextYawn = 0;
        string face = "", body = "身"; bool hug = false; sqT = petting ? 1 - 0.045 * M.Cl(dep) : Dragging ? 1.05 : 1;
        if (seq.Count > 0) {
            double before = seqT, a = 0; seqT += dt; int cur = seq.Count; for (int k = 0; k < seq.Count; k++) { if (seqT < a + seq[k].T) { cur = k; break; } a += seq[k].T; }
            if (seqName == "噗" && before < 0.59 && seqT >= 0.59) { Sound("噗"); sv -= 0.9; for (int k = 0; k < 8; k++) { double r = (Rnd() - 0.5) * 2.4; Fluff f = new Fluff(); f.X = AX + (Rnd() - 0.5) * 40; f.Y = v.Mouth + 26; f.VX = Math.Sin(r) * 430; f.VY = -90 - Rnd() * 210; f.K = (int)(Rnd() * 4); fl.Add(f); } }
            if (cur >= seq.Count) { if (sleeping) { ByeDone = true; face = "脸闭"; } else { seq.Clear(); seqName = ""; } } else { string s = seq[cur].N; if (s[0] == '不') { body = s; hug = true; } else face = s; }
            if (seqName == "哈欠" || sleeping) sqT = face == "脸哈2" ? 1.035 : 1;
        }
        blinkT += dt; smile = Math.Max(0, smile - dt); wow = Math.Max(0, wow - dt); talk = Math.Max(0, talk - dt);
        if (seq.Count == 0 && !sleeping) {
            if (i.Now > nextBlink) { blinkT = 0; nextBlink = i.Now + 2.4 + Rnd() * 3.2; }
            if (missed && !busy) { missed = false; wow = 1.0; }
            if (petting) { int c = Math.Min(2, Math.Max(0, (int)((px + 1) * 1.5))); if (dep > 0.22) body = "摸" + c + (dep > 0.72 ? 1 : 0); else face = "脸笑"; }
            else if (Dragging) face = "脸惊";
            else if (blinkT < 0.17 && look == "") face = blinkT < 0.045 || blinkT > 0.12 ? "脸半" : "脸闭";
            else if (busy) { look = ""; face = !v.Can ? "脸扑" : v.Near < 0.25 ? "脸使劲" : "脸低"; nextLook = i.Now + 5 + Rnd() * 8; }
            else if (smile > 0) face = "脸笑"; else if (wow > 0) face = "脸惊";
            else {
                if (look == "" && i.Now > nextLook) { double r = Rnd(); look = r < 0.3 ? "看左" : r < 0.6 ? "看右" : r < 0.8 ? "脸左" : "脸右"; lookT = 1.0 + Rnd() * 1.1; }
                if (look != "") { lookT -= dt; if (look[0] == '看') body = look; else face = look; if (lookT <= 0) { look = ""; nextLook = i.Now + 8 + Rnd() * 14; blinkT = 0; } }
            }
        }
        if (Act == "落" || Act == "坠") { face = "脸惊"; body = "身"; hug = false; } if (Act == "抖") body = "身";        // 抖毛是把“身”换成录好的，看左看右时没有“身”，整只会不见
        if (night != "" && seq.Count == 0 && face == "") { face = night == "数" && nightT > 9 ? "脸闭" : nightT > 6 ? "脸半" : NearLeft ? "脸右" : "脸左"; body = "身"; }
        for (int k = 0; k < 4; k++) { sv += ((sqT - sq) * 170 - sv * 11) * dt / 4; sq += sv * dt / 4; } sq = M.Cl(sq, 0.86, 1.12);   // 身子是一根弹簧；平时轻轻喘气
        off *= Math.Exp(-dt * 7); if (Math.Abs(off) < 0.2) off = 0;
        double br = Math.Sin((i.Now - started) * 1.9) * 0.005, y = Math.Floor((sq + br) / 0.004 + 0.5) * 0.004, gs = 1; if (L + 1 < Lv.Length) gs = 1 + (Lv[L + 1].W / v.W - 1) * Math.Floor((frac - L) * 4) / 4;
        double sx = gs / Math.Sqrt(y), sy = gs * y, ko = R(off); List<Item> o = new List<Item>(); o.Add(new Item("垫")); Item bi = new Item(body); bi.Body = true; bi.SX = sx; bi.SY = sy; o.Add(bi); if (face != "") { Item f = new Item(face); f.Body = true; f.SX = sx; f.SY = sy; o.Add(f); }
        if (HasScarf && !hug) { Item w = new Item("围巾"); w.Body = true; w.SX = sx; w.SY = sy; o.Add(w); }
        o.Add(new Item("键盘", 0, ko)); for (int j = 0; j < Hands.Keys.Length; j++) if (Hands.Keys[j].D > 0.019) o.Add(new Item("键" + j + "_" + (Hands.Keys[j].D > 0.055 ? 2 : 1), 0, ko));
        if (!hug) for (int h = 0; h < 2; h++) {
            Paw p = Hands.P[h]; int b = 0;
            if (v.Can) { int c = Math.Min(6, Math.Max(0, (int)((0.86 - p.X * p.S) / 0.2 + 0.5))); for (int k = 1; k < 4; k++) if (Math.Abs(p.H - Lift[k]) < Math.Abs(p.H - Lift[b])) b = k; double gx = p.S * (0.86 - 0.2 * c); o.Add(new Item("手" + h + "_" + c + b, (p.X - gx) * v.DX, p.Z * v.ZY + (p.H - Lift[b]) * v.HY + ko)); }
            else { double w = M.Cl(p.H > 0 ? p.H * 0.5 : p.H / 0.30, -0.2, 1.2) /* 抬起来只抬一点，高了会盖住眼睛 */; for (int k = 1; k < 7; k++) if (Math.Abs(w - U[k]) < Math.Abs(w - U[b])) b = k; int m = b == 0 ? 1 : b == 6 ? 5 : (w > U[b] ? b : b - 1); string q = L + " 扑" + h + "_"; double[] A = paws[q + m], B = paws[q + (m + 1)], me = paws[q + b]; double t = (w - U[m]) / (U[m + 1] - U[m]);
                o.Add(new Item("扑" + h + "_" + b, M.Mix(A[0], B[0], t) - me[0] + (busy ? Math.Sin(i.Now * 17 + h * 2.6) * 9 : 0), M.Mix(A[1], B[1], t) - me[1])); }
        }
        o = Stage(o, i, dt);
        foreach (Fluff f in fl) { f.T += dt; f.VY += 330 * dt; f.VX *= 1 - dt * 1.6; f.VY *= 1 - dt * 1.4; f.X += f.VX * dt; f.Y += f.VY * dt; if (f.Y > 690) { f.Y = 690; f.VX *= 1 - dt * 8; f.VY = 0; } }
        fl.RemoveAll(delegate(Fluff f) { return f.T > 2.6; }); foreach (Fluff f in fl) { Item it = new Item("絮" + f.K, f.X, f.Y); it.A = M.Cl((2.6 - f.T) / 0.6); o.Add(it); }
        if (talk > 0) { Item it = new Item("话", AX - 60, Math.Max(2, v.Top - 104)); it.A = M.Cl(Math.Min(talk / 0.2, (2.6 - talk) / 0.15)); o.Add(it); }
        return o;
    }
    static List<Item> Fade(List<Item> a, double k) { foreach (Item q in a) q.A *= M.Cl(k); return a; }
    Item Frame(string n, double t) { Seg s = segs[n]; Item q = new Item(n + "#" + Math.Min(s.N - 1, Math.Max(0, (int)(t * s.Fps)))); q.Flip = flip; return q; }
    // 录好的动作在这里换上去
    List<Item> Stage(List<Item> o, Input i, double dt) {
        appear += dt; if (Act != "") actT += dt; Level v = Lv[L]; List<Item> r = new List<Item>(); double f; Item c;
        if (Act == "剪") { r.Add(Frame(actN, actT)); if (actT < 0.22) r.AddRange(Fade(o, 1 - actT / 0.22)); return r; }
        if (Act == "后") { c = Frame("剪大", 99); c.A = M.Cl(1 - actT / 0.28); if (actT > 0.28) Act = ""; o.Add(c); return o; }
        if (Act == "吊") {
            int n = Math.Max(1, (int)Math.Ceiling(dt * 240)); double h = dt / n, gx = i.GX / 200, gy = i.GY / 200;
            for (int z = 0; z < n; z++) {                           // 重心吊在抓点下面 1.02；手怎么动，它就怎么晃
                double ax = M.Cl((gx - hx) * 900 - hu * 60, -70, 70), ay = M.Cl((gy - hy) * 900 - hv * 60, -70, 70); hu += ax * h; hv += ay * h; hx += hu * h; hy += hv * h;
                om += ((-(11.7 - ay) * 1.02 * Math.Sin(th) - ax * 1.02 * Math.Cos(th)) / 1.2604 - om * 1.5) * h; th += om * h; if (Math.Abs(th) > 0.95) { th = th < 0 ? -0.95 : 0.95; om *= -0.25; }
            }
            double e = M.Cl(actT / 0.16), u = e * e * (3 - 2 * e); tx = M.Mix(sx0, i.MX, u); ty = M.Mix(sy0, i.MY, u);
            string m = Near(HasScarf ? "吊围" : "吊", out f); int q = Math.Min(8, Math.Max(0, (int)R(th / 0.19635 + 4))); double[] p = segs[m].Piv[q];
            c = new Item(m + "#" + q, tx - p[0], ty - p[1]); c.SX = f; c.SY = f; c.R = th - (q - 4) * 0.19635; c.PX = p[0]; c.PY = p[1]; r.Add(c); return r;
        }
        if (Act == "落") {
            fv += 2340 * dt; fy += fv * dt; double k = Math.Exp(-actT * 9); bool down = fy >= 0; if (down) Landed();
            foreach (Item q in o) { if (q.N == "垫") { if (down) r.Add(q); else if (!Perched) { q.A = M.Cl(actT / 0.1); r.Add(q); } } else if (q.Body) { if (!down) { q.X = fx * k; q.Y = fy; q.R = th * k; q.PX = AX + fx * k; q.PY = v.Head + fy; } r.Add(q); } } return r;
        }
        if (Act == "坠") { foreach (Item q in o) if (q.Body) { q.R = 0.10 * Math.Sin(actT * 9); q.PX = AX; q.PY = v.Head; r.Add(q); } return r; }
        if (Act == "抖") {
            Seg s = segs[actN]; if (actT >= s.N / s.Fps) Act = "";
            else { Near(HasScarf ? "抖围" : "抖", out f); c = Frame(actN, actT); c.SX = f; c.SY = f; c.PX = AX; c.PY = v.Seat; foreach (Item q in o) if (q.N == "身") r.Add(c); else if (!q.Body && q.N[0] != '手' && q.N[0] != '扑' && !(Perched && q.N == "垫")) r.Add(q); return r; }
        }
        if (Act == "扒") { Near(GripSet, out f); Seg s = segs[actN]; c = Frame(actN, actT); double ex = flip ? 2 * AX - EdgeX : EdgeX; c.SX = f; c.SY = f; c.PX = s.AX; c.PY = s.AY; c.X = ex - s.AX; c.Y = EdgeY - s.AY; if (actT >= s.N / s.Fps) GripDone = true; r.Add(c); return r; }
        if (Perched) o.RemoveAll(delegate(Item q) { return q.N == "垫"; }); if (appear < 0.18) foreach (Item q in o) if (!q.Body) q.A = appear / 0.18;
        if (shakeAt > 0 && i.Now > shakeAt) { shakeAt = -1; string n = Near(HasScarf ? "抖围" : "抖", out f); if (Act == "" && seq.Count == 0 && !petting && !Typing) Start("抖", n); }
        return Sheepfold(o, i, dt);
    }
    // 半夜：先问一句，再数羊，越来越快；数完歇一刻钟
    List<Item> Sheepfold(List<Item> o, Input i, double dt) {
        if (i.Hour >= 5 || Perched) { night = ""; return o; } if (nightDay != i.Day) { nightDay = i.Day; Count = 0; nightEnd = -9999; }
        if (night == "") { if (i.Idle < 60 && i.Now - started > 8 && i.Now - nightEnd > 900 && !Dragging && seq.Count == 0 && !petting) { night = "问"; nightT = 0; lambs.Clear(); } else return o; }
        nightT += dt; if (night == "问") { if (nightT > 3.4) { night = "数"; nightT = 0; nextLamb = 0; } Item b = new Item("问", NearLeft ? AX + 130 : AX - 370, Math.Max(-90, Lv[L].Top - 96)); b.A = M.Cl(Math.Min(nightT / 0.15, (3.4 - nightT) / 0.2)); o.Add(b); return o; }
        if (nightT > nextLamb && lambs.Count < 24) { lambs.Add(nightT); nextLamb = nightT + M.Mix(0.95, 0.36, M.Cl(lambs.Count / 14.0)); }
        const double F = -70, V = 560, End = 1160; List<Item> r = new List<Item>(); bool all = lambs.Count == 24; int on = 0; Item g = new Item("栅栏", F - 75, 690 - 128); g.A = M.Cl(Math.Min(nightT / 0.25, all ? (lambs[23] + 2.2 - nightT) / 0.3 : 1)); g.Flip = NearLeft; r.Add(g);
        foreach (double s in lambs) {
            double x = -720 + V * (nightT - s); if (x > End) continue; on++; double u = (x - (F - 118)) / 236; bool air = u > 0 && u < 1; if (x - V * dt < F && x >= F) { Count++; if (s == lambs[0]) Sound("轻咩"); }
            Item q = new Item(air ? "跳" : "跑" + (int)(x / 95.7 * 8 + 80) % 8, x - 65, 690 - 122 - (air ? 4 * 104 * u * (1 - u) : 0)); q.A = M.Cl(Math.Min((x + 720) / 60, (End - x) / 60)); q.Flip = NearLeft; r.Add(q);
        }
        if (all && on == 0) { night = ""; nightEnd = i.Now; return o; }
        r.AddRange(o); if (nightT > 1.2 && Count > 0) { string d = Count.ToString(); double cx = NearLeft ? 2 * AX - F : F; for (int k = 0; k < d.Length; k++) { Item q = new Item("数" + d[k], cx - d.Length * 27.0 + k * 54.0 - 15, 330); q.A = M.Cl(all ? (lambs[23] + 2.6 - nightT) / 0.3 : 1); r.Add(q); } }
        return r;
    }
}
class Part { public string File; public int SX, SY, W, H; public double X, Y, S = 1; }                       // File 是 .bin 时：SX SY 是从第几个字节、多少字节
class Lists {                                                       // 三张清单：parts.txt、levels.txt、keys.txt
    public Dictionary<string, Part> Parts = new Dictionary<string, Part>(); public Dictionary<string, double[]> Paws = new Dictionary<string, double[]>(); public Key[] Keys; public Level[] Levels; public Dictionary<string, Seg> Segs = new Dictionary<string, Seg>();
    static double D(string s) { return double.Parse(s, CultureInfo.InvariantCulture); } static readonly char[] Sp = { ' ' };
    static List<string[]> Rows(string f) { List<string[]> o = new List<string[]>(); foreach (string l in File.ReadAllLines(f)) if (l.Trim() != "") o.Add(l.Trim().Split(Sp, StringSplitOptions.RemoveEmptyEntries)); return o; }
    public Lists(string d) {
        foreach (string[] p in Rows(Path.Combine(d, "parts.txt"))) { Part a = new Part(); a.File = p[2]; a.SX = (int)D(p[3]); a.SY = (int)D(p[4]); a.W = (int)D(p[5]); a.H = (int)D(p[6]); a.X = D(p[7]); a.Y = D(p[8]); Parts[p[0] + " " + p[1]] = a; if (p.Length > 10) Paws[p[0] + " " + p[1]] = new double[] { D(p[9]), D(p[10]) }; }
        Dictionary<string, Seg> sg = Segs; foreach (string[] p in Rows(Path.Combine(d, "clips.txt"))) {
            if (p[0] == "段") { Seg s = new Seg(); s.Fps = D(p[2]); s.S = D(p[3]); s.G = D(p[4]); if (p.Length > 6) { s.AX = D(p[5]); s.AY = D(p[6]); } sg[p[1]] = s; continue; }
            Part a = new Part(); Seg q = sg[p[1]]; a.File = "clips.bin"; a.SX = (int)D(p[3]); a.SY = (int)D(p[4]); a.X = D(p[5]); a.Y = D(p[6]); a.W = (int)D(p[7]); a.H = (int)D(p[8]); a.S = q.S; Parts["-1 " + p[1] + "#" + p[2]] = a; q.N++; if (p.Length > 10) q.Piv.Add(new double[] { D(p[9]), D(p[10]) });
        }
        List<Key> ks = new List<Key>(); foreach (string[] p in Rows(Path.Combine(d, "keys.txt"))) { Key k = new Key(); k.X = D(p[0]); k.Z = D(p[1]); k.W = D(p[2]); k.Row = (int)D(p[3]); k.Mod = p[4] == "1"; ks.Add(k); } Keys = ks.ToArray();
        List<Level> ls = new List<Level>(); foreach (string[] n in Rows(Path.Combine(d, "levels.txt"))) {
            Level v = new Level(); Part b = Parts[n[0] + " 身"]; v.G = D(n[1]); v.Cov = D(n[2]); v.OX = D(n[3]); v.OY = D(n[4]); v.DX = D(n[5]); v.ZY = D(n[8]); v.HY = D(n[10]); v.Head = D(n[12]); v.Mouth = D(n[14]); v.Seat = D(n[16]); v.W = b.W; v.Top = b.Y;
            v.Reach = new double[n.Length - 17]; for (int j = 0; j < v.Reach.Length; j++) { v.Reach[j] = D(n[17 + j]); v.Near = Math.Max(v.Near, v.Reach[j]); } v.Can = v.Near > 0; ls.Add(v);
        } Levels = ls.ToArray();
    }
}
//=====WINDOW=====
namespace SheepWin {
    using System.Drawing; using System.Drawing.Drawing2D; using System.Drawing.Imaging; using System.Runtime.InteropServices; using System.Windows.Forms;
    static class N {
        [StructLayout(LayoutKind.Sequential)] public struct P { public int X, Y; public P(int x, int y) { X = x; Y = y; } }
        [StructLayout(LayoutKind.Sequential)] public struct RC { public int L, T, R, B; }
        [StructLayout(LayoutKind.Sequential, Pack = 1)] public struct Blend { public byte Op, Flags, Alpha, Format; }
        [StructLayout(LayoutKind.Sequential)] public struct LastInput { public uint Size, Time; }
        [StructLayout(LayoutKind.Sequential)] public struct ULW { public int Size; public IntPtr Dst, PtDst, PSize, Src, PtSrc; public int Key; public IntPtr PBlend; public int Flags; public IntPtr Dirty; }
        [StructLayout(LayoutKind.Sequential)] public struct BMI { public int Size, W, H; public short Planes, Bits; public int Comp, Img, XP, YP, Used, Imp; }
        [DllImport("user32.dll", SetLastError = true)] public static extern bool UpdateLayeredWindowIndirect(IntPtr h, ref ULW u);
        [DllImport("user32.dll")] public static extern bool GetLastInputInfo(ref LastInput l);
        [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k);
        [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
        [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v);
        [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
        [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
        [DllImport("user32.dll")] public static extern IntPtr GetDC(IntPtr h);
        [DllImport("user32.dll")] public static extern int ReleaseDC(IntPtr h, IntPtr dc);
        public delegate bool EnumProc(IntPtr h, IntPtr l);
        [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc f, IntPtr l);
        [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
        [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
        [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
        [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int a, out RC r, int size);
        [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, int a, out int v, int size);
        [DllImport("gdi32.dll")] public static extern IntPtr CreateCompatibleDC(IntPtr dc);
        [DllImport("gdi32.dll")] public static extern bool DeleteDC(IntPtr dc);
        [DllImport("gdi32.dll")] public static extern IntPtr SelectObject(IntPtr dc, IntPtr o);
        [DllImport("gdi32.dll")] public static extern bool DeleteObject(IntPtr o);
        [DllImport("gdi32.dll")] public static extern IntPtr CreateDIBSection(IntPtr dc, ref BMI b, int use, out IntPtr bits, IntPtr sec, int off);
    }
    class Pic { public Bitmap B; public int X, Y; }                 // 已经缩到屏幕大小；X Y 是贴在窗口里的位置
    class Win { public IntPtr H; public double X, Y, R, B; }       // 一个窗口的四条边，屏幕坐标
    class Drawn { public string Key; public Rectangle R; public Pic P; public double A; }
    class Sheep : Form {
        static readonly double[] Sizes = { 0.22, 0.28, 0.34, 0.42, 0.52 };
        readonly string art = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "art"), cfg = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "DesktopSheep2.txt");
        readonly Lists list; readonly Dictionary<string, Pic> cache = new Dictionary<string, Pic>(); string sheetName = ""; Bitmap sheet; int cacheL = -9, bytes; double cacheK;
        readonly Timer timer = new Timer(); readonly Pet pet; readonly System.Diagnostics.Stopwatch clock = System.Diagnostics.Stopwatch.StartNew(); readonly double dpi; readonly Dictionary<string, System.Media.SoundPlayer> sounds = new Dictionary<string, System.Media.SoundPlayer>();
        int size = 2; bool mute, down, moved, pass = true, wasBtn; double footX, footY, fade = 1, saved, savedAt; Point grab, lastCur; double gx, gy; uint lastTime; List<Item> items = new List<Item>(); List<Drawn> old = new List<Drawn>();
        IntPtr mdc, dib, oldBmp; Bitmap canvas; int cw, ch, shownX = int.MinValue, shownY; double shownFade = -1;

        const double ML = 780, MR = 460, MT = 170, MB = 600;       // 画布四周多留的地方：毛堆、小羊、甩起来的身子要用。拎着时整只挂在鼠标底下，下面要留够，不然下半截被切掉
        Win perch; double perchAt, fastTill, fallV = -1, lastTick; readonly Dictionary<string, byte[]> bins = new Dictionary<string, byte[]>(); readonly List<KeyValuePair<string, Pic>> recent = new List<KeyValuePair<string, Pic>>();
        readonly ContextMenuStrip menu = new ContextMenuStrip();      // 不挂在窗口上：窗口是用 UpdateLayeredWindow 改的大小，WinForms 还当它是 300 见方，右键点在外面就不弹
        double K { get { return Sizes[size] * dpi; } }
        protected override CreateParams CreateParams { get { CreateParams p = base.CreateParams; p.ExStyle |= 0x80000 | 0x80 | 0x08000000 | 0x8 | 0x20; return p; } }   // 透明分层、不进任务栏、不抢焦点、在最上面、点得穿
        protected override bool ShowWithoutActivation { get { return true; } }

        Sheep() {
            FormBorderStyle = FormBorderStyle.None; ShowInTaskbar = false; StartPosition = FormStartPosition.Manual; Text = "桌面小羊";
            using (Graphics g = Graphics.FromHwnd(IntPtr.Zero)) dpi = g.DpiX / 96.0;
            Rectangle a = Screen.PrimaryScreen.WorkingArea; footX = a.Right - 190 * dpi; footY = a.Bottom - 46 * dpi; double typed = 0, full = 0; bool scarf = false;
            try { string[] s = File.ReadAllText(cfg).Trim().Split(' '); footX = D(s[0]); footY = D(s[1]); size = Math.Max(0, Math.Min(4, (int)D(s[2]))); mute = s[3] == "1"; typed = D(s[4]); if (s.Length > 5) full = D(s[5]); if (s.Length > 6) scarf = s[6] == "1"; } catch { }
            list = new Lists(art); pet = new Pet(list.Levels, list.Keys, list.Paws, list.Segs, typed); pet.Scarf = scarf; if (full > 0) pet.Full = full; saved = typed;
            foreach (string[] q in new string[][] { new string[] { "咩", "baa.wav" }, new string[] { "轻咩", "baa_soft.wav" }, new string[] { "噗", "puff.wav" }, new string[] { "剪毛", "shear.wav" } }) try { System.Media.SoundPlayer p = new System.Media.SoundPlayer(Path.Combine(art, q[1])); p.Load(); sounds[q[0]] = p; } catch { }
            pet.Sound = delegate(string n) { if (!mute && sounds.ContainsKey(n)) sounds[n].Play(); };
            menu.Opening += delegate { N.SetForegroundWindow(Handle); FillMenu(); }; FillMenu();
            Keep(); lastTime = Last(); lastCur = Cursor.Position;
            Microsoft.Win32.SystemEvents.DisplaySettingsChanged += delegate { Keep(); }; Microsoft.Win32.SystemEvents.SessionEnding += delegate { Save(); }; FormClosing += delegate { Save(); };
            timer.Tick += delegate { Tick(); }; timer.Interval = 30; timer.Start();
        }
        static double D(string s) { return double.Parse(s, CultureInfo.InvariantCulture); }
        void FillMenu() {
            ContextMenuStrip m = menu; m.Items.Clear();
            ToolStripItem b = m.Items.Add("大一点", null, delegate { size++; Keep(); Save(); }); b.Enabled = size < 4;
            ToolStripItem s = m.Items.Add("小一点", null, delegate { size--; Keep(); Save(); }); s.Enabled = size > 0;
            ToolStripMenuItem q = (ToolStripMenuItem)m.Items.Add("不出声", null, delegate { mute = !mute; Save(); }); q.Checked = mute;
            m.Items.Add(new ToolStripSeparator()); m.Items.Add("剪毛", null, delegate { pet.AskShear(); }); m.Items.Add("睡觉去", null, delegate { Save(); pet.SleepNow(); });
        }
        static uint Last() { N.LastInput l = new N.LastInput(); l.Size = 8; N.GetLastInputInfo(ref l); return l.Time; }
        void Save() { try { File.WriteAllText(cfg, string.Format(CultureInfo.InvariantCulture, "{0:0} {1:0} {2} {3} {4:0} {5:0} {6}", footX, perch != null || fallV >= 0 ? FloorY : footY, size, mute ? 1 : 0, pet.Typed, pet.Full != Pet.FULL ? pet.Full : 0, pet.Scarf ? 1 : 0)); saved = pet.Typed; } catch { } }
        double FloorY { get { return Screen.FromPoint(new Point((int)footX, (int)footY - 20)).WorkingArea.Bottom - 46 * dpi; } }
        double HoofY { get { return footY + (list.Levels[pet.L].Seat + 34 - 640) * K; } }          // 毛最底下在屏幕哪里
        // 窗口就是地形。只问每个窗口在哪、多大；不读标题，不读内容
        static bool Look(IntPtr h, out Win w) {
            w = null; uint pid; N.RC r; int cl; if (!N.IsWindowVisible(h) || N.IsIconic(h)) return false; N.GetWindowThreadProcessId(h, out pid); if (pid == (uint)System.Diagnostics.Process.GetCurrentProcess().Id) return false;
            if (N.DwmGetWindowAttribute(h, 14, out cl, 4) == 0 && cl != 0) return false; if (N.DwmGetWindowAttribute(h, 9, out r, 16) != 0) return false;                         // 14：藏在别的桌面；9：看得见的边框
            w = new Win(); w.H = h; w.X = r.L; w.Y = r.T; w.R = r.R; w.B = r.B; return true;
        }
        static List<Win> Wins() { List<Win> o = new List<Win>(); N.EnumWindows(delegate(IntPtr h, IntPtr l) { Win w; if ((N.GetWindowLong(h, -20) & 0x80) == 0 && Look(h, out w)) o.Add(w); return true; }, IntPtr.Zero); return o; }        // 从前到后；工具小窗不算
        void FindPerch() {
            double k = K, x = footX, y = HoofY, top = Screen.FromPoint(new Point((int)footX, (int)footY - 20)).WorkingArea.Top; List<Win> ws = Wins();
            for (int i = 0; i < ws.Count; i++) {
                Win w = ws[i]; double up = y - w.Y; if (w.R - w.X < 200 * dpi || w.B - w.Y < 120 * dpi || up <= 110 * k - 90 * dpi || up >= 110 * k + 40 * dpi || x <= w.X - 46 * dpi || x >= w.R + 46 * dpi || w.Y <= top + 260 * k) continue;
                double qx = Math.Min(w.R - 4, Math.Max(w.X + 4, x)); bool hid = false; for (int j = 0; j < i; j++) if (qx > ws[j].X && qx < ws[j].R && w.Y + 6 > ws[j].Y && w.Y + 6 < ws[j].B) hid = true; if (hid) continue;      // 那一段被前面的窗口挡住了
                perch = w; perchAt = 0; footY -= up; pet.ShiftFall(up / k); pet.Perched = true; return;
            }
        }
        void SetEdge(Win w) { double k = K; pet.EdgeX = ((pet.GripSide > 0 ? w.R : w.X) - footX) / k + Pet.AX; pet.EdgeY = (w.Y - footY) / k + 640; }
        void Hang(Win w, int s) { double far = s > 0 ? footX - w.R : w.X - footX; if (far > 130 * dpi) { Drop0(); return; } pet.Slip(s); SetEdge(w); }
        void Drop0() { perch = null; pet.Perched = false; pet.Plunge(); fallV = 0; }
        void WatchPerch(double now) {
            Win w = perch, n; if (w == null) return;
            if (pet.Act == "扒") { SetEdge(w); if (pet.GripDone) { pet.GripDone = false; double[] s = pet.EdgeOut(); footX += s[0] * K; footY += s[1] * K; Drop0(); } else if (now - perchAt > 0.1) { perchAt = now; if (!Look(w.H, out n)) Drop0(); } return; }
            if (!(pet.Act == "" || pet.Act == "抖" || pet.Act == "剪" || pet.Act == "后") || now - perchAt <= (now < fastTill ? 0.012 : 0.05)) return;
            double dt = now - perchAt; perchAt = now; if (!Look(w.H, out n)) { Drop0(); return; } double dx = n.X - w.X, dy = n.Y - w.Y; if (dx != 0 || dy != 0) fastTill = now + 0.4; perch = n;
            if (Math.Abs(dx) / Math.Max(dt, 0.016) < 1500 * dpi) footX += dx; footY += dy;                              // 慢慢拖，跟着走；猛地一抽，留在原地
            if (footX > n.R || footX < n.X) { if (pet.Act == "剪") Drop0(); else Hang(n, footX > n.R ? 1 : -1); }
        }
        void Fall(double dt) { if (fallV < 0) return; fallV += 2340 * K * dt; footY += fallV * dt; double f = FloorY; if (footY >= f) { footY = f; fallV = -1; pet.Landed(); Save(); } }
        void Keep() { perch = null; pet.Perched = false; fallV = -1; Rectangle a = Screen.FromPoint(new Point((int)footX, (int)footY - 20)).WorkingArea; footX = Math.Max(a.Left + 60, Math.Min(a.Right - 60, footX)); footY = Math.Max(a.Top + 100, Math.Min(a.Bottom - 20, footY)); }
        void Tick() {
            // 有人动了键盘或鼠标，而鼠标没动、也没按：那就是敲了一下键盘。（滚轮分不出来，也会敲一下）
            uint t = Last(); Point c = Cursor.Position; bool btn = N.GetAsyncKeyState(1) < 0 || N.GetAsyncKeyState(2) < 0 || N.GetAsyncKeyState(4) < 0;
            int keys = t != lastTime && c == lastCur && !btn && !wasBtn ? 1 : 0; lastTime = t; lastCur = c; wasBtn = btn;
            double idle = unchecked((uint)Environment.TickCount - t) / 1000.0, now = clock.Elapsed.TotalSeconds, dt = Math.Min(0.05, Math.Max(0.001, now - lastTick)); lastTick = now;
            WatchPerch(now); Fall(dt); double k = K, left = Math.Round(footX - (ML + Pet.AX) * k), top = Math.Round(footY - (MT + 640) * k); pet.NearLeft = footX - 640 * k < Screen.FromPoint(new Point((int)footX, (int)footY - 20)).Bounds.Left;
            Input i = new Input(); i.Now = now; i.Keys = keys; i.Idle = idle; i.Down = btn; i.MX = (c.X - left) / k - ML; i.MY = (c.Y - top) / k - MT; i.GX = c.X / k; i.GY = c.Y / k; DateTime d = DateTime.Now; i.Hour = d.Hour; i.Day = d.Month * 31 + d.Day; i.Month = d.Month; i.Dom = d.Day; bool inside = i.MX > -ML && i.MX < Pet.CW + MR && i.MY > -MT && i.MY < Pet.CH + MB; i.HasMouse = inside;
            items = pet.Step(i); if (pet.ByeDone) { fade -= 0.07; if (fade <= 0) { timer.Stop(); Save(); Application.Exit(); return; } }
            Draw((int)left, (int)top, k);
            if (!down) { bool p = !(inside && Solid((int)(c.X - left), (int)(c.Y - top))); if (p != pass) { pass = p; int e = N.GetWindowLong(Handle, -20); N.SetWindowLong(Handle, -20, p ? e | 0x20 : e & ~0x20); } }   // 空白处点得穿
            if (pet.Typed != saved && now - savedAt > 15) { savedAt = now; Save(); }
            int w = pet.Act == "吊" || pet.Act == "落" || fallV >= 0 ? 16 : pet.Fast > 0 || inside || perch != null ? 30 : idle < 5 ? 45 : 120; if (timer.Interval != w) timer.Interval = w;
        }
        Bitmap Sheet(string f) { if (f == sheetName) return sheet; Bitmap b; using (Image s = Image.FromFile(Path.Combine(art, f))) { b = new Bitmap(s.Width, s.Height, PixelFormat.Format32bppPArgb); using (Graphics g = Graphics.FromImage(b)) { g.CompositingMode = CompositingMode.SourceCopy; g.DrawImage(s, new Rectangle(0, 0, s.Width, s.Height)); } } if (f.EndsWith("件.png")) { if (sheet != null) sheet.Dispose(); sheet = b; sheetName = f; } return b; }
        // 一张 JPEG，上半是颜色，下半是透明：拼回一张带透明的图
        unsafe Bitmap Unpack(Part a) {
            byte[] all; if (!bins.TryGetValue(a.File, out all)) bins[a.File] = all = File.ReadAllBytes(Path.Combine(art, a.File));
            using (MemoryStream ms = new MemoryStream(all, a.SX, a.SY)) using (Bitmap j = new Bitmap(ms)) {
                int w = j.Width, h = j.Height / 2; Bitmap o = new Bitmap(w, h, PixelFormat.Format32bppPArgb); BitmapData s = j.LockBits(new Rectangle(0, 0, w, h * 2), ImageLockMode.ReadOnly, PixelFormat.Format24bppRgb), t = o.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, PixelFormat.Format32bppPArgb);
                for (int y = 0; y < h; y++) { byte* c = (byte*)s.Scan0 + y * s.Stride, m = (byte*)s.Scan0 + (y + h) * s.Stride, d = (byte*)t.Scan0 + y * t.Stride; for (int x = 0; x < w; x++, c += 3, m += 3, d += 4) { int v = Math.Max(0, Math.Min(255, (m[1] - 8) * 255 / 239)); d[0] = (byte)(c[0] * v / 255); d[1] = (byte)(c[1] * v / 255); d[2] = (byte)(c[2] * v / 255); d[3] = (byte)v; } }
                j.UnlockBits(s); o.UnlockBits(t); return o;
            }
        }
        /* 缩一次，存着。身子会一鼓一鼓的，每一种高矮各存一张，来回就那么几张。录好的动作一格只用一次，只留最近几格 */
        Pic Get(Item it, double k) {
            bool clip = it.N.IndexOf('#') > 0; string id = it.N + (it.Flip ? "<" : "") + (it.SX != 1 || it.SY != 1 || it.R != 0 || it.Body ? "|" + it.SX.ToString("0.0000") + "|" + it.SY.ToString("0.0000") + "|" + it.R.ToString("0.00") : ""); Pic p;
            if (clip) { foreach (KeyValuePair<string, Pic> q in recent) if (q.Key == id) return q.Value; } else if (cache.TryGetValue(id, out p)) return p;
            Part a; if (!list.Parts.TryGetValue(pet.L + " " + it.N, out a) && !list.Parts.TryGetValue("-1 " + it.N, out a)) return null; bool jpg = a.File.EndsWith(".bin");
            double seat = list.Levels[pet.L].Seat, u = it.Body ? Pet.AX : it.PX, v = it.Body ? seat : it.PY, x = u + (a.X - u) * it.SX, y = v + (a.Y - v) * it.SY, w = a.W / a.S * it.SX, h = a.H / a.S * it.SY, cx = x + w / 2, cy = y + h / 2, r = it.R, bw = w, bh = h;
            if (r != 0) { double px = it.Body ? it.PX - it.X : it.PX, py = it.Body ? it.PY - it.Y : it.PY, co = Math.Cos(r), si = Math.Sin(r), dx = cx - px, dy = cy - py; cx = px + dx * co + dy * si; cy = py - dx * si + dy * co; bw = Math.Abs(w * co) + Math.Abs(h * si); bh = Math.Abs(w * si) + Math.Abs(h * co); }
            if (it.Flip) { cx = 2 * Pet.AX - cx; r = -r; } cx += ML; cy += MT; int x0 = (int)Math.Floor((cx - bw / 2) * k), y0 = (int)Math.Floor((cy - bh / 2) * k), x1 = (int)Math.Ceiling((cx + bw / 2) * k), y1 = (int)Math.Ceiling((cy + bh / 2) * k);
            p = new Pic(); p.X = x0; p.Y = y0; p.B = new Bitmap(Math.Max(1, x1 - x0), Math.Max(1, y1 - y0), PixelFormat.Format32bppPArgb); Bitmap src = jpg ? Unpack(a) : Sheet(a.File); if (!jpg) { Bitmap all = src; src = all.Clone(new Rectangle(a.SX, a.SY, a.W, a.H), PixelFormat.Format32bppPArgb); if (all != sheet) all.Dispose(); }        // 先单独裁出来，不然缩小时会沾上隔壁那张的边
            using (Graphics g = Graphics.FromImage(p.B)) {
                g.CompositingMode = CompositingMode.SourceCopy; g.InterpolationMode = clip ? InterpolationMode.HighQualityBilinear : InterpolationMode.HighQualityBicubic; g.PixelOffsetMode = PixelOffsetMode.HighQuality; g.TranslateTransform((float)(cx * k - x0), (float)(cy * k - y0)); if (r != 0) g.RotateTransform((float)(-r * 180 / Math.PI)); if (it.Flip) g.ScaleTransform(-1, 1);
                g.DrawImage(src, new RectangleF((float)(-w * k / 2), (float)(-h * k / 2), (float)(w * k), (float)(h * k)), new RectangleF(0, 0, a.W, src.Height), GraphicsUnit.Pixel);
            }
            src.Dispose(); if (clip) { recent.Add(new KeyValuePair<string, Pic>(id, p)); return p; } cache[id] = p; bytes += p.B.Width * p.B.Height * 4; return p;
        }
        /* 换一档毛、换大小、或者存得太多了，就全扔掉重来。只在开画之前扔，画到一半不扔 */
        void Trim(double k) { while (recent.Count > 4) { Pic z = recent[0].Value; recent.RemoveAt(0); z.B.Dispose(); foreach (Drawn d in old) if (d.P == z) d.P = null; } if (cacheL == pet.L && cacheK == k && bytes < 60000000) return; foreach (Pic q in cache.Values) q.B.Dispose(); cache.Clear(); if (cacheK != k) { foreach (KeyValuePair<string, Pic> q in recent) q.Value.B.Dispose(); recent.Clear(); } bytes = 0; cacheL = pet.L; cacheK = k; if (sheet != null) { sheet.Dispose(); sheet = null; } sheetName = ""; foreach (Drawn d in old) d.P = null; }
        bool Solid(int x, int y) { foreach (Drawn d in old) { if (d.P == null || "跑跳栅问数围".IndexOf(d.Key[0]) >= 0 || d.Key[0] == '手' || d.Key[0] == '扑' || d.Key[0] == '絮' || d.Key[0] == '话' || !d.R.Contains(x, y)) continue; if (d.P.B.GetPixel(x - d.R.X, y - d.R.Y).A > 150) return true; } return false; }
        void Canvas(int w, int h) {
            if (w == cw && h == ch) return; Free(); cw = w; ch = h; N.BMI b = new N.BMI(); b.Size = 40; b.W = w; b.H = -h; b.Planes = 1; b.Bits = 32; IntPtr bits, sdc = N.GetDC(IntPtr.Zero); mdc = N.CreateCompatibleDC(sdc); dib = N.CreateDIBSection(mdc, ref b, 0, out bits, IntPtr.Zero, 0); oldBmp = N.SelectObject(mdc, dib); N.ReleaseDC(IntPtr.Zero, sdc);
            canvas = new Bitmap(w, h, w * 4, PixelFormat.Format32bppPArgb, bits); old = new List<Drawn>(); shownX = int.MinValue;
        }
        void Free() { if (canvas == null) return; canvas.Dispose(); canvas = null; N.SelectObject(mdc, oldBmp); N.DeleteObject(dib); N.DeleteDC(mdc); }
        /* 和上一次比，只有变了的那几块要重画：擦掉那一块，把压在上面的都按顺序补回去 */
        void Draw(int left, int top, double k) {
            Trim(k); Canvas((int)Math.Ceiling((ML + Pet.CW + MR) * k), (int)Math.Ceiling((MT + Pet.CH + MB) * k)); List<Drawn> now = new List<Drawn>(); Rectangle all = new Rectangle(0, 0, cw, ch), dirty = Rectangle.Empty;
            foreach (Item it in items) { if (it.A <= 0) continue; Pic p = Get(it, k); if (p == null) continue; Drawn d = new Drawn(); d.P = p; d.A = it.A; int dx = (int)Math.Round((it.Flip ? -it.X : it.X) * k), dy = (int)Math.Round(it.Y * k); d.R = new Rectangle(p.X + dx, p.Y + dy, p.B.Width, p.B.Height); d.Key = it.N; now.Add(d); }
            int i = 0, j = 0; while (i < old.Count || j < now.Count) {
                Drawn a = i < old.Count ? old[i] : null, b = j < now.Count ? now[j] : null;
                if (a != null && b != null && a.P == b.P && a.R == b.R && a.A == b.A) { i++; j++; continue; }
                bool later = false; if (a != null && b != null) for (int q = j + 1; q < now.Count; q++) if (now[q].P == a.P && now[q].R == a.R) { later = true; break; }
                if (a != null && !later) { dirty = dirty.IsEmpty ? a.R : Rectangle.Union(dirty, a.R); i++; if (b != null && b.Key[0] == a.Key[0]) { dirty = Rectangle.Union(dirty, b.R); j++; } } else { dirty = dirty.IsEmpty ? b.R : Rectangle.Union(dirty, b.R); j++; }
            }
            dirty.Intersect(all); bool first = shownX == int.MinValue; if (first) dirty = all; if (dirty.IsEmpty && left == shownX && top == shownY && fade == shownFade) return;
            if (!dirty.IsEmpty) using (Graphics g = Graphics.FromImage(canvas)) {
                g.SetClip(dirty); g.CompositingMode = CompositingMode.SourceCopy; using (SolidBrush z = new SolidBrush(Color.FromArgb(0, 0, 0, 0))) g.FillRectangle(z, dirty); g.CompositingMode = CompositingMode.SourceOver; g.InterpolationMode = InterpolationMode.NearestNeighbor; g.PixelOffsetMode = PixelOffsetMode.Half;
                foreach (Drawn d in now) { Rectangle r = Rectangle.Intersect(d.R, dirty); if (r.IsEmpty) continue; if (d.A >= 1) g.DrawImage(d.P.B, r, r.X - d.R.X, r.Y - d.R.Y, r.Width, r.Height, GraphicsUnit.Pixel); else using (ImageAttributes ia = new ImageAttributes()) { ColorMatrix cm = new ColorMatrix(); cm.Matrix33 = (float)d.A; ia.SetColorMatrix(cm); g.DrawImage(d.P.B, r, r.X - d.R.X, r.Y - d.R.Y, r.Width, r.Height, GraphicsUnit.Pixel, ia); } }
                g.Flush(FlushIntention.Sync);
            }
            old = now; Push(left, top, dirty, first);
        }
        unsafe void Push(int left, int top, Rectangle d, bool first) {
            N.P pos = new N.P(left, top), sz = new N.P(cw, ch), zero = new N.P(0, 0); N.Blend bl = new N.Blend(); bl.Alpha = (byte)(255 * Math.Max(0, Math.Min(1, fade))); bl.Format = 1; N.RC rc = new N.RC(); rc.L = d.Left; rc.T = d.Top; rc.R = d.Right; rc.B = d.Bottom;
            N.ULW u = new N.ULW(); u.Size = Marshal.SizeOf(typeof(N.ULW)); u.PtDst = (IntPtr)(&pos); u.PSize = (IntPtr)(&sz); u.Src = mdc; u.PtSrc = (IntPtr)(&zero); u.PBlend = (IntPtr)(&bl); u.Flags = 2; if (!first && !d.IsEmpty) u.Dirty = (IntPtr)(&rc);
            N.UpdateLayeredWindowIndirect(Handle, ref u); shownX = left; shownY = top; shownFade = fade;
        }
        protected override void OnMouseDown(MouseEventArgs e) { if (e.Button == MouseButtons.Left) { down = true; moved = false; grab = Cursor.Position; gx = footX; gy = footY; } }
        protected override void OnMouseMove(MouseEventArgs e) {
            if (!down) return; Point c = Cursor.Position; int dx = c.X - grab.X, dy = c.Y - grab.Y; if (!moved && dx * dx + dy * dy < 16) return;
            if (!moved) {
                if (!pet.CanLift) return; moved = true; perch = null; fallV = -1; double k = K; Input i = new Input(); i.MX = (grab.X - footX) / k + Pet.AX; i.MY = (grab.Y - footY) / k + 640; i.GX = grab.X / k; i.GY = grab.Y / k; pet.PickUp(i);
            }
            footX = gx + dx; footY = gy + dy; Draw((int)Math.Round(footX - (ML + Pet.AX) * K), (int)Math.Round(footY - (MT + 640) * K), K);
        }
        protected override void OnMouseUp(MouseEventArgs e) {
            if (e.Button == MouseButtons.Right && !down) { menu.Show(Cursor.Position); return; }
            if (!down || e.Button != MouseButtons.Left) return; down = false; if (!moved) return; double[] d = pet.Dropped(); footX += d[0] * K; footY += d[1] * K; FindPerch();
            if (perch != null) { if (footX > perch.R - 8 * dpi || footX < perch.X + 8 * dpi) Hang(perch, footX > perch.R - 8 * dpi ? 1 : -1); } else { Keep(); Save(); }
        }
        [STAThread] static void Main() {
            bool first; using (System.Threading.Mutex m = new System.Threading.Mutex(true, "DesktopSheep", out first)) { if (!first) return; N.SetProcessDPIAware(); Application.EnableVisualStyles(); Application.Run(new Sheep()); }
        }
    }
}
