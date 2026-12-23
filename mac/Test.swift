// 只给自己测用。离屏出片；在屏幕外面开一个真窗口，自己点、拖、右键；量 CPU 和内存。都不出声、不抢焦点、不动真鼠标。
import AppKit
var KEEP: [Any] = []
struct Script { var next = 0.0, n = 0, seed: UInt32 = 7, shift = (0.0, 0.0)
    /// 剧本：慢打、快打、发呆、摸头、剪毛被拒、再长到够不着、噗、哈欠
    mutating func at(_ f: Int, _ p: Pet) -> Input {
        let t = Double(f) / 60; var i = Input(now: 100 + t, idle: 1); let g = [0.95, 1.2, 0.8, 1.1, 0.9, 1.3][n % 6]
        let gap = t < 3 ? 0.28 : t < 6 ? 0.075 : 0.11
        if (t > 1 && t < 6) || (t > 19 && t < 23) || (t > 26 && t < 31), t > next { i.keys = 1; n += 1; next = t + gap * g }
        if t > 12.5 && t < 15.5 { i.hasMouse = true; i.mx = 470 + 90 * sin((t - 12.5) * 3); i.my = p.lv[p.L].top + 60 }
        if f == 960 { p.askShear() }; if f == 1100 { p.typed = p.full * 0.72; p.place(false) }; if f == 1530 { p.typed = p.full * 0.97; p.place(false) }
        if t > 34 && t < 38 { i.idle = 200 }
        // 38 秒起：剪毛；拎起来甩、松手；短毛再抖一次；半夜数羊；扒窗沿；反过来剪一次
        if f == 2280 { p.typed = p.full * 0.97; p.place(false); p.askShear() }; if t > 41 && t < 43 && t > next { i.keys = 1; n += 1; next = t + 0.2 }
        let u = t - 50, mx = 470 + 0.0, my = p.lv[p.L].top + 60; if u >= 0 && u < 3.2 { i.gx = 300 * sin(u * 4.4) * min(1, u); i.gy = -120 * min(1, u * 2); i.mx = mx; i.my = my; if f == 3000 { p.lift(i) } }; if f == 3192 { shift = p.dropped() }
        if f == 3420 { p.typed = p.full * 0.35; p.place(false) }; let w = t - 58; if w >= 0 && w < 2.4 { i.gx = 260 * sin(w * 5) * min(1, w); i.gy = -100 * min(1, w * 2); i.mx = 520; i.my = my + 40; if f == 3480 { p.lift(i) } }; if f == 3624 { shift = p.dropped() }
        if t > 65 && t < 95 { i.hour = 1; i.day = 5; i.idle = 5 }; if f == 5760 { p.edge = (380, 330); p.perched = true; p.slip(1) }; if f > 5760 && p.gripDone { p.gripDone = false; shift = p.edgeOut; p.plunge() }; if f == 5900 { p.landed() }
        if f == 6060 { p.typed = p.full * 0.6; p.place(false); p.nearLeft = true; p.askShear() }; if f == 6700 { p.nearLeft = false }
        if t > 113 { i.month = 2; i.dom = 6 }; if f == 6840 { p.typed = p.full * 0.8; p.place(false) }; return i
    }
}
func draw(_ art: Art, _ l: Int, _ s: [Item], _ W: Int, _ H: Int, bg: CGColor) -> CGImage {
    let k = Double(W) / 1980, g = CGContext(data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    g.setFillColor(bg); g.fill(CGRect(x: 0, y: 0, width: W, height: H))
    for i in s { guard let p = art.pic(l, i.n) else { print("缺图", l, i.n); continue }; let r = art.rect(i, p, art.levels[l].seat), (c, a) = art.spin(i, r); g.saveGState(); g.setAlpha(i.a); g.translateBy(x: (c.x + ML) * k, y: Double(H) - (c.y + MT) * k); g.rotate(by: a); if i.flip { g.scaleBy(x: -1, y: 1) }; g.draw(p.img, in: CGRect(x: -r.width * k / 2, y: -r.height * k / 2, width: r.width * k, height: r.height * k)); g.restoreGState() }
    return g.makeImage()!
}
func write(_ c: CGImage, _ f: String) { let d = CGImageDestinationCreateWithURL(URL(fileURLWithPath: f) as CFURL, (f.hasSuffix("png") ? "public.png" : "public.jpeg") as CFString, 1, nil)!; CGImageDestinationAddImage(d, c, [kCGImageDestinationLossyCompressionQuality: 0.95] as CFDictionary); CGImageDestinationFinalize(d) }
func line(_ t: Int, _ p: Pet, _ s: [Item]) -> String { "\(t) \(p.L) " + s.map { String(format: "%@,%.2f,%.2f,%.3f,%.3f,%.2f,%.3f,%.1f,%.1f,%d", $0.n, $0.x, $0.y, $0.sx, $0.sy, $0.a, $0.r, $0.px, $0.py, $0.flip ? 1 : 0) }.joined(separator: " ") }
func seeded(_ p: Pet) { var s: UInt32 = 7; p.rnd = { s = s &* 1664525 &+ 1013904223; return Double(s) / 4294967296 } }
func runTest(_ a: [String]) -> Never {
    let art = Art(artDir)
    if a[0] == "--film" {
        let p = Pet(levels: art.levels, keys: art.keys, paws: art.paws, segs: art.segs, typed: 0); seeded(p); var sc = Script(), log = ""; p.sound = { log += "声 \($0)\n" }; art.scale = 1; let pics = a.count < 3
        for f in 0..<(60 * 118) { let s = p.step(sc.at(f, p)); log += line(f, p, s) + "\n"; if pics && f % 2 == 0 { autoreleasepool { write(draw(art, p.L, s, 1386, 714, bg: CGColor(red: 0.60, green: 0.69, blue: 0.62, alpha: 1)), String(format: "%@/f_%04d.jpg", a[1], f / 2)) } } }
        try! log.write(toFile: a[1] + "/log.txt", atomically: true, encoding: .utf8); exit(0)
    }
    if a[0] == "--pack" {                                                // 给“照说明书自己做”的那一份导图：每张 870×444，直接从 (0,0) 贴
        art.scale = 1; let W = 870, H = 444, cl0 = CGColor(red: 0, green: 0, blue: 0, alpha: 0), LV = [0, 1, 3, 5, 7, 9, 11, 13]
        func save(_ n: String, _ l: Int, _ s: [Item]) { autoreleasepool { write(draw(art, l, s, W, H, bg: cl0), a[1] + "/" + n + ".png") } }
        func wide(_ g: Double) -> Double { let v = art.levels; for i in 1..<v.count where g <= v[i].g || i == v.count - 1 { return mix(v[i - 1].w, v[i].w, cl((g - v[i - 1].g) / (v[i].g - v[i - 1].g))) }; return v[0].w }
        func near(_ k: String, _ l: Int) -> (String, Double) { let g = art.levels[l].g; let b = (0..<4).min { abs(art.segs["\(k)\($0)"]!.g - g) < abs(art.segs["\(k)\($1)"]!.g - g) }!; return ("\(k)\(b)", wide(g) / wide(art.segs["\(k)\(b)"]!.g)) }
        for (n, l) in LV.enumerated() { for s in [false, true] where !s || n < 3 {
            let v = art.levels[l], t = s ? "s" : "", sc = s ? [Item(n: "围巾", body: true)] : []
            func hands(_ d: Int) -> [Item] {                                 // d：0 都抬着，1 左手按下，2 右手按下
                (0..<2).map { h in let down = d == h + 1; if v.can { let q = Item(n: "手\(h)_3\(down ? 0 : 2)"); return q } else { return Item(n: "扑\(h)_\(down ? 0 : 1)") } }
            }
            func full(_ b: String, _ f: String, _ d: Int, _ sy: Double = 1) -> [Item] { [Item(n: "垫"), Item(n: b, body: true, sx: 1 / sy.squareRoot(), sy: sy)] + (f.isEmpty ? [] : [Item(n: f, body: true, sx: 1 / sy.squareRoot(), sy: sy)]) + sc + [Item(n: "键盘")] + (d == 0 ? [] : [Item(n: "键\(d == 1 ? 20 : 25)_2")]) + hands(d) }
            save("sit_\(n)\(t)", l, full("身", "", 0)); save("blink_\(n)\(t)", l, full("身", "脸闭", 0)); save("pet_\(n)\(t)", l, full("摸11", "", 0, 0.96))
            save("type_\(n)\(t)_0", l, full("身", v.can ? "脸低" : "脸扑", 1, 0.985)); save("type_\(n)\(t)_1", l, full("身", v.can ? "脸低" : "脸扑", 2, 0.985))
            let (m, f) = near(s ? "吊围" : "吊", l); for q in 0..<9 { let p = art.segs[m]!.piv[q]; save("hang_\(n)\(t)_\(q)", l, [Item(n: "\(m)#\(q)", x: 470 - p.0, y: 200 - p.1, sx: f, sy: f, px: p.0, py: p.1)]) }
            if n % 2 == 0 || (s && n == 2) { let (m, f) = near(s ? "抖围" : "抖", l); for q in 0..<38 { save(String(format: "shake_%d%@_%02d", n / 2, t, q), l, [Item(n: "垫"), Item(n: "\(m)#\(q)", sx: f, sy: f, px: AX, py: v.seat), Item(n: "键盘")]) } }
        } }
        for q in 0..<192 { save(String(format: "cut_%03d", q), 13, [Item(n: "剪大#\(q)")]) }
        for q in 0..<12 {                                                  // 小羊排着队跳栅栏，12 张正好循环
            var s = [Item(n: "栅栏", x: -145, y: 562)]; var x = -720 + 560 * Double(q) * 0.05
            while x < 1160 { let u = (x + 188) / 236, air = u > 0 && u < 1; s.append(Item(n: air ? "跳" : "跑\(Int(x / 95.7 * 8 + 80) % 8)", x: x - 65, y: 568 - (air ? 416 * u * (1 - u) : 0), a: cl(min((x + 720) / 60, (1160 - x) / 60)))); x += 336 }
            save(String(format: "lambs_%02d", q), 0, s)
        }
        save("ask", 0, [Item(n: "问", x: 100, y: -60)]); for d in 0..<10 { let p = art.pic(0, "数\(d)")!; autoreleasepool { let g = CGContext(data: nil, width: 38, height: 50, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; g.interpolationQuality = .high; g.draw(p.img, in: CGRect(x: 0, y: 0, width: 38, height: 50)); write(g.makeImage()!, a[1] + "/num_\(d).png") } }
        exit(0)
    }
    // 屏幕外面的真窗口：--win <设置名> <做什么> [输出]
    let cfg = UserDefaults(suiteName: a[1])!, what = a[2], app = NSApplication.shared; app.setActivationPolicy(.prohibited)
    let d = App(art, cfg, test: what); let far = NSRect(x: 20000, y: 20000, width: 1440, height: 900); d.area = far; d.cursor = { NSPoint(x: -999, y: -999) }; d.idleNow = { what == "idle" ? 30 : 1 }; app.delegate = d; KEEP = [d]
    var bad = 0; func ok(_ n: String, _ v: Bool, _ s: String = "") { print(v ? "✅" : "❌", n, s); if !v { bad += 1 } }
    func ev(_ t: NSEvent.EventType, _ p: NSPoint) -> NSEvent { let o = d.panel.frame.origin; return NSEvent.mouseEvent(with: t, location: NSPoint(x: p.x - o.x, y: p.y - o.y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: d.panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)! }
    func pt(_ x: Double, _ y: Double) -> NSPoint { let f = d.panel.frame; return NSPoint(x: f.minX + (ML + x) * d.k, y: f.minY + (CH + MB - y) * d.k) }
    func after(_ s: Double, _ f: @escaping () -> Void) { DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: f) }
    if what == "idle" || what == "type" || what == "cut" {
        var nx = 0.0; if what == "type" { d.extraKeys = { let t = ProcessInfo.processInfo.systemUptime; if t > nx { nx = t + Double.random(in: 0.07...0.18); return 1 }; return 0 } }
        func cpu() -> Double { var u = rusage(); getrusage(RUSAGE_SELF, &u); return Double(u.ru_utime.tv_sec + u.ru_stime.tv_sec) + Double(u.ru_utime.tv_usec + u.ru_stime.tv_usec) / 1e6 }
        after(what == "cut" ? 1 : 4) { if what == "cut" { d.pet.typed = d.pet.full; d.pet.place(false); d.pet.askShear() }; let c = cpu(), t = ProcessInfo.processInfo.systemUptime; after(Double(a[3])!) {
            var v = task_vm_info_data_t(), n = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / 4); _ = withUnsafeMutablePointer(to: &v) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &n) } }
            print(String(format: "%@ 第 %d 档 CPU %.2f%%（占一个核） 内存 %.0f MB，窗口显示着 %@", what, d.pet.L, (cpu() - c) / (ProcessInfo.processInfo.systemUptime - t) * 100, Double(v.phys_footprint) / 1048576, "\(d.panel.isVisible)")); exit(0) } }
        app.run()
    }
    if what == "one" {
        var step = 0
        after(1) {
            ok("窗口真的开着，在屏幕外面", d.panel.isVisible && !NSScreen.screens.contains { $0.frame.intersects(d.panel.frame) }, "\(d.panel.frame)"); ok("没抢焦点", !app.isActive && !d.panel.isKeyWindow)
            let front = NSWorkspace.shared.frontmostApplication?.processIdentifier; ok("最前面的还是别的程序", front != getpid())
            func hits(_ p: NSPoint) -> Bool { d.cursor = { p }; d.tick(); return NSWindow.windowNumber(at: p, belowWindowWithWindowNumber: 0) == d.panel.windowNumber }
            let b = pt(470, 420), e = pt(60, 100), s = pt(700, 690), pass = { d.panel.ignoresMouseEvents }
            let h1 = hits(b), p1 = pass(), h2 = hits(e), p2 = pass(); _ = hits(s); let p3 = pass()
            ok("羊身上点得到", !p1, "系统说这一点归羊：\(h1)"); ok("空白处点得穿", p2, "系统说归羊：\(h2)"); ok("影子上点得穿", p3)
            d.cursor = { b }; d.tick(); let o = d.panel.frame.origin; d.panel.sendEvent(ev(.leftMouseDown, b))
            for i in 1...10 { d.panel.sendEvent(ev(.leftMouseDragged, NSPoint(x: b.x - Double(i) * 30, y: b.y + Double(i) * 20))); d.tick() }
            let q = d.panel.frame.origin; ok("拖得动", abs(q.x - o.x + 300) < 1 && abs(q.y - o.y - 200) < 1, "动了 \(q.x - o.x), \(q.y - o.y)"); ok("拎起来了：吊着，垫子键盘都收起", d.pet.act == "吊" && d.items.count == 1 && d.items[0].n.hasPrefix("吊"))
            d.panel.sendEvent(ev(.leftMouseUp, NSPoint(x: b.x - 300, y: b.y + 200))); d.cursor = { NSPoint(x: -999, y: -999) }; let q2 = d.foot; ok("松手，往垫子上掉", d.pet.act == "落"); RunLoop.main.run(until: Date().addingTimeInterval(1.0)); ok("落稳了，待在松手的地方", d.pet.act != "落" && hypot(d.foot.x - q2.x, d.foot.y - q2.y) < 1 && d.items.contains { $0.n == "垫" })
            RunLoop.main.run(until: Date().addingTimeInterval(2.2)); let bb = pt(470, 420)
            let m = d.view.menu(for: ev(.rightMouseDown, bb))!; ok("右键菜单", m.items.map { $0.title } == ["大一点", "小一点", "不出声", "", "剪毛", "睡觉去"], m.items.map { $0.title }.joined(separator: " "))
            func click(_ t: String) { let m = d.view.menu(for: ev(.rightMouseDown, bb))!; m.performActionForItem(at: m.indexOfItem(withTitle: t)) }
            let foot = pt(AX, 640), w = d.panel.frame.width; click("大一点"); let f2 = pt(AX, 640); ok("大一点，脚下不动", d.panel.frame.width > w && hypot(foot.x - f2.x, foot.y - f2.y) < 1.5); click("小一点"); ok("小一点，回到原来大小", d.panel.frame.width == w)
            click("不出声"); ok("不出声，打上勾", d.mute && d.menu().items[2].state == .on); click("剪毛")
            after(0.6) { ok("点剪毛：抱着毛摇头，说过几天", d.items.contains { $0.n.hasPrefix("不") } && d.items.contains { $0.n == "话" }); let im = draw(art, d.pet.L, d.items, 1386, 707, bg: CGColor(red: 0.6, green: 0.69, blue: 0.62, alpha: 1)); write(im, a[3] + "/剪毛.png")
                after(3) { let t0 = d.pet.typed, l0 = d.pet.L; d.extraKeys = { step += 1; return step <= 400 ? 1 : 0 }
                    after(12) { ok("敲 400 下，毛长了", d.pet.typed == t0 + 400 && d.pet.L > l0, "从第 \(l0) 档到第 \(d.pet.L) 档"); let h = pt(470, d.pet.lv[d.pet.L].top + 60); var j = 0.0; d.cursor = { j += 1; return NSPoint(x: h.x + sin(j / 6) * 14, y: h.y) }
                        after(1.4) { ok("摸头：毛陷下去", d.items.contains { $0.n.hasPrefix("摸") }); d.cursor = { NSPoint(x: -999, y: -999) }
                            d.view.layer!.layoutIfNeeded(); let r = CGContext(data: nil, width: Int((ML + CW + MR) * d.k * 2), height: Int((MT + CH + MB) * d.k * 2), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; r.scaleBy(x: 2, y: 2); d.view.layer!.render(in: r); write(r.makeImage()!, a[3] + "/真窗口.png")
                            click("睡觉去"); print("记下 \(d.pet.typed) \(d.panel.frame.origin.x) \(d.panel.frame.origin.y) 不对的有 \(bad)"); fflush(stdout) } } } }
        }
        after(40) { print("❌ 没有自己退出"); exit(1) }; app.run(); exit(0)
    }
    if what == "new" {
        // 假窗口：测试里自己摆一个，不碰真的
        var win: App.Win? = App.Win(id: 7, x: 20300, y: 20500, w: 600, h: 300); d.allWins = { win.map { [$0] } ?? [] }; d.oneWin = { _ in win }; var t0 = 0.0
        func wait(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
        func carry(_ x: Double, _ y: Double) { let b = pt(470, d.pet.lv[d.pet.L].top + 40), h = d.hoof; d.panel.sendEvent(ev(.leftMouseDown, b)); let to = NSPoint(x: b.x + x - h.x, y: b.y + y - h.y); for i in 1...12 { d.panel.sendEvent(ev(.leftMouseDragged, NSPoint(x: b.x + (to.x - b.x) * Double(i) / 12, y: b.y + (to.y - b.y) * Double(i) / 12))); d.tick() }; wait(0.5); if ProcessInfo.processInfo.environment["DBG"] != nil { print("搬", b, to, d.hoof, d.pet.act, d.moved, d.from as Any, d.pet.canLift) }; d.panel.sendEvent(ev(.leftMouseUp, to)); if ProcessInfo.processInfo.environment["DBG"] != nil { print("放", d.hoof, d.perch as Any, d.pet.act) } }
        after(1) {
            d.pet.typed = d.pet.full; d.pet.place(false); d.menu().performActionForItem(at: 4); ok("点剪毛，真的剪", d.pet.act == "剪" && d.pet.typed == 0); d.extraKeys = { 1 }; wait(0.3); d.extraKeys = { 0 }; t0 = d.pet.typed; ok("剪的时候敲的字算新长的毛", t0 > 0, "\(t0) 下"); wait(4); ok("剪到一半还在演", d.pet.act == "剪"); wait(6.2); ok("剪完：短毛、戴着围巾", d.pet.act == "" && d.pet.L == 0 && d.pet.scarf && d.items.contains { $0.n == "围巾" }); d.save(); ok("记住了", cfg.bool(forKey: "scarf") && cfg.double(forKey: "typed") == d.pet.typed)
            d.menu().performActionForItem(at: 4); wait(0.3); ok("毛还短，再点就摇头", d.items.contains { $0.n == "话" }); wait(3)
            carry(20600, 20500); wait(1.2); ok("放到窗口顶上，坐住了", d.perch != nil && abs(d.hoof.y - 20500) < 2, "脚底 \(d.hoof.y)"); let x0 = d.hoof.x
            for _ in 0..<20 { win!.x -= 6; win!.y += 2; wait(0.03) }; wait(0.3); ok("慢慢拖窗口，跟着走", abs(d.hoof.x - x0 + 120) < 2 && abs(d.hoof.y - 20540) < 2, "走了 \(d.hoof.x - x0)"); wait(1.5)
            win!.x -= 330; wait(0.35); ok("猛地一抽，扒住窗沿", d.pet.act == "扒", d.pet.act); wait(3.4); ok("撑不住，掉到底下的垫子上", d.perch == nil && abs(Double(d.foot.y) - d.floorY) < 2 && d.items.contains { $0.n == "垫" }, "离底 \(Double(d.foot.y) - d.floorY)"); wait(2.5)
            win = App.Win(id: 8, x: 20300, y: 20500, w: 600, h: 300); carry(20500, 20500); wait(1); let on = d.perch != nil; win = nil; wait(0.35); let mid = d.pet.act; wait(1.2); ok("窗口一关，脚下一空，掉下去", on && mid == "坠" && d.falling == nil && abs(Double(d.foot.y) - d.floorY) < 2, mid); wait(2.5)
            win = App.Win(id: 9, x: 20300, y: 20500, w: 600, h: 300); carry(20925, 20500); wait(0.3); ok("扔偏了，直接扒住", d.pet.act == "扒"); wait(3)
            ok("没抢焦点", !app.isActive && !d.panel.isKeyWindow); print("不对的有 \(bad)"); exit(bad == 0 ? 0 : 1)
        }
        after(60) { print("❌ 太久"); exit(1) }; app.run()
    }
    if what == "fix" {
        // 两个修过的毛病：掉下来抖毛时整只不见；拎起来时超出窗口的那截被切掉
        var win: App.Win? = nil; d.allWins = { win.map { [$0] } ?? [] }; d.oneWin = { _ in win }
        func wait(_ s: Double) { RunLoop.main.run(until: Date().addingTimeInterval(s)) }
        // 把窗口里真正画出来的东西拍下来，看贴着四条边有没有东西。有，就是被切掉了
        func shot() -> CGContext { let w = Int(d.panel.frame.width), h = Int(d.panel.frame.height), c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; d.view.layer!.layoutIfNeeded(); d.view.layer!.render(in: c); return c }
        func cutAt() -> String {
            let c = shot(), w = c.width, h = c.height, b = c.data!.assumingMemoryBound(to: UInt8.self); func a(_ x: Int, _ y: Int) -> Bool { b[(y * w + x) * 4 + 3] > 60 }
            var o = ""; if (0..<w).contains(where: { a($0, 0) }) { o += "上" }; if (0..<w).contains(where: { a($0, h - 1) }) { o += "下" }; if (0..<h).contains(where: { a(0, $0) }) { o += "左" }; if (0..<h).contains(where: { a(w - 1, $0) }) { o += "右" }; return o
        }
        after(1) {
            // 毛最长时，歇着、慢打、快打，爪子都不能抬到眼睛上（第 3 张起就碰到眼睛了）
            let e = Pet(levels: art.levels, keys: art.keys, paws: art.paws, segs: art.segs, typed: 1e9); seeded(e); var high = 0, taps = Set<String>()
            for f in 0..<1200 { var i = Input(now: 100 + Double(f) / 60, idle: 1); if f > 120 && f % (f < 600 ? 17 : 6) == 0 { i.keys = 1 }; for q in e.step(i) where q.n.hasPrefix("扑") { high = max(high, Int(String(q.n.last!))!); taps.insert(q.n) } }
            ok("毛最长，爪子不遮眼睛，两只都还在敲", high <= 2 && taps.contains("扑0_0") && taps.contains("扑1_0"), "最高第 \(high) 张")
            for (full, n) in [(0.15, "短毛"), (1.0, "大毛球")] {
                d.pet.typed = d.pet.full * full; d.pet.place(false); wait(0.5); let v = d.pet.lv[d.pet.L]
                for (gx, gy, m) in [(470.0, v.seat, "抓肚子底下"), (470 + v.w * 0.42, v.head, "抓最右边"), (470 - v.w * 0.42, v.head, "抓最左边"), (470.0, v.top + 40, "抓头顶")] {
                    let p = pt(gx, gy); var bad = "", t = 0.0; d.panel.sendEvent(ev(.leftMouseDown, p))
                    for i in 1...60 { t = Double(i) / 60; d.panel.sendEvent(ev(.leftMouseDragged, NSPoint(x: p.x + 160 * sin(t * 14), y: p.y + 150 * min(1, t * 3)))); wait(0.016); if i % 3 == 0 && bad.isEmpty { bad = cutAt() } }
                    if m == "抓肚子底下" && a.count > 3 { write(shot().makeImage()!, a[3] + "/拎起来_\(n).png") }
                    ok("拎起来甩，整只都在：\(n)，\(m)", bad.isEmpty && d.pet.act == "吊", bad.isEmpty ? "" : "被切掉：\(bad)边"); d.panel.sendEvent(ev(.leftMouseUp, NSPoint(x: p.x + 160 * sin(14), y: p.y + 150))); wait(3)
                }
            }
            for (r, n) in [(0.1, "看左"), (0.4, "看右")] {
                d.pet.typed = d.pet.full * 0.2; d.pet.place(false); d.pet.rnd = { r }; for _ in 0..<1500 where !d.items.contains(where: { $0.n == n }) { wait(0.016) }          // 等到她正在东张西望
                win = App.Win(id: 7, x: 20300, y: 20500, w: 600, h: 300); d.panel.setFrameOrigin(NSPoint(x: d.panel.frame.minX, y: d.panel.frame.minY + 300)); d.perch = win; d.pet.perched = true; win = nil
                var shook = 0, gone = 0; for _ in 0..<260 { wait(0.016); if d.pet.act == "抖" { shook += 1; if !d.items.contains(where: { $0.body || $0.n.hasPrefix("抖") }) { gone += 1; if gone == 1 && a.count > 3 { write(shot().makeImage()!, a[3] + "/不见了_\(n).png") } } } }
                ok("掉下来抖毛，羊一直在：正要\(n)", shook > 30 && gone == 0, "抖了 \(shook) 格，不见 \(gone) 格")
            }
            ok("没抢焦点", !app.isActive && !d.panel.isKeyWindow); print("不对的有 \(bad)"); exit(bad == 0 ? 0 : 1)
        }
        after(110) { print("❌ 太久"); exit(1) }; app.run()
    }
    after(1) { print("重开 \(d.pet.typed) \(d.panel.frame.origin.x) \(d.panel.frame.origin.y) 第 \(d.pet.L) 档 不出声 \(d.mute)"); exit(0) }; app.run(); exit(0)
}
