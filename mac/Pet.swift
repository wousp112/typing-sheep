// 羊的脑子：来了几下按键、手在哪，决定这一刻该贴哪几张图。和窗口无关；Windows 版 Sheep.cs 照着这一份写，逐帧对过。
import Foundation

let FULL = 6000.0                                                   // 敲多少下长成大毛球（好改的那个数）
let GRIPX = 528.8, GRIPY = 491.5                                                // 扒窗沿最后一格，羊坐着的那一点在画布哪里
let CW = 940.0, CH = 780.0, AX = 470.0                              // 画布大小；羊的中线

struct Input { var now = 0.0, keys = 0, mx = 0.0, my = 0.0, hasMouse = false, down = false, idle = 0.0, gx = 0.0, gy = 0.0, hour = 12, day = 0, month = 1, dom = 1 }     // gx gy：鼠标在整个屏幕上的位置，单位和画布一样，y 向下
struct Item { var n: String, x = 0.0, y = 0.0, body = false, sx = 1.0, sy = 1.0, a = 1.0, r = 0.0, px = 0.0, py = 0.0, flip = false }
// body：绕着坐垫中心一起压扁、弹起。别的：先绕 (px,py) 放大 sx sy，再绕它转 r（逆时针），最后挪 x y。flip：整张画布左右翻过来
struct Seg { var fps = 20.0, g = 0.0, ax = 0.0, ay = 0.0, piv: [(Double, Double)] = [], n = 0 }            // 录好的一段动作：毛有多长、窗角在哪、每一格抓在哪
struct Level { var g = 0.0, cov = 0.0, ox = 0.0, oy = 0.0, dx = 0.0, zy = 0.0, hy = 0.0, head = 0.0, mouth = 0.0, seat = 0.0, reach: [Double] = [], w = 0.0, top = 0.0, can = true, near = 1.0 }
struct Key { var x = 0.0, z = 0.0, w = 0.0, row = 0, mod = false, d = 0.0, v = 0.0 }
struct Paw { var s = 1.0, st = 0, t = 0.0, x = 0.0, z = 0.0, h = 0.25, x0 = 0.0, z0 = 0.0, h0 = 0.0, T = 0.05, k = -1, miss = false }   // st：0 悬着 1 落下 2 按住 3 抬起

@inline(__always) func cl(_ x: Double, _ a: Double = 0, _ b: Double = 1) -> Double { min(b, max(a, x)) }
@inline(__always) func mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

/// 打字的手：来一次按键，就派一只爪子去找一颗键，按到底再抬起来。
final class Hands {
    static let travel = 0.075
    var keys: [Key], paw = [Paw(s: -1, x: -0.42), Paw(s: 1, x: 0.42)], f = 0.0, last = -9.0
    private var s: UInt32 = 7, q = 0, side = 0, drift = 0.0
    init(_ k: [Key]) { keys = k }
    private func rnd() -> Double { s = s &* 1664525 &+ 1013904223; return Double(s) / 4294967296 }
    func press(_ t: Double) { let g = t - last; last = t; f += (cl((1 / max(g, 0.03) - 3.5) / 9) - f) * (g > 0.8 ? 1 : 0.35); q = min(q + 1, 4) }
    private func pick(_ i: Int, _ reach: [Double]) -> Int {
        drift += 0.55 + 0.35 * rnd(); let p = paw[i], o = paw[1 - i], c = p.s * 0.44 + 0.40 * sin(drift * 0.62); var best = 0, bs = -99.0
        for (j, k) in keys.enumerated() where j != p.k {
            let r = reach[j]; var v = (r > 0 ? 3.0 : 0) + min(r, 0.5) * 2 - abs(k.x - c) * 1.7
            v += [-0.7, 0.35, 0.75, 0.25][k.row]; v -= k.mod ? 0.5 : 0; v += rnd() * 0.95
            v -= abs(k.x - o.x) < 0.34 ? 2 : 0; v -= (k.x - o.x) * p.s < 0 ? 3 : 0; v -= k.x * p.s < -0.34 ? 9 : 0
            if v > bs { bs = v; best = j }
        }
        return best
    }
    /// 返回这一步碰到了什么：1 按到键，2 拍在毛上
    func step(_ dt: Double, _ t: Double, _ reach: [Double]) -> [Int] {
        var out: [Int] = []
        while q > 0 {
            var i = side; func free(_ p: Paw) -> Bool { p.st == 0 || (p.st == 3 && p.h > 0.025) }
            if !free(paw[i]) { if paw[1 - i].st == 0 { i = 1 - i } else { break } }
            q -= 1; let k = pick(i, reach); var p = paw[i]; p.k = k; p.miss = reach[k] <= 0; p.st = 1; p.t = 0; p.x0 = p.x; p.z0 = p.z; p.h0 = p.h
            p.T = (p.miss ? 0.07 : mix(0.075, 0.034, f)) + 0.05 * cl(((keys[k].x - p.x) * (keys[k].x - p.x) + (keys[k].z - p.z) * (keys[k].z - p.z)).squareRoot() - 0.3); paw[i] = p; side = 1 - i
        }
        for i in 0..<2 {
            var p = paw[i]; p.t += dt; let H = p.miss ? (t - last > 0.22 ? 0.09 : 0.34) : mix(0.27, 0.06, f.squareRoot())
            if p.st == 1 {
                let u = cl(p.t / p.T), e = 1 - (1 - u) * (1 - u), o = p.h; p.x = mix(p.x0, keys[p.k].x, e); p.z = mix(p.z0, keys[p.k].z, e); p.h = mix(p.h0, -Hands.travel, u * u)
                if o > 0 && (p.h <= 0 || u >= 1) { out.append(p.miss ? 2 : 1) }; if u >= 1 { p.st = 2; p.t = 0 }
            } else if p.st == 2 { p.h = -Hands.travel; if p.t > mix(0.075, 0.034, f) { p.st = 3; p.t = 0; p.h0 = p.h } }
            else if p.st == 3 { let u = cl(p.t / mix(0.20, 0.055, f)); p.h = mix(p.h0, H, 1 - (1 - u) * (1 - u)); if u >= 1 { p.st = 0 } }
            else { let to = H * (t - last > 0.6 ? 0.55 : 1); p.h += (to - p.h) * min(1, dt * 9); if abs(p.h - to) < 0.002 { p.h = to } }
            paw[i] = p
        }
        for j in keys.indices {                                     // 键帽：被压着就跟着蹄子走，松开自己弹回来
            var d = 0.0; let k = keys[j]
            for p in paw where p.h < 0 && !p.miss { let dx = max(0, abs(k.x - p.x) - k.w / 2), dz = max(0, abs(k.z - p.z) - 0.08); d = max(d, j == p.k ? -p.h : -p.h - (dx * dx + dz * dz) / 0.42 - 0.012) }
            if d > 0 && d >= k.d { keys[j].d = d; keys[j].v = 0 } else if k.d != 0 || k.v != 0 { var v = k.v + (-k.d * 5200 - k.v * 62) * dt, e = k.d + v * dt; if e < d { e = d; v = 0 }; if abs(e) < 0.0005 && abs(v) < 0.05 { e = 0; v = 0 }; keys[j].d = e; keys[j].v = v }
        }
        return out
    }
    var busy: Bool { q > 0 || paw[0].st != 0 || paw[1].st != 0 }
}

final class Pet {
    let lv: [Level], hands: Hands, paws: [String: (Double, Double)]          // paws：每张手的图里，蹄子在画布哪一点
    var typed: Double, full = FULL, rnd: () -> Double = { Double.random(in: 0..<1) }, sound: (String) -> Void = { _ in }
    private(set) var L = 0, frac = 0.0; var dragging = false
    let segs: [String: Seg]
    /// 正在演录好的一段：剪（剪毛到戴围巾）、后（收尾）、吊（被拎着）、落（松手掉到垫子上）、抖、扒（扒着窗沿）、坠（一直掉到桌面底下）
    private(set) var act = "", actN = "", actT = 0.0
    var scarf = false, nearLeft = false, perched = false, edge = (0.0, 0.0)          // 剪完戴着围巾；左边没地方了就反过来演；坐在窗口上；窗角在画布哪里
    private var flip = false, th = 0.0, om = 0.0, hx = 0.0, hy = 0.0, hu = 0.0, hv = 0.0, tx = 0.0, ty = 0.0, sx0 = 0.0, sy0 = 0.0, fy = 0.0, fv = 0.0, fx = 0.0, shakeAt = -1.0
    private var night = "", nightT = 0.0, nightDay = -1, nightEnd = -9999.0, lambs: [Double] = [], nextLamb = 0.0; private(set) var count = 0
    private var last = 0.0, started = -1.0, lastKey = -99.0, sq = 1.0, sv = 0.0, sqT = 1.0, off = 0.0
    private var seq: [(String, Double)] = [], seqT = 0.0, seqName = "", stuff = 0.0, stuffAt = 1.6, talk = 0.0, smile = 0.0, wow = 0.0, missed = false
    private var nextBlink = 2.0, blinkT = 9.0, nextLook = 7.0, look = "", lookT = 0.0, nextYawn = 0.0
    private var dep = 0.0, dv = 0.0, over = 0.0, px = 0.0, lastMove = -9.0, lx = 0.0, ly = 0.0, lastBaa = -99.0, petting = false
    private struct Fluff { var x, y, vx, vy, t: Double, k: Int }; private var fl: [Fluff] = []
    private(set) var byeDone = false

    init(levels: [Level], keys: [Key], paws: [String: (Double, Double)], segs: [String: Seg], typed: Double) { self.segs = segs; lv = levels; hands = Hands(keys); self.paws = paws; self.typed = typed }
    /// 长毛的曲线：开头快一点，几十下就看得出来；越往后越慢
    func place(_ first: Bool) {
        frac = pow(cl(typed / full), 0.6) * Double(lv.count - 1); let l = min(lv.count - 1, Int(frac + 1e-9))
        if l != L { if !first { off += lv[L].oy - lv[l].oy; sv += 1.1 }; L = l }      // 长大一档：噗地鼓一下，键盘被顶出去一点
    }
    var typing: Bool { last - lastKey < 0.9 || hands.busy }
    var fast: Int { !act.isEmpty || !night.isEmpty || typing || dragging || !seq.isEmpty || !fl.isEmpty || petting ? 2 : (abs(sq - sqT) > 0.002 || abs(sv) > 0.02 || blinkT < 0.3 || smile > 0 || wow > 0 || abs(off) > 0.2 ? 1 : 0) }
    func say(_ n: String, _ s: [(String, Double)]) { seqName = n; seq = s; seqT = 0; look = "" }
    /// 毛够长（第 6 档起）才真剪；太短就抱着毛摇头
    func askShear() {
        if seqName == "睡" || !act.isEmpty { return }
        if L >= 6 { start("剪", L >= 10 ? "剪大" : "剪中"); flip = nearLeft; typed = 0; sound("剪毛"); return }
        say("不", [("不1", 0.28), ("不0", 0.20), ("不2", 0.24), ("不0", 0.24), ("不2", 0.24), ("不0", 0.24), ("不2", 0.24), ("不1", 0.9)]); talk = 2.6; sv -= 0.5
    }
    private func start(_ a: String, _ n: String) { act = a; actN = n; actT = 0; seq = []; seqName = ""; look = ""; petting = false; dep = 0; dv = 0; night = ""; flip = false }
    private var g: Double { L + 1 < lv.count ? mix(lv[L].g, lv[L + 1].g, frac - Double(L)) : lv[L].g }
    private func wide(_ g: Double) -> Double { for i in 1..<lv.count where g <= lv[i].g || i == lv.count - 1 { return mix(lv[i - 1].w, lv[i].w, cl((g - lv[i - 1].g) / (lv[i].g - lv[i - 1].g))) }; return lv[0].w }
    /// 毛长最接近的那一套，和它要放大多少
    private func near(_ k: String) -> (String, Double) { var b = "", d = 9.0; for i in 0..<9 { guard let s = segs["\(k)\(i)"] else { break }; if abs(s.g - g) < d { d = abs(s.g - g); b = "\(k)\(i)" } }; return (b, wide(g) / wide(segs[b]!.g)) }
    var canLift: Bool { act.isEmpty || act == "落" || act == "抖" }
    /// 拎起来：mx my 是鼠标在画布哪里
    func lift(_ i: Input) { start("吊", ""); dragging = true; perched = false; th = 0; om = 0; hx = i.gx / 200; hy = i.gy / 200; hu = 0; hv = 0; sx0 = AX; sy0 = lv[L].top + 24; tx = sx0; ty = sy0; wow = 0 }
    func sleepNow() { say("睡", [("脸半", 0.12), ("脸哈1", 0.2), ("脸哈2", 0.8), ("脸闭", 0.7)]) }
    /// 松手。返回窗口要跟着挪多少，挪完羊就在垫子正上方，自己掉下去
    func dropped() -> (Double, Double) {
        dragging = false; guard act == "吊" else { return (0, 0) }; let (n, f) = near("吊" + (hasScarf ? "围" : "")), p = segs[n]!.piv[4], s = lv[L].seat, y = s + (p.1 - s) * f, d = (tx - AX, ty - y)
        start("落", ""); fy = -110 * f; fv = 0; fx = sin(th) * 170 * f; return d
    }
    func shiftFall(_ d: Double) { fy = min(-4, fy + d) }                                                               // 落脚点抬高了 d，少掉一截
    func slip(_ side: Int) { start("扒", near(scarf && L < 6 ? "扒围" : "扒").0); flip = side < 0 }                                                 // 扒住窗沿。side：1 右边，-1 左边
    func plunge() { start("坠", ""); perched = false; fx = 0 }                                                          // 脚下一空
    func landed() { act = ""; sv -= 2.8; sq = min(sq, 1); wow = 0.5; shakeAt = last + 0.6; appear = 0 }
    private var appear = 9.0, wearing = false
    private var hasScarf: Bool { scarf || wearing }

    func step(_ i: Input) -> [Item] {
        if started < 0 { started = i.now; last = i.now; lastKey = i.now - 50; nextBlink = i.now + 2; nextLook = i.now + 6; place(true) }
        let dt = min(0.12, max(0, i.now - last)); last = i.now; let sleeping = seqName == "睡"
        if i.keys > 0 { typed = min(full, typed + Double(i.keys)); lastKey = i.now; if act != "剪" { place(false) }; if !sleeping { for _ in 0..<min(3, i.keys) { hands.press(i.now) } } }
        wearing = (i.month == 1 && i.dom >= 26) || (i.month == 2 && i.dom <= 21); if scarf && L >= 6 && act.isEmpty { scarf = false }        // 春节前后也戴；毛长厚了就摘
        if act == "剪" && actT + dt >= Double(segs[actN]!.n) / segs[actN]!.fps { act = "后"; actT = 0; scarf = true; place(true); sv += 0.9; smile = 1.2 }
        let v = lv[L], n = 4
        for j in 0..<n { for h in hands.step(dt / Double(n), i.now - dt + dt * Double(j + 1) / Double(n), v.reach) { sv -= h == 1 ? 0.24 * (1 - 0.6 * hands.f) : 0.36; if h == 2 { missed = true } } }
        let busy = i.now - lastKey < 0.9
        // 摸头：手停在头上动一动，毛陷下去；松手弹回来
        var on = false
        if i.hasMouse && !i.down && !dragging && !sleeping && act.isEmpty {
            let rx = v.w * 0.32, cy = v.top + (v.head - v.top) * 0.42, ry = (v.head - v.top) * 0.62, a = (i.mx - AX) / rx, b = (i.my - cy) / ry; on = a * a + b * b < 1
            if (i.mx - lx) * (i.mx - lx) + (i.my - ly) * (i.my - ly) > 4 { lastMove = i.now; lx = i.mx; ly = i.my }; px = cl(a * 1.3, -1, 1)
        }
        over = on ? (i.now - lastMove < 0.5 ? over + dt : over) : 0
        let press = on && over > 0.25 && i.now - lastMove < (busy ? 0.3 : 5) && seq.isEmpty
        if press && !petting { petting = true; look = ""; if i.now - lastBaa > 8 { lastBaa = i.now; sound("咩") } }
        if petting { for _ in 0..<4 { dv += (((press ? 1 : 0) - dep) * 230 - dv * 13) * dt / 4; dep += dv * dt / 4 }; if !press && dep < 0.12 { petting = false; dep = 0; dv = 0; smile = 0.7; sv += 1.6 } }
        // 毛盖住嘴，憋久了：噗
        if seq.isEmpty && !petting && !dragging && act.isEmpty && v.cov > 0.3 {
            if busy { stuff += dt }
            if stuff > stuffAt { stuff = 0; stuffAt = 5 + rnd() * 5; say("噗", [("噗0", 0.42), ("噗1", 0.17), ("噗2", 0.05), ("噗3", 0.13), ("噗4", 0.13), ("噗5", 1.1), ("噗6", 0.12), ("噗7", 0.14)]) }
        }
        // 没人理：打哈欠
        if i.idle > 180 && seq.isEmpty && !petting && !dragging && act.isEmpty && night.isEmpty { if nextYawn == 0 { nextYawn = i.now }; if i.now >= nextYawn { nextYawn = i.now + 55 + rnd() * 45; say("哈欠", [("脸半", 0.18), ("脸哈1", 0.28), ("脸哈2", 1.0), ("脸哈1", 0.2), ("脸闭", 0.6), ("脸半", 0.18)]) } } else if i.idle < 60 { nextYawn = 0 }
        var face = "", body = "身", hug = false; sqT = petting ? 1 - 0.045 * cl(dep) : dragging ? 1.05 : 1
        if !seq.isEmpty {
            let before = seqT; seqT += dt; var a = 0.0, cur = seq.count
            for (k, s) in seq.enumerated() { if seqT < a + s.1 { cur = k; break }; a += s.1 }
            if seqName == "噗" && before < 0.59 && seqT >= 0.59 { sound("噗"); sv -= 0.9; for _ in 0..<8 { let r = (rnd() - 0.5) * 2.4; fl.append(Fluff(x: AX + (rnd() - 0.5) * 40, y: v.mouth + 26, vx: sin(r) * 430, vy: -90 - rnd() * 210, t: 0, k: Int(rnd() * 4))) } }
            if cur >= seq.count { if sleeping { byeDone = true; face = "脸闭" } else { seq = []; seqName = "" } } else { let s = seq[cur].0; if s.hasPrefix("不") { body = s; hug = true } else { face = s } }
            if seqName == "哈欠" || sleeping { sqT = face == "脸哈2" ? 1.035 : 1 }
        }
        blinkT += dt; smile = max(0, smile - dt); wow = max(0, wow - dt); talk = max(0, talk - dt)
        if seq.isEmpty && !sleeping {
            if i.now > nextBlink { blinkT = 0; nextBlink = i.now + 2.4 + rnd() * 3.2 }
            if missed && !busy { missed = false; wow = 1.0 }
            if petting { let c = min(2, max(0, Int((px + 1) * 1.5))); if dep > 0.22 { body = "摸\(c)\(dep > 0.72 ? 1 : 0)" } else { face = "脸笑" } }
            else if dragging { face = "脸惊" }
            else if blinkT < 0.17 && look.isEmpty { face = blinkT < 0.045 || blinkT > 0.12 ? "脸半" : "脸闭" }
            else if busy { look = ""; face = !v.can ? "脸扑" : v.near < 0.25 ? "脸使劲" : "脸低"; nextLook = i.now + 5 + rnd() * 8 }
            else if smile > 0 { face = "脸笑" } else if wow > 0 { face = "脸惊" }
            else {
                if look.isEmpty && i.now > nextLook { let r = rnd(); look = r < 0.3 ? "看左" : r < 0.6 ? "看右" : r < 0.8 ? "脸左" : "脸右"; lookT = 1.0 + rnd() * 1.1 }
                if !look.isEmpty { lookT -= dt; if look.hasPrefix("看") { body = look } else { face = look }; if lookT <= 0 { look = ""; nextLook = i.now + 8 + rnd() * 14; blinkT = 0 } }
            }
        }
        if act == "落" || act == "坠" { face = "脸惊"; body = "身"; hug = false }; if act == "抖" { body = "身" }; if !night.isEmpty && seq.isEmpty && face.isEmpty { face = night == "数" && nightT > 9 ? "脸闭" : nightT > 6 ? "脸半" : "脸左"; if nearLeft && face == "脸左" { face = "脸右" }; body = "身" }
        // 身子是一根弹簧；平时轻轻喘气
        for _ in 0..<4 { sv += ((sqT - sq) * 170 - sv * 11) * dt / 4; sq += sv * dt / 4 }; sq = cl(sq, 0.86, 1.12)
        off *= exp(-dt * 7); if abs(off) < 0.2 { off = 0 }
        let br = sin((i.now - started) * 1.9) * 0.005, y = ((sq + br) / 0.004 + 0.5).rounded(.down) * 0.004
        var gs = 1.0; if L + 1 < lv.count { gs = 1 + (lv[L + 1].w / v.w - 1) * ((frac - Double(L)) * 4).rounded(.down) / 4 }
        let sx = gs / y.squareRoot(), sy = gs * y
        var o = [Item(n: "垫"), Item(n: body, body: true, sx: sx, sy: sy)]; if !face.isEmpty { o.append(Item(n: face, body: true, sx: sx, sy: sy)) }
        if hasScarf && !hug { o.append(Item(n: "围巾", body: true, sx: sx, sy: sy)) }
        let ko = off.rounded(); o.append(Item(n: "键盘", y: ko))
        for (j, k) in hands.keys.enumerated() where k.d > 0.019 { o.append(Item(n: "键\(j)_\(k.d > 0.055 ? 2 : 1)", y: ko)) }
        if !hug {
            for h in 0..<2 {
                let p = hands.paw[h]
                if v.can {
                    let c = min(6, max(0, Int((0.86 - p.x * p.s) / 0.2 + 0.5))), lift = [-0.075, 0.03, 0.13, 0.25]; var b = 0; for q in 1..<4 where abs(p.h - lift[q]) < abs(p.h - lift[b]) { b = q }
                    let gx = p.s * (0.86 - 0.2 * Double(c)); o.append(Item(n: "手\(h)_\(c)\(b)", x: (p.x - gx) * v.dx, y: p.z * v.zy + (p.h - lift[b]) * v.hy + ko))
                } else {
                    let u = [-0.2, 0.03, 0.27, 0.5, 0.73, 0.97, 1.2], w = cl(p.h > 0 ? p.h * 0.5 : p.h / 0.30, -0.2, 1.2) /* 抬起来只抬一点，高了会盖住眼睛 */; var b = 0; for q in 1..<7 where abs(w - u[q]) < abs(w - u[b]) { b = q }
                    let m = b == 0 ? 1 : b == 6 ? 5 : (w > u[b] ? b : b - 1), A = paws["\(L) 扑\(h)_\(m)"]!, B = paws["\(L) 扑\(h)_\(m + 1)"]!, me = paws["\(L) 扑\(h)_\(b)"]!, t = (w - u[m]) / (u[m + 1] - u[m])
                    o.append(Item(n: "扑\(h)_\(b)", x: mix(A.0, B.0, t) - me.0 + (busy ? sin(i.now * 17 + Double(h) * 2.6) * 9 : 0), y: mix(A.1, B.1, t) - me.1))
                }
            }
        }
        o = stage(o, i, dt, gs)
        for k in fl.indices { fl[k].t += dt; fl[k].vy += 330 * dt; fl[k].vx *= 1 - dt * 1.6; fl[k].vy *= 1 - dt * 1.4; fl[k].x += fl[k].vx * dt; fl[k].y += fl[k].vy * dt; if fl[k].y > 690 { fl[k].y = 690; fl[k].vx *= 1 - dt * 8; fl[k].vy = 0 } }
        fl.removeAll { $0.t > 2.6 }; for f in fl { o.append(Item(n: "絮\(f.k)", x: f.x, y: f.y, a: cl((2.6 - f.t) / 0.6))) }
        if talk > 0 { o.append(Item(n: "话", x: AX - 60, y: max(2, v.top - 104), a: cl(min(talk / 0.2, (2.6 - talk) / 0.15)))) }
        return o
    }
    /// 录好的动作在这里换上去
    private func stage(_ o: [Item], _ i: Input, _ dt: Double, _ gs: Double) -> [Item] {
        appear += dt; actT += act.isEmpty ? 0 : dt; let v = lv[L]; func fade(_ a: [Item], _ k: Double) -> [Item] { a.map { var q = $0; q.a *= cl(k); return q } }
        func frame(_ n: String, _ t: Double) -> Item { let s = segs[n]!; return Item(n: "\(n)#\(min(s.n - 1, max(0, Int(t * s.fps))))", flip: flip) }
        switch act {
        case "剪": let c = frame(actN, actT); return actT < 0.22 ? [c] + fade(o, 1 - actT / 0.22) : [c]
        case "后": let c = frame("剪大", 99); if actT > 0.28 { act = "" }; return o + fade([c], 1 - actT / 0.28)
        case "吊":
            let n = max(1, Int((dt * 240).rounded(.up))), h = dt / Double(n), gx = i.gx / 200, gy = i.gy / 200
            for _ in 0..<n {                                             // 重心吊在抓点下面 1.02；手怎么动，它就怎么晃
                let ax = cl((gx - hx) * 900 - hu * 60, -70, 70), ay = cl((gy - hy) * 900 - hv * 60, -70, 70); hu += ax * h; hv += ay * h; hx += hu * h; hy += hv * h
                om += ((-(11.7 - ay) * 1.02 * sin(th) - ax * 1.02 * cos(th)) / 1.2604 - om * 1.5) * h; th += om * h; if abs(th) > 0.95 { th = th < 0 ? -0.95 : 0.95; om *= -0.25 }
            }
            let e = cl(actT / 0.16), u = e * e * (3 - 2 * e); tx = mix(sx0, i.mx, u); ty = mix(sy0, i.my, u)
            let (m, f) = near("吊" + (hasScarf ? "围" : "")), q = min(8, max(0, Int((th / 0.19635 + 4).rounded()))), p = segs[m]!.piv[q]
            return [Item(n: "\(m)#\(q)", x: tx - p.0, y: ty - p.1, sx: f, sy: f, r: th - Double(q - 4) * 0.19635, px: p.0, py: p.1)]
        case "落":
            fv += 2340 * dt; fy += fv * dt; let k = exp(-actT * 9)
            if fy >= 0 { landed(); return o.filter { $0.n == "垫" || $0.body } }
            return o.compactMap { q in var q = q; if q.n == "垫" { q.a = cl(actT / 0.1); return perched ? nil : q }; if !q.body { return nil }; q.x = fx * k; q.y = fy; q.r = th * k; q.px = AX + fx * k; q.py = v.head + fy; return q }
        case "坠": return o.compactMap { q in if !q.body { return nil }; var q = q; q.r = 0.10 * sin(actT * 9); q.px = AX; q.py = v.head; return q }
        case "抖":
            let (_, f) = near("抖" + (hasScarf ? "围" : "")), s = segs[actN]!; if actT >= Double(s.n) / s.fps { act = ""; break }
            var c = frame(actN, actT); c.sx = f; c.sy = f; c.px = AX; c.py = v.seat; return o.compactMap { $0.n == "身" ? c : $0.body || $0.n.hasPrefix("手") || $0.n.hasPrefix("扑") ? nil : perched && $0.n == "垫" ? nil : $0 }
        case "扒":
            let f = near(actN.hasPrefix("扒围") ? "扒围" : "扒").1, s = segs[actN]!; var c = frame(actN, actT); let ex = flip ? 2 * AX - edge.0 : edge.0; c.sx = f; c.sy = f; c.px = s.ax; c.py = s.ay; c.x = ex - s.ax; c.y = edge.1 - s.ay
            if actT >= Double(s.n) / s.fps { gripDone = true }; return [c]
        default: break
        }
        var o = o; if perched { o.removeAll { $0.n == "垫" } }; if appear < 0.18 { o = o.map { var q = $0; if !q.body { q.a = appear / 0.18 }; return q } }
        if shakeAt > 0 && i.now > shakeAt { shakeAt = -1; let n = near("抖" + (hasScarf ? "围" : "")).0; if act.isEmpty && seq.isEmpty && !petting && !typing && !n.isEmpty { start("抖", n) } }
        return count(o, i, dt)
    }
    var gripDone = false; var gripSide: Int { flip ? -1 : 1 }
    /// 扒完那一刻，羊在画布哪里（相对平时坐着的地方）
    var edgeOut: (Double, Double) { let s = segs[actN]!, f = near(actN.hasPrefix("扒围") ? "扒围" : "扒").1, e = flip ? 2 * AX - edge.0 : edge.0, x = e + (GRIPX - s.ax) * f - AX, y = edge.1 + (GRIPY - s.ay) * f - lv[L].seat; return (flip ? -x : x, y) }
    /// 半夜：先问一句，再数羊，越来越快；数完歇一刻钟
    private func count(_ o: [Item], _ i: Input, _ dt: Double) -> [Item] {
        if i.hour >= 5 || perched { night = ""; return o }; if nightDay != i.day { nightDay = i.day; count = 0; nightEnd = -9999 }
        if night.isEmpty { if i.idle < 60 && i.now - started > 8 && i.now - nightEnd > 900 && !dragging && seq.isEmpty && !petting { night = "问"; nightT = 0; lambs = [] } else { return o } }
        nightT += dt; if night == "问" { if nightT > 3.4 { night = "数"; nightT = 0; nextLamb = 0 }; var b = Item(n: "问", x: nearLeft ? AX + 130 : AX - 370, y: max(-90, lv[L].top - 96)); b.a = cl(min(nightT / 0.15, (3.4 - nightT) / 0.2)); return o + [b] }
        if nightT > nextLamb && lambs.count < 24 { lambs.append(nightT); nextLamb = nightT + mix(0.95, 0.36, cl(Double(lambs.count) / 14)) }
        var back: [Item] = [], on = 0; let F = -70.0, V = 560.0, end = 1160.0; back.append(Item(n: "栅栏", x: F - 75, y: 690 - 128, a: cl(min(nightT / 0.25, lambs.count == 24 ? (lambs[23] + 2.2 - nightT) / 0.3 : 1)), flip: nearLeft))
        for s in lambs {
            let t = nightT - s, x = -720 + V * t; if x > end { continue }; on += 1; let u = (x - (F - 118)) / 236, air = u > 0 && u < 1; if x - V * dt < F && x >= F { count += 1; if s == lambs[0] { sound("轻咩") } }
            let k = air ? "跳" : "跑\(Int(x / 95.7 * 8 + 80) % 8)"; back.append(Item(n: k, x: x - 65, y: 690 - 122 - (air ? 4 * 104 * u * (1 - u) : 0), a: cl(min((x + 720) / 60, (end - x) / 60)), flip: nearLeft))
        }
        if lambs.count == 24 && on == 0 { night = ""; nightEnd = i.now; return o }
        var out = back + o; if nightT > 1.2 && count > 0 { let d = Array(String(count)), c = nearLeft ? 2 * AX - F : F; for (k, ch) in d.enumerated() { out.append(Item(n: "数\(ch)", x: c - Double(d.count) * 27 + Double(k) * 54 - 15, y: 330, a: cl(lambs.count == 24 ? (lambs[23] + 2.6 - nightT) / 0.3 : 1))) } }
        return out
    }
}
