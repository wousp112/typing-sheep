// 桌面小羊（Mac）的窗口。只读系统的“一共敲了几下”，不知道敲的是什么；不装钩子，不要键盘权限，不联网。
import AppKit

// MARK: - 图：清单在 parts.txt，先按屏幕大小缩好存着，之后只贴
let ML = 780.0, MR = 460.0, MT = 170.0, MB = 600.0                         // 画布四周多留的地方：毛堆、小羊、甩起来的身子要用
struct Part { let file: String, r: CGRect, x: Double, y: Double, s: Double }     // 文件是 .bin 时：r 的 x y 是从第几个字节、多少字节
struct Pic { let img: CGImage, x, y, w, h: Double }                      // x y w h 是画布上的位置和大小
final class Art {
    let dir: URL; private(set) var levels: [Level] = [], keys: [Key] = [], paws: [String: (Double, Double)] = [:], segs: [String: Seg] = [:]
    private var parts: [String: Part] = [:], cache: [String: Pic] = [:], sheet: (String, CGImage)? = nil, last: [(String, Pic)] = [], bins: [String: Data] = [:], lv = -9; var scale = 0.68 { didSet { if scale != oldValue { cache = [:]; last = [] } } }
    init(_ d: URL) {
        dir = d; func rows(_ f: String) -> [[Substring]] { try! String(contentsOf: d.appendingPathComponent(f), encoding: .utf8).split(separator: "\n").map { $0.split(separator: " ") } }
        for p in rows("parts.txt") { let n = p[3...].map { Double($0)! }, k = "\(p[0]) \(p[1])"; parts[k] = Part(file: String(p[2]), r: CGRect(x: n[0], y: n[1], width: n[2], height: n[3]), x: n[4], y: n[5], s: 1); if n.count > 7 { paws[k] = (n[6], n[7]) } }
        for p in rows("clips.txt") {                                       // 段 名字 一秒几格 缩放 毛量 [窗角]；格 名字 第几格 从哪个字节 多少字节 x y 宽 高 [抓点]
            let n = p[2...].map { Double($0)! }, k = String(p[1])
            if p[0] == "段" { segs[k] = Seg(fps: n[0], g: n[2], ax: n.count > 4 ? n[3] : 0, ay: n.count > 4 ? n[4] : 0); parts[k] = Part(file: "", r: .zero, x: 0, y: 0, s: n[1]) }
            else { parts["-1 \(k)#\(Int(n[0]))"] = Part(file: "clips.bin", r: CGRect(x: n[1], y: n[2], width: n[5], height: n[6]), x: n[3], y: n[4], s: parts[k]!.s); segs[k]!.n += 1; if n.count > 8 { segs[k]!.piv.append((n[7], n[8])) } }
        }
        keys = rows("keys.txt").map { Key(x: Double($0[0])!, z: Double($0[1])!, w: Double($0[2])!, row: Int($0[3])!, mod: $0[4] == "1") }
        levels = rows("levels.txt").map { r in let n = r.map { Double($0)! }, b = parts["\(r[0]) 身"]!
            let re = Array(n[17...]); return Level(g: n[1], cov: n[2], ox: n[3], oy: n[4], dx: n[5], zy: n[8], hy: n[10], head: n[12], mouth: n[14], seat: n[16], reach: re, w: Double(b.r.width), top: b.y, can: re.max()! > 0, near: re.max()!) }
    }
    private func load(_ f: String) -> CGImage {
        if let s = sheet, s.0 == f { return s.1 }
        let s = CGImageSourceCreateWithURL(dir.appendingPathComponent(f) as CFURL, nil)!, c = CGImageSourceCreateImageAtIndex(s, 0, [kCGImageSourceShouldCacheImmediately: f.hasSuffix("件.png")] as CFDictionary)!
        if f.hasSuffix("件.png") { sheet = (f, c) }; return c
    }
    /// 一张 JPEG，上半是颜色，下半是透明：拼回一张带透明的图
    private func unpack(_ p: Part) -> CGImage? {
        if bins[p.file] == nil { bins[p.file] = try? Data(contentsOf: dir.appendingPathComponent(p.file), options: .alwaysMapped) }
        let a = Int(p.r.minX), d = bins[p.file]!.subdata(in: a..<(a + Int(p.r.minY))); guard let s = CGImageSourceCreateWithData(d as CFData, nil), let j = CGImageSourceCreateImageAtIndex(s, 0, nil) else { return nil }
        let w = j.width, h = j.height / 2, info = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue, sp = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let g = CGContext(data: nil, width: w, height: h * 2, bitsPerComponent: 8, bytesPerRow: w * 4, space: sp, bitmapInfo: info), let o = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: sp, bitmapInfo: info) else { return nil }
        g.interpolationQuality = .none; g.draw(j, in: CGRect(x: 0, y: 0, width: w, height: h * 2)); let q = g.data!.assumingMemoryBound(to: UInt8.self), t = o.data!.assumingMemoryBound(to: UInt8.self), H = w * h * 4
        for i in stride(from: 0, to: H, by: 4) { let v = max(0, min(255, (Int(q[H + i + 1]) - 8) * 255 / 239)); if v > 0 { t[i] = UInt8(Int(q[i]) * v / 255); t[i + 1] = UInt8(Int(q[i + 1]) * v / 255); t[i + 2] = UInt8(Int(q[i + 2]) * v / 255); t[i + 3] = UInt8(v) } }
        return o.makeImage()
    }
    func pic(_ l: Int, _ n: String) -> Pic? {
        if n.contains("#") {                                               // 录好的一格：只留最近两格
            if let c = last.first(where: { $0.0 == n }) { return c.1 }; guard let p = parts["-1 \(n)"], let c = unpack(p) else { return nil }
            let r = Pic(img: c, x: p.x, y: p.y, w: Double(c.width) / p.s, h: Double(c.height) / p.s); last.append((n, r)); if last.count > 2 { last.removeFirst() }; return r
        }
        if l != lv { lv = l; cache = [:]; sheet = nil }                  // 换一档毛，旧的全扔掉
        if let c = cache[n] { return c }
        guard let p = parts["\(l) \(n)"] ?? parts["-1 \(n)"], let src = p.file.hasSuffix(".bin") ? unpack(p) : load(p.file).cropping(to: p.r) else { return nil }
        // 对齐到屏幕像素再缩，贴的时候就不用再缩放
        let k = scale, x0 = (p.x * k).rounded(.down), y0 = (p.y * k).rounded(.down), x1 = ((p.x + p.r.width) * k).rounded(.up), y1 = ((p.y + p.r.height) * k).rounded(.up), w = max(1, Int(x1 - x0)), h = max(1, Int(y1 - y0))
        let g = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        g.interpolationQuality = .high; g.draw(src, in: CGRect(x: p.x * k - x0, y: Double(h) - (p.y * k - y0) - p.r.height * k, width: p.r.width * k, height: p.r.height * k))
        let c = Pic(img: g.makeImage()!, x: x0 / k, y: y0 / k, w: Double(w) / k, h: Double(h) / k); cache[n] = c; return c
    }
    /// 这一块贴在画布哪里（y 向下）
    /// 没转之前占哪一块；转的话绕 spin 那一点
    func rect(_ i: Item, _ p: Pic, _ seat: Double) -> CGRect { let u = i.body ? AX : i.px, v = i.body ? seat : i.py; return CGRect(x: u + (p.x - u) * i.sx + i.x, y: v + (p.y - v) * i.sy + i.y, width: p.w * i.sx, height: p.h * i.sy) }
    /// 转完、翻完以后：中心在哪，逆时针转了多少
    func spin(_ i: Item, _ r: CGRect) -> (CGPoint, Double) {
        let u = i.px + (i.body ? 0 : i.x), v = i.py + (i.body ? 0 : i.y), dx = r.midX - u, dy = r.midY - v, c = cos(i.r), s = sin(i.r), x = i.r == 0 ? r.midX : u + dx * c + dy * s, y = i.r == 0 ? r.midY : v - dx * s + dy * c
        return i.flip ? (CGPoint(x: 2 * AX - x, y: y), -i.r) : (CGPoint(x: x, y: y), i.r)
    }
    /// 这一点上有没有羊。影子和飘着的毛絮不算
    func solid(_ l: Int, _ s: [Item], _ x: Double, _ y: Double) -> Bool {
        for i in s where i.body || i.n == "垫" || i.n == "键盘" || i.n.contains("#") { let x = i.flip ? 2 * AX - x : x
            guard let c = pic(l, i.n) else { continue }; let r = rect(i, c, levels[l].seat); if !r.contains(CGPoint(x: x, y: y)) { continue }
            let u = (x - r.minX) / r.width * Double(c.img.width), v = (y - r.minY) / r.height * Double(c.img.height); var px: [UInt8] = [0, 0, 0, 0]
            px.withUnsafeMutableBytes { b in CGContext(data: b.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(c.img, in: CGRect(x: -floor(u), y: floor(v) - Double(c.img.height) + 1, width: Double(c.img.width), height: Double(c.img.height))) }
            if px[3] > 150 { return true }
        }
        return false
    }
}

// MARK: - 窗口
final class Stage: NSView {
    unowned var app: App; init(_ a: App, _ r: NSRect) { app = a; super.init(frame: r); layer = CALayer(); wantsLayer = true }
    required init?(coder: NSCoder) { fatalError() }
    override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true }
    private func at(_ e: NSEvent) -> NSPoint { let o = window!.frame.origin, p = e.locationInWindow; return NSPoint(x: o.x + p.x, y: o.y + p.y) }
    override func mouseDown(with e: NSEvent) { app.grab(at(e)) }
    override func mouseDragged(with e: NSEvent) { app.drag(at(e)) }
    override func mouseUp(with e: NSEvent) { app.drop() }
    override func menu(for e: NSEvent) -> NSMenu? { app.menu() }
}
final class App: NSObject, NSApplicationDelegate {
    let art: Art, pet: Pet, cfg: UserDefaults, test: String?
    var panel: NSPanel!, view: Stage!, layers: [CALayer] = [], shown: [String] = [], items: [Item] = [], timer: Timer?, interval = 0.0
    var keys0: UInt32 = 0, from: (NSPoint, NSPoint)? = nil, moved = false, sounds: [String: NSSound] = [:], asleep = false, quitting = false, saved = 0.0, savedAt = 0.0
    var cursor: () -> NSPoint = { NSEvent.mouseLocation }, extraKeys: () -> Int = { 0 }, idleNow: () -> Double = { min(CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown), CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .mouseMoved)) }
    var lastTick = 0.0, hand = NSPoint.zero
    var clock: () -> (Int, Int, Int, Int) = { let c = Calendar.current.dateComponents([.hour, .month, .day], from: Date()); return (c.hour!, c.month! * 31 + c.day!, c.month!, c.day!) }
    static let sizes: [Double] = [0.22, 0.28, 0.34, 0.42, 0.52]
    var size: Int { get { cfg.object(forKey: "size") as? Int ?? 2 } set { cfg.set(newValue, forKey: "size") } }
    var mute: Bool { get { cfg.bool(forKey: "mute") } set { cfg.set(newValue, forKey: "mute") } }
    var k: Double { App.sizes[max(0, min(4, size))] }
    var area: NSRect? = nil                                                  // 测试时假装屏幕在别处
    init(_ a: Art, _ c: UserDefaults, test: String?) {
        art = a; cfg = c; self.test = test; pet = Pet(levels: a.levels, keys: a.keys, paws: a.paws, segs: a.segs, typed: c.double(forKey: "typed")); pet.scarf = c.bool(forKey: "scarf"); if let f = c.object(forKey: "full") as? Double, f > 0 { pet.full = f }; super.init()
    }
    func applicationDidFinishLaunching(_ n: Notification) {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: (ML + CW + MR) * k, height: (MT + CH + MB) * k), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false; panel.level = .floating; panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]; panel.ignoresMouseEvents = true; panel.isReleasedWhenClosed = false
        view = Stage(self, NSRect(x: 0, y: 0, width: (ML + CW + MR) * k, height: (MT + CH + MB) * k)); panel.contentView = view
        for (n, f) in [("咩", "baa"), ("轻咩", "baa_soft"), ("噗", "puff"), ("剪毛", "shear")] { let s = NSSound(contentsOf: art.dir.appendingPathComponent(f + ".wav"), byReference: true); s?.volume = 0.5; sounds[n] = s }
        pet.sound = { [unowned self] n in if !mute && test == nil { sounds[n]?.stop(); sounds[n]?.play() } }
        saved = pet.typed; keys0 = count(); place(); panel.orderFrontRegardless()
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [unowned self] _ in asleep = true; pace(2) }
        nc.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [unowned self] _ in asleep = false; keys0 = count(); pace(0.1) }
        nc.addObserver(forName: NSWorkspace.willPowerOffNotification, object: nil, queue: .main) { [unowned self] _ in save() }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [unowned self] _ in place() }
        pace(1.0 / 30)
    }
    func applicationWillTerminate(_ n: Notification) { save() }
    func count() -> UInt32 { CGEventSource.counterForEventType(.combinedSessionState, eventType: .keyDown) }     // 只有一个总数
    func pace(_ s: Double) {
        if abs(s - interval) < 1e-4 { return }; interval = s; timer?.invalidate()
        let t = Timer(timeInterval: s, repeats: true) { [unowned self] _ in tick() }; t.tolerance = s * 0.12; RunLoop.main.add(t, forMode: .common); timer = t
    }
    // 位置存的是坐垫正中那一点，改大小也不会跑
    func place() {
        let v = area ?? NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900); var f = NSPoint(x: v.maxX - 190, y: v.minY + 46)
        if cfg.object(forKey: "x") != nil { f = NSPoint(x: cfg.double(forKey: "x"), y: cfg.double(forKey: "y")) }
        let s = area ?? NSScreen.screens.first { $0.frame.insetBy(dx: -40, dy: -40).contains(f) }?.visibleFrame ?? v
        f.x = max(s.minX + 60, min(s.maxX - 60, f.x)); f.y = max(s.minY + 20, min(s.maxY - 100, f.y))
        panel.setFrame(NSRect(origin: spot(f), size: NSSize(width: (ML + CW + MR) * k, height: (MT + CH + MB) * k)), display: false); perch = nil; pet.perched = false; falling = nil
        view.frame = NSRect(x: 0, y: 0, width: (ML + CW + MR) * k, height: (MT + CH + MB) * k); art.scale = k * Double(panel.screen?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2); shown = Array(repeating: "", count: layers.count)
    }
    func save() { cfg.set(pet.typed, forKey: "typed"); cfg.set(pet.scarf, forKey: "scarf"); saved = pet.typed }
    func spot(_ f: NSPoint) -> NSPoint { NSPoint(x: (f.x - (ML + AX) * k).rounded(), y: (f.y - (CH + MB - 640) * k).rounded()) }                  // 坐垫正中在 f，窗口该放哪
    var foot: NSPoint { let f = panel.frame; return NSPoint(x: Double(f.minX) + (ML + AX) * k, y: Double(f.minY) + (CH + MB - 640) * k) }
    func keepSpot() { let f = foot; cfg.set(Double(f.x), forKey: "x"); cfg.set(perch != nil || falling != nil ? floorY : Double(f.y), forKey: "y"); save() }
    var floorY: Double { Double((area ?? panel.screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)).minY) + 46 }

    // MARK: 窗口就是地形。只问每个窗口在哪、多大；不读标题，不读内容，不用录屏权限
    struct Win { var id = 0, x = 0.0, y = 0.0, w = 0.0, h = 0.0; var r: Double { x + w } }                    // y 是顶边，从屏幕底往上数
    var perch: Win? = nil, perchAt = 0.0, fastTill = 0.0, falling: Double? = nil
    static func parse(_ l: [[String: Any]]) -> [Win] {
        let H = Double(NSScreen.screens.first?.frame.height ?? 900), me = Int(getpid())
        return l.compactMap { d in
            guard (d[kCGWindowLayer as String] as? Int) == 0, (d[kCGWindowOwnerPID as String] as? Int) != me, (d[kCGWindowAlpha as String] as? Double ?? 1) > 0.1, d[kCGWindowIsOnscreen as String] as? Bool ?? false, let b = d[kCGWindowBounds as String] as? [String: Double], let w = b["Width"], let h = b["Height"], w > 200, h > 120 else { return nil }
            return Win(id: d[kCGWindowNumber as String] as? Int ?? 0, x: b["X"]!, y: H - b["Y"]!, w: w, h: h)
        }
    }
    var allWins: () -> [Win] = { App.parse(CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []) }
    var oneWin: (Int) -> Win? = { id in App.parse(CGWindowListCopyWindowInfo(.optionIncludingWindow, CGWindowID(id)) as? [[String: Any]] ?? []).first }
    /// 羊脚底（毛最底下）在屏幕哪里
    var hoof: NSPoint { let f = foot; return NSPoint(x: f.x, y: f.y - (art.levels[pet.L].seat + 34 - 640) * k) }
    /// 松手的地方正好在某个窗口顶上：坐上去；在窗角外面一点点：扒住
    func findPerch() {
        // 松手那一刻，脚比落稳以后高 110 k。脚下 90 点以内有窗口顶，就落上去
        let p = hoof, top = Double((area ?? panel.screen?.visibleFrame ?? .zero).maxY), ws = allWins()
        for (i, w) in ws.enumerated() where w.y - p.y > 110 * k - 90 && w.y - p.y < 110 * k + 40 && p.x > w.x - 46 && p.x < w.r + 46 && w.y < top - 260 * k {
            let qx = min(w.r - 4, max(w.x + 4, p.x)); if ws[..<i].contains(where: { qx > $0.x && qx < $0.r && w.y - 6 < $0.y && w.y - 6 > $0.y - $0.h }) { continue }      // 那一段被前面的窗口挡住了
            perch = w; perchAt = 0; panel.setFrameOrigin(NSPoint(x: panel.frame.minX, y: panel.frame.minY + (w.y - p.y))); pet.shiftFall((w.y - p.y) / k); pet.perched = true; return
        }
    }
    func watchPerch(_ now: Double) {
        if pet.act == "扒", let w = perch { edge(w); if pet.gripDone { pet.gripDone = false; let s = pet.edgeOut; panel.setFrameOrigin(NSPoint(x: panel.frame.minX + s.0 * k, y: panel.frame.minY - s.1 * k)); drop0() }; if now - perchAt > 0.1 { perchAt = now; if oneWin(w.id) == nil { drop0() } }; return }
        guard let w = perch, pet.act.isEmpty || pet.act == "抖" || pet.act == "剪" || pet.act == "后", now - perchAt > (now < fastTill ? 0.012 : 0.05) else { return }
        let dt = now - perchAt; perchAt = now; guard let n = oneWin(w.id) else { drop0(); return }
        let dx = n.x - w.x, dy = n.y - w.y; if dx != 0 || dy != 0 { fastTill = now + 0.4 }; perch = n
        let slow = abs(dx) / max(dt, 0.016) < 1500; panel.setFrameOrigin(NSPoint(x: panel.frame.minX + (slow ? dx : 0), y: panel.frame.minY + dy))                       // 慢慢拖，跟着走；猛地一抽，留在原地
        let x = hoof.x; if x > n.r || x < n.x { pet.act == "剪" ? drop0() : hang(n, x > n.r ? 1 : -1) }
    }
    func edge(_ w: Win) { let f = panel.frame, x = pet.gripSide > 0 ? w.r : w.x; pet.edge = ((x - Double(f.minX)) / k - ML, CH + MB - (w.y - Double(f.minY)) / k) }
    func hang(_ w: Win, _ s: Int) { let far = s > 0 ? hoof.x - w.r : w.x - hoof.x; if far > 130 { drop0(); return }; pet.slip(s); edge(w) }
    func drop0() { perch = nil; pet.perched = false; pet.plunge(); falling = 0 }
    func fall(_ dt: Double) {
        guard let v = falling else { return }; let v1 = v + 2340 * k * dt, y = Double(foot.y) - v1 * dt
        if y <= floorY { falling = nil; panel.setFrameOrigin(NSPoint(x: panel.frame.minX, y: spot(NSPoint(x: 0, y: floorY)).y)); pet.landed(); keepSpot() } else { falling = v1; panel.setFrameOrigin(NSPoint(x: panel.frame.minX, y: panel.frame.minY - v1 * dt)) }
    }

    func tick() {
        if asleep { return }
        let c = count(); var n = Int(c &- keys0); keys0 = c; if n < 0 || n > 60 { n = 0 }; if test != nil { n = extraKeys() }
        let now = ProcessInfo.processInfo.systemUptime, idle = idleNow(), m = moved ? hand : cursor(), f = panel.frame, inside = f.contains(m), x = (m.x - f.minX) / k - ML, y = CH + MB - (m.y - f.minY) / k, c4 = clock(); let dt = min(0.05, max(0.001, now - lastTick)); lastTick = now
        pet.nearLeft = Double(foot.x) - 640 * k < Double((area ?? panel.screen?.frame ?? .zero).minX)
        watchPerch(now); fall(dt)
        items = pet.step(Input(now: now, keys: n, mx: x, my: y, hasMouse: inside, down: test == nil && NSEvent.pressedMouseButtons != 0, idle: idle, gx: hand.x / k, gy: -hand.y / k, hour: c4.0, day: c4.1, month: c4.2, dom: c4.3)); show()
        if from == nil { let pass = !(inside && art.solid(pet.L, items, x, y)); if panel.ignoresMouseEvents != pass { panel.ignoresMouseEvents = pass } }      // 空白处点得穿
        if pet.typed != saved && now - savedAt > 15 { savedAt = now; save() }
        if pet.byeDone && !quitting { quitting = true; NSAnimationContext.runAnimationGroup({ $0.duration = 0.5; panel.animator().alphaValue = 0 }) { NSApp.terminate(nil) } }
        pace(pet.fast == 2 ? 1.0 / 60 : pet.fast == 1 || inside ? 1.0 / 30 : idle < 5 ? 1.0 / 20 : 1.0 / 8)
    }
    func show() {
        CATransaction.begin(); CATransaction.setDisableActions(true); let seat = art.levels[pet.L].seat
        while layers.count < items.count { let l = CALayer(); l.magnificationFilter = .linear; l.minificationFilter = .linear; view.layer!.addSublayer(l); layers.append(l); shown.append("") }
        for (i, l) in layers.enumerated() {
            if i >= items.count { if !l.isHidden { l.isHidden = true; l.contents = nil; shown[i] = "" }; continue }
            let it = items[i], key = "\(pet.L)|\(it.n)|\(it.x)|\(it.y)|\(it.sx)|\(it.sy)|\(it.a)|\(it.r)|\(it.px)|\(it.py)|\(it.flip)"; if shown[i] == key { continue }                    // 没变的那一层不碰
            let same = shown[i].hasPrefix("\(pet.L)|\(it.n)|"); shown[i] = key; guard let p = art.pic(pet.L, it.n) else { l.isHidden = true; continue }
            l.isHidden = false; l.opacity = Float(it.a); if !same { l.contents = p.img }; let q = art.rect(it, p, seat), (c, r) = art.spin(it, q)
            l.transform = r == 0 && !it.flip ? CATransform3DIdentity : CATransform3DScale(CATransform3DMakeRotation(r, 0, 0, 1), it.flip ? -1 : 1, 1, 1)
            l.bounds = CGRect(x: 0, y: 0, width: q.width * k, height: q.height * k); l.position = CGPoint(x: (c.x + ML) * k, y: (CH + MB - c.y) * k)
        }
        CATransaction.commit()
    }
    func grab(_ p: NSPoint) { from = (p, panel.frame.origin); moved = false; hand = p }
    func drag(_ m: NSPoint) {
        guard let (a, o) = from else { return }; hand = m; if !moved && hypot(m.x - a.x, m.y - a.y) < 4 { return }
        if !moved { if !pet.canLift { return }; moved = true; perch = nil; falling = nil; let f = panel.frame; pet.lift(Input(mx: (a.x - f.minX) / k - ML, my: CH + MB - (a.y - f.minY) / k, gx: a.x / k, gy: -a.y / k)) }
        panel.setFrameOrigin(NSPoint(x: o.x + m.x - a.x, y: o.y + m.y - a.y))
    }
    func drop() {
        from = nil; if !moved { return }; moved = false; let d = pet.dropped(), f = panel.frame; panel.setFrameOrigin(NSPoint(x: f.minX + d.0 * k, y: f.minY - d.1 * k)); findPerch()
        if let w = perch { let x = hoof.x; if x > w.r - 8 || x < w.x + 8 { hang(w, x > w.r - 8 ? 1 : -1) } } else { keepSpot(); place() }
    }
    func menu() -> NSMenu {
        let m = NSMenu(); m.autoenablesItems = false
        func add(_ t: String, _ a: Selector, on: Bool = true, tick: Bool = false) { let i = m.addItem(withTitle: t, action: a, keyEquivalent: ""); i.target = self; i.isEnabled = on; i.state = tick ? .on : .off }
        add("大一点", #selector(bigger), on: size < 4); add("小一点", #selector(smaller), on: size > 0); add("不出声", #selector(quiet), tick: mute); m.addItem(.separator()); add("剪毛", #selector(cut)); add("睡觉去", #selector(bye)); return m
    }
    @objc func bigger() { keepSpot(); size = min(4, size + 1); place() }
    @objc func smaller() { keepSpot(); size = max(0, size - 1); place() }
    @objc func quiet() { mute.toggle() }
    @objc func cut() { pet.askShear() }
    @objc func bye() { keepSpot(); pet.sleepNow() }
}

// MARK: - 开始
let args = CommandLine.arguments, artDir = Bundle.main.resourceURL!.appendingPathComponent("art")
if args.count > 1, args[1].hasPrefix("--") { runTest(Array(args.dropFirst())) }
let app = NSApplication.shared; app.setActivationPolicy(.accessory)
if let id = Bundle.main.bundleIdentifier, NSRunningApplication.runningApplications(withBundleIdentifier: id).count > 1 { exit(0) }        // 已经有一只了
let del = App(Art(artDir), UserDefaults.standard, test: nil); app.delegate = del
let act = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep, reason: "羊在动")
app.run()
