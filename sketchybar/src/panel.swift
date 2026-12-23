import AppKit
import AudioToolbox
import CoreWLAN
import IOKit.ps
import SwiftUI

let night = Color(red: 0.090, green: 0.094, blue: 0.110)
let ink = Color(red: 0.93, green: 0.935, blue: 0.95)
let soft = Color(red: 0.58, green: 0.60, blue: 0.65)
let sand = Color(red: 0.83, green: 0.70, blue: 0.52)
let brick = Color(red: 0.82, green: 0.50, blue: 0.50)
let sage = Color(red: 0.60, green: 0.77, blue: 0.65)
let line = Color.white.opacity(0.09)
var zoom = 1.15
func z(_ v: CGFloat) -> CGFloat { (v * zoom * 2).rounded() / 2 }
let icons = NSHomeDirectory() + "/.config/sketchybar/icons/"

func symbol<T>(_ library: String, _ name: String, _ type: T.Type) -> T? {
    guard let h = dlopen(library, RTLD_LAZY), let s = dlsym(h, name) else { return nil }
    return unsafeBitCast(s, to: type)
}

func run(_ path: String, _ args: [String]) {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: path)
    p.arguments = args
    try? p.run()
}

func settings(_ pane: String) { run("/usr/bin/open", ["x-apple.systempreferences:com.apple.\(pane)"]) }

enum Sound {
    static var device: AudioDeviceID {
        var id = AudioDeviceID(0), n = UInt32(4)
        var a = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: 0)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &n, &id)
        return id
    }
    static var level: Double {
        get {
            var v = Float32(0), n = UInt32(4)
            var a = AudioObjectPropertyAddress(mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume, mScope: kAudioDevicePropertyScopeOutput, mElement: 0)
            AudioObjectGetPropertyData(device, &a, 0, nil, &n, &v)
            return Double(v)
        }
        set {
            var v = Float32(newValue)
            var a = AudioObjectPropertyAddress(mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume, mScope: kAudioDevicePropertyScopeOutput, mElement: 0)
            AudioObjectSetPropertyData(device, &a, 0, nil, 4, &v)
        }
    }
    static var muted: Bool {
        get {
            var v = UInt32(0), n = UInt32(4)
            var a = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyMute, mScope: kAudioDevicePropertyScopeOutput, mElement: 0)
            AudioObjectGetPropertyData(device, &a, 0, nil, &n, &v)
            return v != 0
        }
        set {
            var v = UInt32(newValue ? 1 : 0)
            var a = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyMute, mScope: kAudioDevicePropertyScopeOutput, mElement: 0)
            AudioObjectSetPropertyData(device, &a, 0, nil, 4, &v)
        }
    }
}

enum Light {
    static let library = "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices"
    static let read = symbol(library, "DisplayServicesGetBrightness", (@convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32).self)
    static let write = symbol(library, "DisplayServicesSetBrightness", (@convention(c) (UInt32, Float) -> Int32).self)
    static var screen: UInt32? {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16), n = UInt32(0)
        CGGetOnlineDisplayList(16, &ids, &n)
        return ids.prefix(Int(n)).first { CGDisplayIsBuiltin($0) != 0 }
    }
    static var level: Double {
        get { var v = Float(0); if let s = screen { _ = read?(s, &v) }; return Double(v) }
        set { if let s = screen { _ = write?(s, Float(max(0.02, newValue))) } }
    }
}

enum Look {
    static let library = "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight"
    static var dark: Bool {
        get { symbol(library, "SLSGetAppearanceThemeLegacy", (@convention(c) () -> Bool).self)?() ?? true }
        set { symbol(library, "SLSSetAppearanceThemeLegacy", (@convention(c) (Bool) -> Void).self)?(newValue) }
    }
}

enum Awake {
    static let file = NSTemporaryDirectory() + "adr-awake.pid"
    static var pid: Int32? {
        guard let t = try? String(contentsOfFile: file, encoding: .utf8), let p = Int32(t), kill(p, 0) == 0 else { return nil }
        var name = [CChar](repeating: 0, count: 256)
        proc_name(p, &name, 256)
        return String(cString: name) == "caffeinate" ? p : nil
    }
    static func toggle() {
        if let p = pid { kill(p, SIGTERM); try? FileManager.default.removeItem(atPath: file); return }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/caffeinate")
        p.arguments = ["-di"]
        if (try? p.run()) != nil { try? "\(p.processIdentifier)".write(toFile: file, atomically: true, encoding: .utf8) }
    }
}

enum Wall {
    static let id = "local.cyberwallpaper"
    static var installed: Bool { FileManager.default.fileExists(atPath: NSHomeDirectory() + "/Library/LaunchAgents/" + id + ".plist") }
    static var running: Bool { !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty }
    static func flag(_ key: String) -> Bool { UserDefaults(suiteName: id)?.bool(forKey: key) ?? false }
    static var moving: Bool { running && flag("moving") }
    static var info: Bool { running && !flag("hideInfo") }
    static func send(_ what: String) {
        if running {
            DistributedNotificationCenter.default().postNotificationName(Notification.Name(id + "." + what), object: nil, userInfo: nil, deliverImmediately: true)
        } else {
            run("/bin/launchctl", ["kickstart", "gui/\(getuid())/" + id])
        }
    }
}

struct Press: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View {
        c.label.scaleEffect(c.isPressed ? 0.95 : 1).animation(.easeOut(duration: 0.12), value: c.isPressed)
    }
}

enum Load {
    static var before: (Double, Double)?
    static func cpu() -> Double {
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        var info = host_cpu_load_info(), n = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / 4)
        _ = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { host_statistics(host, HOST_CPU_LOAD_INFO, $0, &n) } }
        let k = info.cpu_ticks
        let busy = Double(k.0) + Double(k.1) + Double(k.3), all = busy + Double(k.2)
        defer { before = (busy, all) }
        guard let b = before, all > b.1 else { return 0 }
        return max(0, min(1, (busy - b.0) / (all - b.1)))
    }
    static func ram() -> Double {
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        var vm = vm_statistics64(), n = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / 4)
        _ = withUnsafeMutablePointer(to: &vm) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) { host_statistics64(host, HOST_VM_INFO64, $0, &n) } }
        let used = max(0, Double(vm.internal_page_count) - Double(vm.purgeable_count)) + Double(vm.wire_count) + Double(vm.compressor_page_count)
        return min(1, used * Double(getpagesize()) / Double(ProcessInfo.processInfo.physicalMemory))
    }
    static func battery() -> Double? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(), let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for one in list {
            if let d = IOPSGetPowerSourceDescription(info, one)?.takeUnretainedValue() as? [String: Any],
               let now = d[kIOPSCurrentCapacityKey] as? Double, let top = d[kIOPSMaxCapacityKey] as? Double, top > 0 { return now / top }
        }
        return nil
    }
}

struct Card: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: z(15), style: .continuous)
        content.background(shape.fill(Color.white.opacity(0.05))).overlay(shape.strokeBorder(Color.white.opacity(0.07), lineWidth: 1))
    }
}

struct Switch: View {
    let icon: String, title: String, on: Bool
    let action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            VStack(spacing: z(6)) {
                Image(systemName: icon).font(.system(size: z(18), weight: .semibold)).foregroundStyle(on ? night : ink)
                    .frame(width: z(50), height: z(50))
                    .background(Circle().fill(on ? ink.opacity(hover ? 1 : 0.92) : Color.white.opacity(hover ? 0.15 : 0.08)))
                Text(title).font(.system(size: z(10.5), weight: .medium)).foregroundStyle(on ? ink : soft)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(Press()).onHover { hover = $0 }
    }
}

struct Tower: View {
    let icon: String
    @Binding var value: Double
    let tap: (() -> Void)?
    @State private var hover = false
    var body: some View {
        GeometryReader { g in
            let h = g.size.height, foot = z(46)
            let fill = foot + (h - foot) * value
            let shape = RoundedRectangle(cornerRadius: z(15), style: .continuous)
            ZStack(alignment: .bottom) {
                Color.white.opacity(hover ? 0.11 : 0.07)
                ink.opacity(hover ? 0.95 : 0.86).frame(height: h)
                    .mask(alignment: .bottom) { Rectangle().frame(height: fill) }
                VStack {
                    Text("\(Int((value * 100).rounded()))").font(.system(size: z(15), weight: .semibold)).monospacedDigit()
                        .foregroundStyle(value > 0.80 ? night : ink).padding(.top, z(14))
                    Spacer()
                    Image(systemName: icon).font(.system(size: z(18), weight: .semibold)).foregroundStyle(night).frame(height: foot)
                }
            }
            .clipShape(shape).overlay(shape.strokeBorder(Color.white.opacity(0.07), lineWidth: 1))
            .contentShape(shape)
            .gesture(DragGesture(minimumDistance: 0).onChanged { e in
                if tap != nil, e.startLocation.y > h - foot, abs(e.translation.height) < 4 { return }
                value = min(1, max(0, (h - e.location.y - foot / 2) / (h - foot)))
            }.onEnded { e in
                if let tap, e.startLocation.y > h - foot, abs(e.translation.height) < 4 { tap() }
            })
        }
        .onHover { hover = $0 }
    }
}

struct Ring: View {
    let title: String, value: Double
    let action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            VStack(spacing: z(7)) {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.08), lineWidth: z(5))
                    Circle().trim(from: 0, to: max(0.012, value))
                        .stroke(value > 0.9 && title != "Battery" || value < 0.15 && title == "Battery" ? brick : ink.opacity(hover ? 1 : 0.85), style: StrokeStyle(lineWidth: z(5), lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.easeOut(duration: 0.5), value: value)
                    Text("\(Int((value * 100).rounded()))").font(.system(size: z(16), weight: .semibold)).monospacedDigit().foregroundStyle(ink).transaction { $0.animation = nil }
                }
                .frame(width: z(56), height: z(56))
                Text(title).font(.system(size: z(10.5), weight: .medium)).foregroundStyle(soft)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(Press()).onHover { hover = $0 }
    }
}

struct Chip: View {
    let icon: String, on: Bool
    let action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: z(14), weight: .semibold)).foregroundStyle(on ? night : ink).frame(width: z(36), height: z(36))
                .background(Circle().fill(on ? ink.opacity(0.92) : night.opacity(0.65)))
                .overlay(Circle().strokeBorder(Color.white.opacity(hover ? 0.35 : 0.13), lineWidth: 1)).contentShape(Circle())
        }
        .buttonStyle(Press()).onHover { hover = $0 }
    }
}

final class Music: ObservableObject {
    @Published var state = "off"
    @Published var title = ""
    @Published var artist = ""
    @Published var length = 1.0
    @Published var place = 0.0
    @Published var art: NSImage?
    private var cover = ""
    private var beats = 0
    private var busy = false
    static let id = "com.spotify.client"
    static let query = """
    if application "Spotify" is not running then return "off"
    with timeout of 4 seconds
    tell application "Spotify"
        set s to player state as string
        if s is "stopped" then return s
        set t to current track
        return s & linefeed & (name of t) & linefeed & (artist of t) & linefeed & (duration of t) & linefeed & (player position) & linefeed & (artwork url of t)
    end tell
    end timeout
    """
    static var running: Bool { !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty }

    init(live: Bool) {
        guard live else { return }
        DistributedNotificationCenter.default().addObserver(forName: Notification.Name(Music.id + ".PlaybackStateChanged"), object: nil, queue: .main) { [weak self] _ in self?.load() }
        load()
    }

    static func ask(_ script: String) -> (String, Bool) {
        let p = Process(), out = Pipe(), err = Pipe()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        p.arguments = ["-e", script]
        p.standardOutput = out
        p.standardError = err
        guard (try? p.run()) != nil else { return ("off", false) }
        let text = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        let problem = String(decoding: err.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        p.waitUntilExit()
        return (text.trimmingCharacters(in: .newlines), problem.contains("-1743"))
    }

    func load() {
        guard Music.running else { state = "off"; return }
        if busy { return }
        busy = true
        if state == "off" { state = "waiting" }
        DispatchQueue.global(qos: .userInitiated).async {
            let (text, denied) = Music.ask(Music.query)
            DispatchQueue.main.async { self.busy = false; self.apply(text, denied) }
        }
    }

    func apply(_ text: String, _ denied: Bool) {
        let p = text.components(separatedBy: "\n")
        guard p.count >= 6 else { state = denied ? "denied" : (p[0].isEmpty ? "waiting" : p[0]); return }
        func number(_ s: String) -> Double { Double(s.replacingOccurrences(of: ",", with: ".")) ?? 0 }
        state = p[0]; title = p[1]; artist = p[2]
        length = max(1, number(p[3]) / 1000)
        place = min(length, number(p[4]))
        if p[5] != cover { cover = p[5]; art = nil; fetch(p[5]) }
    }

    func fetch(_ link: String) {
        guard let u = URL(string: link), u.scheme == "https", let h = u.host, h.hasSuffix(".scdn.co") || h.hasSuffix(".spotifycdn.com") else { return }
        URLSession.shared.dataTask(with: u) { d, _, _ in
            guard let d, let image = NSImage(data: d) else { return }
            DispatchQueue.main.async { if link == self.cover { withAnimation { self.art = image } } }
        }.resume()
    }

    func tick(_ seconds: Double) {
        if state == "playing" { place = min(length, place + seconds) }
        beats += 1
        if beats % 5 == 0 { load() }
    }

    func tell(_ command: String) {
        DispatchQueue.global(qos: .userInitiated).async {
            _ = Music.ask("tell application \"Spotify\" to " + command)
            Thread.sleep(forTimeInterval: 0.25)
            DispatchQueue.main.async { self.load() }
        }
    }
}

struct Key: View {
    let icon: String, size: Double, main: Bool
    let action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: size, weight: .semibold)).foregroundStyle(main ? night : (hover ? .white : ink))
                .frame(width: z(main ? 26 : 30), height: z(26))
                .background(Circle().fill(main ? AnyShapeStyle(Color.white.opacity(hover ? 1 : 0.92)) : AnyShapeStyle(Color.clear)))
                .contentShape(Rectangle())
        }
        .buttonStyle(Press()).onHover { hover = $0 }
    }
}

struct Player: View {
    @ObservedObject var music: Music
    let close: () -> Void
    let green = Color(red: 0.40, green: 0.71, blue: 0.53)
    func clock(_ s: Double) -> String { String(format: "%d:%02d", Int(s) / 60, Int(s) % 60) }
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: z(15), style: .continuous)
        let live = music.state == "playing" || music.state == "paused"
        ZStack {
            if live, let art = music.art {
                Image(nsImage: art).resizable().aspectRatio(contentMode: .fill).frame(width: z(336), height: z(98)).blur(radius: z(26)).saturation(0.8)
                night.opacity(0.66)
            } else {
                Color.white.opacity(0.05)
            }
            if live {
                HStack(spacing: z(12)) {
                    Button(action: { run("/usr/bin/open", ["-b", Music.id]); close() }) {
                        ZStack {
                            if let art = music.art { Image(nsImage: art).resizable().aspectRatio(contentMode: .fill) }
                            else { Color.white.opacity(0.10); Image(systemName: "music.note").font(.system(size: z(22), weight: .semibold)).foregroundStyle(green) }
                        }
                        .frame(width: z(66), height: z(66)).clipShape(RoundedRectangle(cornerRadius: z(14), style: .continuous)).shadow(color: .black.opacity(0.4), radius: z(8), y: 3)
                    }.buttonStyle(Press())
                    VStack(alignment: .leading, spacing: 0) {
                        Text(music.title).font(.system(size: z(13.5), weight: .semibold)).foregroundStyle(.white).lineLimit(1)
                        Text(music.artist).font(.system(size: z(11), weight: .medium)).foregroundStyle(ink.opacity(0.75)).lineLimit(1).padding(.top, z(1))
                        Spacer(minLength: z(2))
                        GeometryReader { g in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.18)).frame(height: z(4))
                                Capsule().fill(ink).frame(width: max(z(4), g.size.width * music.place / music.length), height: z(4))
                            }
                            .frame(height: g.size.height).contentShape(Rectangle())
                            .gesture(DragGesture(minimumDistance: 0).onEnded { e in
                                let to = min(1, max(0, e.location.x / g.size.width)) * music.length
                                music.place = to
                                music.tell("set player position to \(Int(to))")
                            })
                        }.frame(height: z(10))
                        HStack(spacing: z(6)) {
                            Text(clock(music.place)).frame(width: z(40), alignment: .leading)
                            Spacer()
                            Key(icon: "backward.fill", size: z(12), main: false) { music.tell("previous track") }
                            Key(icon: music.state == "playing" ? "pause.fill" : "play.fill", size: z(11), main: true) { music.state = music.state == "playing" ? "paused" : "playing"; music.tell("playpause") }
                            Key(icon: "forward.fill", size: z(12), main: false) { music.tell("next track") }
                            Spacer()
                            Text(clock(music.length)).frame(width: z(40), alignment: .trailing)
                        }.font(.system(size: z(9.5), weight: .medium)).monospacedDigit().foregroundStyle(ink.opacity(0.65))
                    }.frame(height: z(74))
                }.padding(.horizontal, z(13))
            } else {
                Button(action: {
                    if music.state == "denied" { settings("settings.PrivacySecurity.extension?Privacy_Automation") } else { run("/usr/bin/open", ["-b", Music.id]) }
                    close()
                }) {
                    HStack(spacing: z(13)) {
                        if let logo = NSImage(contentsOfFile: icons + "spotify-flat.png") { Image(nsImage: logo).resizable().aspectRatio(contentMode: .fit).frame(width: z(54), height: z(54)) }
                        VStack(alignment: .leading, spacing: z(3)) {
                            Text(music.state == "denied" ? "Allow Spotify control" : (music.state == "waiting" ? "Connecting to Spotify" : "Nothing playing")).font(.system(size: z(13.5), weight: .semibold)).foregroundStyle(ink)
                            Text(music.state == "denied" ? "Turn on Spotify in Automation settings" : (music.state == "off" ? "Click to open Spotify" : (music.state == "waiting" ? "Click Allow if macOS asks" : "Pick a song in Spotify"))).font(.system(size: z(11), weight: .medium)).foregroundStyle(soft)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: z(11), weight: .semibold)).foregroundStyle(soft)
                    }.padding(.horizontal, z(16)).frame(maxHeight: .infinity).contentShape(Rectangle())
                }.buttonStyle(Press())
            }
        }
        .frame(width: z(336), height: z(98)).clipShape(shape).overlay(shape.strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
    }
}

struct Dot: View {
    let icon: String, title: String
    let action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            VStack(spacing: z(6)) {
                Image(systemName: icon).font(.system(size: z(15), weight: .semibold)).foregroundStyle(hover ? night : ink)
                    .frame(width: z(42), height: z(42))
                    .background(Circle().fill(hover ? ink.opacity(0.92) : Color.white.opacity(0.08)))
                Text(title).font(.system(size: z(10.5), weight: .medium)).foregroundStyle(soft)
            }
            .frame(maxWidth: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(Press()).onHover { hover = $0 }
    }
}

struct Row: View {
    let icon: String, title: String
    let action: () -> Void
    @State private var hover = false
    var body: some View {
        Button(action: action) {
            HStack(spacing: z(12)) {
                Image(systemName: icon).font(.system(size: z(13), weight: .semibold)).foregroundStyle(ink.opacity(0.8)).frame(width: z(20))
                Text(title).font(.system(size: z(13), weight: .medium)).foregroundStyle(ink)
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: z(9), weight: .semibold)).foregroundStyle(soft).opacity(hover ? 1 : 0)
            }
            .padding(.horizontal, z(12)).frame(height: z(34))
            .background(RoundedRectangle(cornerRadius: z(11), style: .continuous).fill(Color.white.opacity(hover ? 0.10 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(Press()).onHover { hover = $0 }
    }
}

struct Controls: View {
    @State private var sound = Sound.level
    @State private var muted = Sound.muted
    @State private var light = Light.level
    @State private var wifi = CWWiFiClient.shared().interface()?.powerOn() ?? false
    @State private var dark = Look.dark
    @State private var awake = Awake.pid != nil
    @State private var moving = Wall.moving
    @State private var info = Wall.info
    @State private var cpu = Load.cpu()
    @State private var ram = Load.ram()
    @State private var battery = Load.battery()
    @StateObject private var music = Music(live: true)
    let pulse = Timer.publish(every: 0.8, on: .main, in: .common).autoconnect()
    let close: () -> Void
    var body: some View {
        VStack(spacing: z(10)) {
            HStack(spacing: z(10)) {
                VStack(spacing: z(12)) {
                    HStack(spacing: 0) {
                        Switch(icon: wifi ? "wifi" : "wifi.slash", title: "Wi-Fi", on: wifi) {
                            if (try? CWWiFiClient.shared().interface()?.setPower(!wifi)) != nil { wifi.toggle() }
                        }
                        Switch(icon: "dot.radiowaves.left.and.right", title: "Bluetooth", on: false) { settings("BluetoothSettings"); close() }
                    }
                    HStack(spacing: 0) {
                        Switch(icon: dark ? "moon.fill" : "sun.max.fill", title: "Dark", on: dark) { Look.dark = !dark; dark.toggle() }
                        Switch(icon: "cup.and.saucer.fill", title: "Awake", on: awake) { Awake.toggle(); awake = Awake.pid != nil }
                    }
                }
                .padding(.horizontal, z(8)).frame(width: z(166), height: z(176)).modifier(Card())
                Tower(icon: muted || sound < 0.01 ? "speaker.slash.fill" : (sound < 0.5 ? "speaker.wave.1.fill" : "speaker.wave.3.fill"),
                      value: Binding(get: { muted ? 0 : sound }, set: { sound = $0; Sound.level = $0; if muted { muted = false; Sound.muted = false } })) {
                    muted.toggle(); Sound.muted = muted
                }
                if Light.screen != nil {
                    Tower(icon: light < 0.5 ? "sun.min.fill" : "sun.max.fill", value: Binding(get: { light }, set: { light = $0; Light.level = $0 }), tap: nil)
                }
            }
            .frame(height: z(176))
            Player(music: music, close: close)
            if Wall.installed {
                ZStack {
                    if let art = NSImage(contentsOfFile: icons + "horizon.png") { Image(nsImage: art).resizable().aspectRatio(contentMode: .fill).saturation(moving ? 0.65 : 0.1) }
                    LinearGradient(colors: [night.opacity(0.92), night.opacity(0.10), night.opacity(0.80)], startPoint: .leading, endPoint: .trailing)
                    HStack(spacing: z(8)) {
                        VStack(alignment: .leading, spacing: z(2)) {
                            Text("Wallpaper").font(.system(size: z(13.5), weight: .semibold)).foregroundStyle(ink)
                            Text(moving ? "Moving" : "Paused").font(.system(size: z(11), weight: .medium)).foregroundStyle(soft)
                        }
                        Spacer()
                        Chip(icon: moving ? "pause.fill" : "play.fill", on: moving) { Wall.send("motion"); withAnimation { moving.toggle() } }
                        Chip(icon: info ? "eye.fill" : "eye.slash.fill", on: info) { Wall.send("info"); info.toggle() }
                    }.padding(.horizontal, z(16))
                }
                .frame(width: z(336), height: z(84)).clipShape(RoundedRectangle(cornerRadius: z(15), style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: z(15), style: .continuous).strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
            }
            HStack(spacing: 0) {
                Ring(title: "CPU", value: cpu) { run("/usr/bin/open", ["-a", "Activity Monitor"]); close() }
                Ring(title: "RAM", value: ram) { run("/usr/bin/open", ["-a", "Activity Monitor"]); close() }
                if let battery { Ring(title: "Battery", value: battery) { settings("Battery-Settings.extension"); close() } }
            }
            .padding(.vertical, z(13)).modifier(Card())
            HStack(spacing: 0) {
                Dot(icon: "hifispeaker.fill", title: "Output") { settings("Sound-Settings.extension"); close() }
                Dot(icon: "display.2", title: "Displays") { settings("Displays-Settings.extension"); close() }
                Dot(icon: "network", title: "Network") { settings("Network-Settings.extension"); close() }
                Dot(icon: "gearshape.fill", title: "Settings") { run("/usr/bin/open", ["-a", "System Settings"]); close() }
            }.padding(.top, z(4))
        }
        .onReceive(pulse) { _ in music.tick(0.8); cpu = Load.cpu(); ram = Load.ram(); battery = Load.battery() }
    }
}

func output(_ path: String, _ args: [String]) -> String {
    let p = Process(), out = Pipe()
    p.executableURL = URL(fileURLWithPath: path)
    p.arguments = args
    p.standardOutput = out
    p.standardError = FileHandle.nullDevice
    guard (try? p.run()) != nil else { return "" }
    let text = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    p.waitUntilExit()
    return text
}

struct Port: Identifiable, Hashable {
    let name: String, number: String, open: Bool
    var id: String { name + number }
}

struct Safety {
    var vpn = false, firewall = false, disk = false, system = false, ip = "", ports: [Port] = []

    static func read() -> Safety {
        var s = Safety()
        let routes = output("/usr/sbin/netstat", ["-rn", "-f", "inet"]).components(separatedBy: "\n")
        s.vpn = routes.contains { line in
            let f = line.split(separator: " ")
            guard let to = f.first, ["default", "0/1", "128.0/1"].contains(String(to)) else { return false }
            return f.contains { $0.hasPrefix("utun") || $0.hasPrefix("ppp") || $0.hasPrefix("ipsec") }
        }
        s.firewall = output("/usr/libexec/ApplicationFirewall/socketfilterfw", ["--getglobalstate"]).contains("enabled")
        s.disk = output("/usr/bin/fdesetup", ["status"]).contains("FileVault is On")
        s.system = output("/usr/bin/csrutil", ["status"]).contains("status: enabled") && output("/usr/sbin/spctl", ["--status"]).contains("assessments enabled")
        s.ip = address()
        let known = ["ControlCenter": "AirPlay receiver", "rapportd": "Apple device link", "node": "Node.js", "ollama": "Ollama", "Ollama": "Ollama", "com.docker.backend": "Docker"]
        var seen: [String: Port] = [:]
        for line in output("/usr/sbin/lsof", ["+c", "0", "-nP", "-iTCP", "-sTCP:LISTEN"]).components(separatedBy: "\n").dropFirst() {
            let f = line.split(separator: " ").map(String.init)
            guard f.count >= 9, let place = f.last(where: { $0.contains(":") && !$0.hasPrefix("0x") }), let cut = place.lastIndex(of: ":") else { continue }
            let host = String(place[..<cut]), number = String(place[place.index(after: cut)...])
            let raw = f[0].replacingOccurrences(of: "\\x20", with: " "), name = known[raw] ?? raw
            let wide = !(host.hasPrefix("127.") || host == "[::1]" || host == "localhost")
            let key = name + number
            seen[key] = Port(name: name, number: number, open: wide || (seen[key]?.open ?? false))
        }
        s.ports = seen.values.sorted { ($0.open ? 0 : 1, $0.name, Int($0.number) ?? 0) < ($1.open ? 0 : 1, $1.name, Int($1.number) ?? 0) }
        return s
    }

    static func address() -> String {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0 else { return "" }
        defer { freeifaddrs(list) }
        var found: [String: String] = [:], cursor = list
        while let a = cursor {
            defer { cursor = a.pointee.ifa_next }
            guard let sa = a.pointee.ifa_addr, sa.pointee.sa_family == UInt8(AF_INET) else { continue }
            let name = String(cString: a.pointee.ifa_name)
            guard name.hasPrefix("en") else { continue }
            var text = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            getnameinfo(sa, socklen_t(sa.pointee.sa_len), &text, socklen_t(text.count), nil, 0, NI_NUMERICHOST)
            found[name] = String(cString: text)
        }
        return found["en0"] ?? found.sorted { $0.key < $1.key }.first?.value ?? ""
    }
}

struct Check: View {
    let icon: String, title: String, good: String, bad: String, on: Bool?, soft: Bool
    let action: () -> Void
    @State private var hover = false
    var tint: Color { on == nil ? Color.gray : (on! ? sage : (soft ? sand : brick)) }
    var body: some View {
        Button(action: action) {
            HStack(spacing: z(10)) {
                Image(systemName: icon).font(.system(size: z(14), weight: .semibold)).foregroundStyle(ink.opacity(0.85)).frame(width: z(34), height: z(34)).background(Circle().fill(Color.white.opacity(0.08)))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.system(size: z(12.5), weight: .semibold)).foregroundStyle(ink)
                    Text(on == nil ? "Checking" : (on! ? good : bad)).font(.system(size: z(11), weight: .medium)).foregroundStyle(tint)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, z(11)).frame(maxWidth: .infinity).frame(height: z(58))
            .background(RoundedRectangle(cornerRadius: z(15), style: .continuous).fill(Color.white.opacity(hover ? 0.10 : 0.05)))
            .overlay(RoundedRectangle(cornerRadius: z(15), style: .continuous).strokeBorder(Color.white.opacity(0.07), lineWidth: 1)).contentShape(Rectangle())
        }
        .buttonStyle(Press()).onHover { hover = $0 }
    }
}

struct Guarded: View {
    @State private var safe: Safety?
    @State private var copied = false
    let pulse = Timer.publish(every: 5, on: .main, in: .common).autoconnect()
    let close: () -> Void
    func load() { DispatchQueue.global(qos: .userInitiated).async { let s = Safety.read(); DispatchQueue.main.async { withAnimation { safe = s } } } }
    var body: some View {
        let core = safe.map { $0.firewall && $0.disk && $0.system }
        let wide = safe?.ports.filter { $0.open }.count ?? 0
        let tint = core == nil ? soft : (core! ? sage : brick)
        VStack(spacing: z(10)) {
            HStack(spacing: z(15)) {
                Image(systemName: core == false ? "exclamationmark.shield.fill" : "checkmark.shield.fill").font(.system(size: z(38), weight: .semibold))
                    .foregroundStyle(tint)
                VStack(alignment: .leading, spacing: z(3)) {
                    Text(core == nil ? "Checking your Mac" : (core! ? "Your Mac is protected" : "Something needs attention")).font(.system(size: z(16), weight: .semibold)).foregroundStyle(ink)
                    Text(safe == nil ? " " : (safe!.vpn ? "VPN on" : "VPN off") + ", \(wide) port\(wide == 1 ? "" : "s") visible on your network").font(.system(size: z(11), weight: .medium)).foregroundStyle(soft)
                }
                Spacer(minLength: 0)
            }.padding(.horizontal, z(18)).frame(height: z(84)).modifier(Card())
            HStack(spacing: z(10)) {
                Check(icon: "flame.fill", title: "Firewall", good: "On", bad: "Off", on: safe?.firewall, soft: false) { settings("Network-Settings.extension?Firewall"); close() }
                Check(icon: "network.badge.shield.half.filled", title: "VPN", good: "Connected", bad: "Not connected", on: safe?.vpn, soft: true) { settings("NetworkExtensionSettingsUI.NESettingsUIExtension"); close() }
            }
            HStack(spacing: z(10)) {
                Check(icon: "lock.fill", title: "Disk", good: "Encrypted", bad: "Not encrypted", on: safe?.disk, soft: false) { settings("settings.PrivacySecurity.extension?FileVault"); close() }
                Check(icon: "apple.terminal.fill", title: "System", good: "Protected", bad: "Unprotected", on: safe?.system, soft: false) { settings("settings.PrivacySecurity.extension"); close() }
            }
            Button(action: {
                guard let ip = safe?.ip, !ip.isEmpty else { return }
                NSPasteboard.general.clearContents(); NSPasteboard.general.setString(ip, forType: .string)
                copied = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { copied = false }
            }) {
                HStack {
                    Text("Local IP").font(.system(size: z(12.5), weight: .semibold)).foregroundStyle(ink)
                    Spacer()
                    Text(copied ? "Copied" : (safe.map { $0.ip.isEmpty ? "Offline" : $0.ip } ?? "")).font(.system(size: z(12.5), weight: .medium, design: .monospaced)).foregroundStyle(copied ? sage : ink)
                    Image(systemName: copied ? "checkmark" : "doc.on.doc").font(.system(size: z(11), weight: .semibold)).foregroundStyle(copied ? sage : soft)
                }.padding(.horizontal, z(16)).frame(height: z(42)).modifier(Card()).contentShape(Rectangle())
            }.buttonStyle(Press())
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Open ports").font(.system(size: z(12.5), weight: .semibold)).foregroundStyle(ink)
                    Spacer()
                    Text("Apps you run").font(.system(size: z(10.5), weight: .medium)).foregroundStyle(soft)
                }.padding(.horizontal, z(16)).padding(.top, z(13)).padding(.bottom, z(7))
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        ForEach(safe?.ports ?? []) { p in
                            HStack(spacing: z(10)) {
                                Text(p.number).font(.system(size: z(12), weight: .semibold, design: .monospaced)).foregroundStyle(ink).frame(width: z(50), alignment: .leading)
                                Text(p.name).font(.system(size: z(12), weight: .medium)).foregroundStyle(soft).lineLimit(1)
                                Spacer(minLength: z(4))
                                Text(p.open ? "Network" : "This Mac").font(.system(size: z(11), weight: .medium)).foregroundStyle(p.open ? sand : soft)
                            }.padding(.horizontal, z(16)).frame(height: z(29))
                        }
                    }.padding(.bottom, z(8))
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).modifier(Card())
        }
        .onAppear { load() }.onReceive(pulse) { _ in load() }
    }
}

struct Session {
    var state = "idle", phase = "work", end = 0.0, left = 0.0, done = 0, length = 1500.0
    static let base = NSHomeDirectory() + "/.config/sketchybar/"
    static func read() -> Session {
        var s = Session()
        let f = ((try? String(contentsOfFile: base + "state/timer", encoding: .utf8)) ?? "").split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init)
        guard f.count >= 7 else { return s }
        s.state = f[0]; s.phase = f[1]; s.end = Double(f[2]) ?? 0; s.left = Double(f[3]) ?? 0; s.length = Double(f[6]) ?? 1500
        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US_POSIX"); day.calendar = Calendar(identifier: .gregorian); day.dateFormat = "yyyy-MM-dd"
        s.done = f[5] == day.string(from: Date()) ? (Int(f[4]) ?? 0) : 0
        return s
    }
    var total: Double { phase == "work" ? length : length / 5 }
    var rest: Double { state == "run" ? max(0, end - Date().timeIntervalSince1970) : (state == "pause" ? left : length) }
    static func send(_ args: [String]) { run("/bin/bash", [base + "plugins/timer.sh"] + args) }
}

struct Machine: Identifiable {
    let kind: String, name: String, memory: Int, path: String
    var id: String { path }
    var heavy: Bool { Double(memory) * 1048576 > Double(ProcessInfo.processInfo.physicalMemory) * 0.7 }
    static func all() -> [Machine] {
        ((try? String(contentsOfFile: Session.base + "state/machines", encoding: .utf8)) ?? "").components(separatedBy: "\n").compactMap { line in
            let f = line.components(separatedBy: "|")
            return f.count == 4 ? Machine(kind: f[0], name: f[1], memory: Int(f[2]) ?? 0, path: f[3]) : nil
        }
    }
    func start() {
        run("/usr/bin/open", [path])
        guard kind == "UTM", let tag = name.addingPercentEncoding(withAllowedCharacters: .alphanumerics) else { return }
        run("/bin/sh", ["-c", "sleep 4; exec /usr/bin/open \"$1\"", "sh", "utm://start?name=" + tag])
    }
}

struct Study: View {
    @State private var now = Session.read()
    @State private var asked: String?
    let machines = Machine.all()
    let pulse = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()
    let close: () -> Void
    func act(_ args: [String]) { Session.send(args); DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { now = Session.read() } }
    var body: some View {
        let work = now.phase == "work", idle = now.state == "idle", rest = Int(now.rest.rounded(.up))
        VStack(spacing: z(10)) {
            VStack(spacing: z(16)) {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.08), lineWidth: z(7))
                    Circle().trim(from: 0, to: idle ? 1 : max(0.004, now.rest / now.total)).stroke(work ? ink : sage, style: StrokeStyle(lineWidth: z(7), lineCap: .round))
                        .rotationEffect(.degrees(-90)).opacity(idle ? 0.22 : (now.state == "pause" ? 0.45 : 0.92))
                    VStack(spacing: z(2)) {
                        Text(String(format: "%02d:%02d", rest / 60, rest % 60)).font(.system(size: z(46), weight: .light)).monospacedDigit().foregroundStyle(ink)
                        Text(idle ? "Ready to study" : (now.state == "pause" ? "Paused" : (work ? "Study" : "Break"))).font(.system(size: z(12.5), weight: .medium)).foregroundStyle(soft)
                    }
                }.frame(width: z(192), height: z(192)).padding(.top, z(4))
                HStack(spacing: z(14)) {
                    Chip(icon: "arrow.counterclockwise", on: false) { act(["reset"]) }.opacity(idle ? 0.35 : 1)
                    Button(action: { act([now.state == "run" ? "pause" : "start"]) }) {
                        HStack(spacing: z(8)) {
                            Image(systemName: now.state == "run" ? "pause.fill" : "play.fill").font(.system(size: z(13), weight: .semibold))
                            Text(now.state == "run" ? "Pause" : (now.state == "pause" ? "Resume" : "Start")).font(.system(size: z(14), weight: .semibold))
                        }.foregroundStyle(night).frame(width: z(128), height: z(42))
                        .background(Capsule().fill(ink.opacity(0.92))).contentShape(Capsule())
                    }.buttonStyle(Press())
                    Text("\(now.done)").font(.system(size: z(15), weight: .semibold)).foregroundStyle(ink).frame(width: z(36), height: z(36)).overlay(Circle().strokeBorder(Color.white.opacity(0.16), lineWidth: 1)).help("Sessions finished today")
                }
                HStack(spacing: z(8)) {
                    ForEach([(1500, "25 / 5"), (3000, "50 / 10")], id: \.0) { value, title in
                        let chosen = Int(now.length) == value
                        Button(action: { act(["length", String(value)]) }) {
                            Text(title).font(.system(size: z(11.5), weight: .semibold)).foregroundStyle(chosen ? ink : soft).padding(.horizontal, z(14)).frame(height: z(26))
                                .background(Capsule().fill(Color.white.opacity(chosen ? 0.16 : 0.05))).contentShape(Capsule())
                        }.buttonStyle(Press()).disabled(!idle).opacity(idle || chosen ? 1 : 0.4)
                    }
                }
            }.padding(.vertical, z(18)).frame(maxWidth: .infinity).modifier(Card())
            VStack(alignment: .leading, spacing: 0) {
                Text("Virtual machines").font(.system(size: z(12.5), weight: .semibold)).foregroundStyle(ink).padding(.horizontal, z(16)).padding(.top, z(13)).padding(.bottom, z(6))
                ScrollView(showsIndicators: false) {
                    VStack(spacing: z(2)) {
                        ForEach(machines) { m in
                            HStack(spacing: z(12)) {
                                Image(systemName: m.kind == "UTM" ? "terminal.fill" : "macwindow").font(.system(size: z(14), weight: .semibold)).foregroundStyle(ink.opacity(0.85)).frame(width: z(36), height: z(36)).background(Circle().fill(Color.white.opacity(0.08)))
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(m.name).font(.system(size: z(12.5), weight: .semibold)).foregroundStyle(ink).lineLimit(1)
                                    Text(asked == m.id ? "Click again to start anyway" : m.kind + (m.memory > 0 ? ", \(m.memory / 1024) GB RAM" : "") + (m.heavy ? ", heavy" : "")).font(.system(size: z(11), weight: .medium)).foregroundStyle(m.heavy ? sand : soft).lineLimit(1)
                                }
                                Spacer(minLength: z(4))
                                Chip(icon: "play.fill", on: asked == m.id) { if m.heavy && asked != m.id { withAnimation { asked = m.id } } else { m.start(); close() } }
                            }.padding(.horizontal, z(14)).frame(height: z(50))
                        }
                        if machines.isEmpty { Text("None found").font(.system(size: z(12), weight: .medium)).foregroundStyle(soft).padding(.top, z(16)) }
                    }
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).modifier(Card())
        }
        .onReceive(pulse) { _ in now = Session.read() }
    }
}

struct Hub: View {
    @State var page: String
    @Namespace private var space
    let close: () -> Void
    var body: some View {
        VStack(spacing: z(12)) {
            HStack(spacing: 0) {
                ForEach([("control", "slider.horizontal.3", "Control"), ("security", "shield.lefthalf.filled", "Security"), ("study", "timer", "Study")], id: \.0) { key, icon, title in
                    Button(action: { withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) { page = key } }) {
                        HStack(spacing: z(6)) {
                            Image(systemName: icon).font(.system(size: z(12), weight: .semibold))
                            Text(title).font(.system(size: z(12), weight: .semibold))
                        }
                        .foregroundStyle(page == key ? ink : soft).frame(maxWidth: .infinity).frame(height: z(32))
                        .background { if page == key { RoundedRectangle(cornerRadius: z(9), style: .continuous).fill(Color.white.opacity(0.13)).matchedGeometryEffect(id: "tab", in: space) } }
                        .contentShape(Capsule())
                    }.buttonStyle(Press())
                }
            }.padding(z(3)).background(RoundedRectangle(cornerRadius: z(12), style: .continuous).fill(Color.white.opacity(0.05)))
            Group {
                if page == "security" { Guarded(close: close) } else if page == "study" { Study(close: close) } else { Controls(close: close) }
            }.frame(height: z(Wall.installed ? 572 : 478), alignment: .top)
        }
    }
}

struct Toast: View {
    let icon: String, title: String, note: String
    var body: some View {
        HStack(spacing: z(14)) {
            Image(systemName: icon).font(.system(size: z(19), weight: .semibold)).foregroundStyle(night).frame(width: z(44), height: z(44))
                .background(Circle().fill(ink.opacity(0.92)))
            VStack(alignment: .leading, spacing: z(2)) {
                Text(title).font(.system(size: z(14.5), weight: .semibold)).foregroundStyle(ink)
                Text(note).font(.system(size: z(12), weight: .medium)).foregroundStyle(soft).lineLimit(2)
            }
            Spacer(minLength: 0)
        }
    }
}

struct Dragon: View {
    let close: () -> Void
    func login(_ event: String) { run("/usr/bin/osascript", ["-e", "tell application \"loginwindow\" to «event aevt\(event)»"]); close() }
    var body: some View {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        VStack(spacing: z(2)) {
            HStack(spacing: z(14)) {
                if let art = NSImage(contentsOfFile: icons + "logo-large.png") {
                    Image(nsImage: art).resizable().frame(width: z(50), height: z(50)).saturation(0.75)
                }
                VStack(alignment: .leading, spacing: z(2)) {
                    Text("ADR").font(.system(size: z(19), weight: .semibold)).kerning(5).foregroundStyle(ink)
                    Text("macOS \(v.majorVersion).\(v.minorVersion)").font(.system(size: z(11.5))).foregroundStyle(soft)
                }
                Spacer()
            }.padding(.horizontal, z(8)).padding(.bottom, z(10))
            Row(icon: "laptopcomputer", title: "About This Mac") { run("/usr/bin/open", ["/System/Library/CoreServices/Applications/About This Mac.app"]); close() }
            Row(icon: "gearshape.fill", title: "System Settings") { run("/usr/bin/open", ["-a", "System Settings"]); close() }
            Row(icon: "bag.fill", title: "App Store") { run("/usr/bin/open", ["-a", "App Store"]); close() }
            Row(icon: "waveform.path.ecg", title: "Activity Monitor") { run("/usr/bin/open", ["-a", "Activity Monitor"]); close() }
            Row(icon: "terminal.fill", title: "iTerm2") { run("/usr/bin/open", ["-a", "iTerm"]); close() }
            Row(icon: "rectangle.portrait.and.arrow.right", title: "Log Out…") { login("logo") }
            Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1).padding(.vertical, z(10)).padding(.horizontal, z(6))
            HStack(spacing: 0) {
                Dot(icon: "lock.fill", title: "Lock") {
                    close()
                    _ = symbol("/System/Library/PrivateFrameworks/login.framework/login", "SACLockScreenImmediate", (@convention(c) () -> Int32).self)?()
                }
                Dot(icon: "moon.fill", title: "Sleep") { run("/usr/bin/pmset", ["sleepnow"]); close() }
                Dot(icon: "arrow.clockwise", title: "Restart…") { login("rrst") }
                Dot(icon: "power", title: "Shut Down…") { login("rsdn") }
            }
        }
    }
}

struct Glass: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .hudWindow
        v.blendingMode = .behindWindow
        v.state = .active
        v.appearance = NSAppearance(named: .darkAqua)
        return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {}
}

struct Shell<Content: View>: View {
    let width: CGFloat
    @ViewBuilder let content: Content
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: z(22), style: .continuous)
        content.padding(z(14)).frame(width: width)
            .background(ZStack {
                Glass()
                night.opacity(0.84)
            })
            .clipShape(shape)
            .overlay(shape.strokeBorder(Color.white.opacity(0.13), lineWidth: 1))
            .focusEffectDisabled().environment(\.colorScheme, .dark)
    }
}

final class Panel: NSPanel { override var canBecomeKey: Bool { true } }

let mode = CommandLine.arguments.dropFirst().first ?? "control"
let hold = CommandLine.arguments.contains("--hold")
if mode == "motion" || mode == "info" {
    Wall.send(mode)
    RunLoop.main.run(until: Date().addingTimeInterval(0.1))
    exit(0)
}
if CommandLine.arguments.contains("--check") {
    print("sound", Sound.level, "light", Light.level, "dark", Look.dark, "wifi", CWWiFiClient.shared().interface()?.powerOn() ?? false,
          "lock", symbol("/System/Library/PrivateFrameworks/login.framework/login", "SACLockScreenImmediate", (@convention(c) () -> Int32).self) != nil,
          "theme", symbol(Look.library, "SLSSetAppearanceThemeLegacy", (@convention(c) (Bool) -> Void).self) != nil)
    exit(0)
}
let toast = mode == "toast"
let stamp = NSTemporaryDirectory() + "adr-panel-closed-" + (["security", "study"].contains(mode) ? "control" : mode)
if !hold, !toast, let d = try? FileManager.default.attributesOfItem(atPath: stamp)[.modificationDate] as? Date, Date().timeIntervalSince(d) < 0.5 { exit(0) }

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let mouse = NSEvent.mouseLocation
let screen = hold ? NSScreen.screens[CommandLine.arguments.contains("--second") ? 1 : 0] : (NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.screens[0])
let panel = Panel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
zoom = min(1.15, (screen.frame.height - 44) / 652)
func finish() {
    if !hold { FileManager.default.createFile(atPath: stamp, contents: nil) }
    NSAnimationContext.runAnimationGroup({ $0.duration = 0.12; panel.animator().alphaValue = 0 }, completionHandler: { exit(0) })
}
let root = mode == "dragon" ? AnyView(Shell(width: z(288)) { Dragon(close: finish) }) : (toast ? AnyView(Shell(width: z(350)) { Toast(icon: CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "timer", title: CommandLine.arguments.count > 3 ? CommandLine.arguments[3] : "", note: CommandLine.arguments.count > 4 ? CommandLine.arguments[4] : "") }) : AnyView(Shell(width: z(364)) { Hub(page: mode, close: finish) }))
let host = NSHostingView(rootView: root)
let size = host.fittingSize
let x = mode == "dragon" ? screen.frame.minX + 8 : (toast ? screen.frame.midX - size.width / 2 : screen.frame.maxX - size.width - 8)
let place = NSRect(x: x, y: screen.frame.maxY - 36 - size.height, width: size.width, height: size.height)
panel.contentView = host
panel.isOpaque = false
panel.backgroundColor = .clear
panel.hasShadow = true
panel.level = .popUpMenu
panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
panel.setFrame(place.offsetBy(dx: 0, dy: 10), display: true)
panel.alphaValue = 0
if toast { panel.orderFrontRegardless() } else { panel.makeKeyAndOrderFront(nil) }
NSAnimationContext.runAnimationGroup { c in
    c.duration = 0.18
    c.timingFunction = CAMediaTimingFunction(name: .easeOut)
    panel.animator().alphaValue = 1
    panel.animator().setFrame(place, display: true)
}
let outside = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { _ in finish() }
let keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in if e.keyCode == 53 { finish(); return nil }; return e }
if toast { DispatchQueue.main.asyncAfter(deadline: .now() + 7) { finish() } }
if hold { DispatchQueue.main.asyncAfter(deadline: .now() + 4) { exit(0) } }
app.run()
