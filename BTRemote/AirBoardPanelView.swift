import BTHIDKit
import SwiftUI
#if os(iOS)
    import UIKit
#endif

// MARK: - 主题（按 AirBoard 浅绿面板配色）

// 竖屏键盘实测配色（按参考图采样）
private enum ABPortrait {
    static let bg = Color(red: 0.918, green: 0.976, blue: 0.906)        // #EAF9E7
    static let padBg = Color(red: 0.898, green: 0.961, blue: 0.890)     // #E5F5E3
    static let border = Color(red: 0.451, green: 0.592, blue: 0.396)    // #739765
    static let ink = Color(red: 0.094, green: 0.188, blue: 0.055)       // #18300E
    static let inkSoft = Color(red: 0.353, green: 0.463, blue: 0.322)   // #607652
    static let green = Color(red: 0.078, green: 0.478, blue: 0.200)     // #147A33
    static let greenTap = Color(red: 0.816, green: 0.949, blue: 0.671)  // 按下态
    static let keyWhite = Color.white
    static let keyGray = Color(red: 0.847, green: 0.878, blue: 0.812)   // #D8E0CF
    static let keyStroke = Color(red: 0.769, green: 0.831, blue: 0.745) // #C4D4BE
    static let tabActive = Color(red: 0.816, green: 0.949, blue: 0.671) // #D0F2AB
}

enum ABTheme {
    static let bg = Color(red: 0.914, green: 0.969, blue: 0.906)
    static let ink = Color(red: 0.067, green: 0.180, blue: 0.090)
    static let inkSoft = Color(red: 0.294, green: 0.369, blue: 0.298)
    static let green = Color(red: 0.055, green: 0.420, blue: 0.180)
    static let greenTap = Color(red: 0.835, green: 0.935, blue: 0.800)
    static let keyWhite = Color.white
    static let keyGray = Color(red: 0.863, green: 0.898, blue: 0.839)
    static let keyStroke = Color(red: 0.769, green: 0.831, blue: 0.745)
    static let border = Color(red: 0.055, green: 0.420, blue: 0.180)
    static let muted = Color(red: 0.865, green: 0.930, blue: 0.850)
    static let danger = Color(red: 0.710, green: 0.145, blue: 0.115)
    static let tabActive = Color(red: 0.835, green: 0.935, blue: 0.800)
}

enum ABPanel: String, CaseIterable, Identifiable {
    case keyboard, trackpad, presentation, media, numpad

    var id: String { rawValue }

    var title: String {
        switch self {
        case .keyboard: return "键盘"
        case .trackpad: return "触摸板"
        case .presentation: return "演示"
        case .media: return "媒体"
        case .numpad: return "数字键盘"
        }
    }

    var icon: String {
        switch self {
        case .keyboard: return "keyboard"
        case .trackpad: return "hand.point.up.left"
        case .presentation: return "square.and.arrow.up"
        case .media: return "play.circle"
        case .numpad: return "circle.grid.3x3.fill"
        }
    }

    /// 用点阵表现数字键盘九宫格，贴近截图
    var usesDotsIcon: Bool { self == .numpad }
}

// MARK: - 根视图

struct AirBoardPanelView: View {
    @Environment(\.hid) private var hid
    @EnvironmentObject private var lowEnergy: HIDPeripheral
    @EnvironmentObject private var central: HIDCentral
    @EnvironmentObject private var deviceNames: DeviceNameStore
    @State private var panel: ABPanel = .keyboard
    @State private var showSettings = false
    @State private var showSystemKeyboard = false

    var body: some View {
        GeometryReader { geo in
            let gap: CGFloat = 5
            let keyW = max(24, (geo.size.width - 24 - gap * 9) / 10)
            let keyH = keyW / 0.687
            VStack(spacing: 0) {
                topBar
                Group {
                    switch panel {
                    case .keyboard:
                        ABKeyboardPanel(keyW: keyW,
                                        keyH: keyH,
                                        gap: gap,
                                        showSystemKeyboard: $showSystemKeyboard,
                                        showSettings: $showSettings)
                    case .trackpad:
                        ABTrackpadPanel()
                    case .presentation:
                        ABPresentationPanel()
                    case .media:
                        ABMediaPanel()
                    case .numpad:
                        ABNumpadPanel(showSettings: $showSettings)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                bottomBar
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(ABPortrait.bg.ignoresSafeArea())
        .sheet(isPresented: $showSettings) {
            ABSettingsSheet()
        }
        .sheet(isPresented: $showSystemKeyboard) {
            ABSystemKeyboardSheet()
        }
    }

    private var bluetoothLabel: String {
        if let name = deviceNames.connectedDisplayName(
            connected: lowEnergy.connectedCentrals,
            inactive: lowEnergy.inactiveCentrals,
            discovered: central.discovered
        ) {
            return name
        }
        return lowEnergy.localName
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 5) {
                Image(systemName: "bluetooth")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(ABPortrait.green)
                Text(bluetoothLabel)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(ABPortrait.ink)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            if panel == .keyboard {
                Button {
                    showSystemKeyboard = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "keyboard")
                            .font(.system(size: 15, weight: .medium))
                        Text("系统键盘")
                            .font(.system(size: 15, weight: .medium))
                    }
                    .foregroundColor(ABPortrait.ink)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 15)
                    .background(ABPortrait.bg)
                    .overlay(
                        Capsule().stroke(ABPortrait.border, lineWidth: 1.5)
                    )
                }
                .buttonStyle(.plain)
                Color.clear.frame(width: 26)
            }
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundColor(ABPortrait.ink)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 14)
    }

    private var bottomBar: some View {
        HStack(spacing: 0) {
            ForEach(ABPanel.allCases) { item in
                Button {
                    panel = item
                    Haptics.tap()
                } label: {
                    VStack(spacing: 5) {
                        if item.usesDotsIcon {
                            dotsIcon
                                .frame(width: 24, height: 24)
                        } else {
                            Image(systemName: item.icon)
                                .font(.system(size: 21, weight: .medium))
                        }
                        Text(item.title)
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundColor(ABPortrait.ink)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(panel == item ? ABPortrait.tabActive : Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 12)
        .padding(.bottom, 14)
    }

    private var dotsIcon: some View {
        VStack(spacing: 3) {
            ForEach(0..<3) { _ in
                HStack(spacing: 3) {
                    ForEach(0..<3) { _ in
                        Circle().fill(ABPortrait.ink).frame(width: 3.6, height: 3.6)
                    }
                }
            }
        }
    }
}

// MARK: - 通用键帽

private struct ABKey: View {
    let label: String
    var sub: String? = nil
    var kind: ABKeyKind = .white
    var fontSize: CGFloat = 17
    var repeats: Bool = false
    var onPress: () -> Void

    @State private var pressed = false
    @StateObject private var repeater = ABKeyRepeater()

    enum ABKeyKind {
        case white, gray, green, plain
    }

    var body: some View {
        ZStack {
            if kind != .plain {
                RoundedRectangle(cornerRadius: 12)
                    .fill(pressed ? ABPortrait.greenTap : fill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(ABPortrait.keyStroke, lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.06), radius: 1, y: 1)
            }
            if let sub = sub {
                VStack(spacing: 0) {
                    Text(sub)
                        .font(.system(size: fontSize * 0.6, weight: .medium))
                        .foregroundColor(ABPortrait.inkSoft)
                    Text(label)
                        .font(.system(size: fontSize, weight: .regular))
                        .foregroundColor(foreground)
                }
            } else {
                Text(label)
                    .font(.system(size: fontSize, weight: .regular))
                    .foregroundColor(foreground)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        // Fire on touch-down (not touch-up) for snappy response, plus key repeat.
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !pressed {
                        pressed = true
                        Haptics.tap()
                        onPress()
                        if repeats { repeater.start(fire: onPress) }
                    }
                }
                .onEnded { _ in
                    pressed = false
                    repeater.stop()
                }
        )
        .onDisappear { repeater.stop() }
    }

    private var fill: Color {
        switch kind {
        case .white: return ABPortrait.keyWhite
        case .gray: return ABPortrait.keyGray
        case .green: return ABPortrait.green
        case .plain: return .clear
        }
    }

    private var foreground: Color {
        kind == .green ? .white : ABPortrait.ink
    }
}

@MainActor
private final class ABKeyRepeater: ObservableObject {
    private var task: Task<Void, Never>?

    func start(fire: @escaping () -> Void) {
        stop()
        task = Task {
            try? await Task.sleep(nanoseconds: 480_000_000)
            while !Task.isCancelled {
                fire()
                try? await Task.sleep(nanoseconds: 95_000_000)
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }
}

// MARK: - 键盘面板

struct ABKeyboardPanel: View {
    @Environment(\.hid) private var hid
    @EnvironmentObject private var store: AirBoardStore
    let keyW: CGFloat
    let keyH: CGFloat
    let gap: CGFloat
    @Binding var showSystemKeyboard: Bool
    @Binding var showSettings: Bool
    @State private var symbols = false
    @State private var sticky: KeyboardModifiers = []
    @State private var capsLock = false
    @State private var lastShiftTap: Date = .distantPast
    @State private var showMore = false
    @AppStorage(AppSettings.touchpadSensitivityKey) private var pointerSensitivity = AppSettings.defaultPointerSensitivity
    @AppStorage(AppSettings.scrollSensitivityKey) private var scrollSensitivity = AppSettings.defaultScrollSensitivity

    private var isMac: Bool { store.layout == .mac }
    private var contentW: CGFloat { keyW * 10 + gap * 9 }

    private let rows: [[String]] = [
        ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"],
        ["A", "S", "D", "F", "G", "H", "J", "K", "L"],
        ["Z", "X", "C", "V", "B", "N", "M"]
    ]
    private let numberRow: [(String, String)] = [
        ("1", "!"), ("2", "@"), ("3", "#"), ("4", "$"), ("5", "%"),
        ("6", "^"), ("7", "&"), ("8", "*"), ("9", "("), ("0", ")")
    ]
    private let symbolRow: [(String, String)] = [
        ("-", "_"), ("=", "+"), ("[", "{"), ("]", "}"),
        ("\\", "|"), (";", ":"), ("'", "\""), ("`", "~")
    ]
    private let punctRow: [(String, String)] = [
        (",", "<"), (".", ">"), ("/", "?")
    ]

    var body: some View {
        GeometryReader { geo in
            // 键盘区高度固定由 keyH 推导；触摸板吃掉顶栏与键盘之间的全部剩余高度，
            // 保证鼠标模拟区尽可能大，不会被压缩塌陷。
            let spacing: CGFloat = 14
            let keysH = keyH * 5 + gap * 4
            let padH = max(160, geo.size.height - keysH - spacing)
            VStack(spacing: spacing) {
                touchpadArea
                    .frame(width: geo.size.width, height: padH)
                keysArea
                    .frame(width: geo.size.width, height: keysH, alignment: .top)
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 0)
        .sheet(isPresented: $showMore) { ABMoreSheet(showSettings: $showSettings) }
    }

    private var touchpadArea: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26)
                .fill(ABPortrait.padBg)
                .overlay(
                    RoundedRectangle(cornerRadius: 26)
                        .stroke(ABPortrait.border, lineWidth: 1.5)
                )
            ABTouchSurface(
                onMove: { dx, dy in
                    let k = 0.4 + pointerSensitivity * 0.2
                    hid.move(dx: HIDInput.clamp(dx * k), dy: HIDInput.clamp(dy * k))
                },
                onTap: { hid.click(.left) },
                onRightTap: { hid.click(.right) },
                onScroll: { dy in
                    hid.scroll(HIDInput.clamp(dy * (0.4 + scrollSensitivity * 0.8)))
                }
            )
            VStack(spacing: 10) {
                Text("单指滑动移动 · 轻点单击")
                    .font(.system(size: 19))
                    .foregroundColor(ABPortrait.inkSoft)
                Text("双指轻点右键 · 双指滑动滚动")
                    .font(.system(size: 19))
                    .foregroundColor(ABPortrait.inkSoft)
            }
            .multilineTextAlignment(.center)
            .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: 键盘区（全部由 keyW / keyH 推导，避免 SwiftUI 弹性压缩塌陷）

    private var keysArea: some View {
        VStack(spacing: gap) {
            functionRow
            if symbols {
                numberKeyRow
                symbolKeyRow
                punctKeyRow
            } else {
                qKeyRow
                aKeyRow
                zKeyRow
            }
            bottomKeyRow
        }
    }

    private func rowUnit(_ weights: [CGFloat]) -> CGFloat {
        let total = weights.reduce(0, +)
        return (contentW - gap * CGFloat(weights.count - 1)) / total
    }

    private func k(_ label: String,
                   _ width: CGFloat,
                   _ fontSize: CGFloat = 17,
                   kind: ABKey.ABKeyKind = .white,
                   sub: String? = nil,
                   repeats: Bool = false,
                   action: @escaping () -> Void) -> some View {
        ABKey(label: label, sub: sub, kind: kind, fontSize: fontSize, repeats: repeats, onPress: action)
            .frame(width: width, height: keyH)
    }

    private var functionRow: some View {
        let u = rowUnit([1.42, 1.42, 1.55, 1.55, 1.55, 1.42, 1.69])
        return HStack(spacing: gap) {
            k("Esc", u * 1.42, 15) { tap(.escape) }
            k("Tab", u * 1.42, 15) { tap(.tab) }
            modKey(isMac ? "⌃" : "Ctrl", mod: .leftCtrl, width: u * 1.55)
            modKey(isMac ? "⌥" : "Alt", mod: .leftAlt, width: u * 1.55)
            modKey(isMac ? "⌘" : "Win", mod: .leftGUI, width: u * 1.55)
            k("Fn", u * 1.42, 15, kind: .gray) {
                store.layout = isMac ? .win : .mac
                Haptics.tap()
            }
            k("More", u * 1.69, 15, kind: .gray) { showMore = true }
        }
    }

    private var qKeyRow: some View {
        HStack(spacing: gap) {
            ForEach(rows[0], id: \.self) { c in
                k(c, keyW, 17, repeats: true) { sendLetter(c) }
            }
        }
    }

    private var aKeyRow: some View {
        HStack(spacing: gap) {
            ForEach(rows[1], id: \.self) { c in
                k(c, keyW, 17, repeats: true) { sendLetter(c) }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var zKeyRow: some View {
        let u = rowUnit([1.54, 1, 1, 1, 1, 1, 1, 1, 1.54])
        return HStack(spacing: gap) {
            k(capsLock ? "⇪" : "Shift", u * 1.54, 16, kind: shiftActive ? .green : .gray) {
                toggleShift()
            }
            ForEach(rows[2], id: \.self) { c in
                k(c, u, 17, repeats: true) { sendLetter(c) }
            }
            k("⌫", u * 1.54, 16, repeats: true) { tap(.backspace) }
        }
    }

    private var numberKeyRow: some View {
        HStack(spacing: gap) {
            ForEach(numberRow, id: \.0) { pair in
                k(pair.0, keyW, 14, sub: pair.1) {
                    sendChar(shiftActive ? pair.1 : pair.0)
                    releaseShift()
                }
            }
        }
    }

    private var symbolKeyRow: some View {
        let w = (contentW - gap * 7) / 8
        return HStack(spacing: gap) {
            ForEach(symbolRow, id: \.0) { pair in
                k(pair.0, w, 14, sub: pair.1) {
                    sendChar(shiftActive ? pair.1 : pair.0)
                    releaseShift()
                }
            }
        }
    }

    private var punctKeyRow: some View {
        let u = rowUnit([1, 1, 1, 1.54, 1, 1, 1])
        return HStack(spacing: gap) {
            ForEach(punctRow, id: \.0) { pair in
                k(pair.0, u, 14, sub: pair.1) {
                    sendChar(shiftActive ? pair.1 : pair.0)
                    releaseShift()
                }
            }
            k("⌫", u * 1.54, 16, repeats: true) { tap(.backspace) }
            k("←", u, 16, repeats: true) { tap(.leftArrow) }
            k("↓", u, 16, repeats: true) { tap(.downArrow) }
            k("→", u, 16, repeats: true) { tap(.rightArrow) }
        }
    }

    private var bottomKeyRow: some View {
        let u = rowUnit([1.74, 1.12, 4.88, 1.12, 1.94])
        return HStack(spacing: gap) {
            k(symbols ? "ABC" : "123", u * 1.74, 15, kind: .gray) {
                symbols.toggle()
                Haptics.tap()
            }
            if symbols {
                k("↑", u * 1.12, 16, repeats: true) { tap(.upArrow) }
            } else {
                k(",", u * 1.12, 17) { sendChar(",") }
            }
            k("Space", u * 4.88, 17, repeats: true) { tap(.space) }
            if symbols {
                k("⇧", u * 1.12, 16, kind: shiftActive ? .green : .gray) { toggleShift() }
            } else {
                k(".", u * 1.12, 17) { sendChar(".") }
            }
            k("Return", u * 1.94, 15, kind: .green) { tap(.return) }
        }
    }

    private var shiftActive: Bool {
        capsLock || sticky.contains(.leftShift) || sticky.contains(.rightShift)
    }

    private func toggleShift() {
        let now = Date()
        if now.timeIntervalSince(lastShiftTap) < 0.35 {
            capsLock.toggle()
            sticky.remove(.leftShift)
            sticky.remove(.rightShift)
            lastShiftTap = .distantPast
        } else {
            if capsLock {
                capsLock = false
            } else if sticky.contains(.leftShift) {
                sticky.remove(.leftShift)
            } else {
                sticky.insert(.leftShift)
            }
            lastShiftTap = now
        }
        Haptics.tap()
    }

    private func modKey(_ title: String, mod: KeyboardModifiers, width: CGFloat) -> some View {
        let active = sticky.contains(mod)
        return k(title, width, 15, kind: active ? .green : .gray) {
            if sticky.contains(mod) {
                sticky.remove(mod)
            } else {
                sticky.insert(mod)
            }
            Haptics.tap()
        }
    }

    private func tap(_ key: Keycode, keepModifiers: Bool = false) {
        var mods = sticky
        if capsLock { mods.insert(.leftShift) }
        hid.tap(key, modifiers: mods)
        if !keepModifiers { clearSticky() }
    }

    private func sendLetter(_ c: String) {
        let upper = shiftActive
        let text = upper ? c.uppercased() : c.lowercased()
        guard let first = text.first else { return }
        let extra = sticky.subtracting([.leftShift, .rightShift])
        for report in HIDInput.keyReports(for: first, adding: extra) {
            hid.sendKeyboard(report)
        }
        releaseShift()
    }

    private func sendChar(_ c: String) {
        guard let first = c.first else { return }
        let extra = sticky.subtracting([.leftShift, .rightShift])
        for report in HIDInput.keyReports(for: first, adding: extra) {
            hid.sendKeyboard(report)
        }
        releaseShift()
    }

    private func releaseShift() {
        if !capsLock {
            sticky.remove(.leftShift)
            sticky.remove(.rightShift)
        }
        // Ctrl / Alt / Win stay sticky only for special keys; normal chars clear them
        sticky = []
    }

    private func clearSticky() {
        sticky = []
    }
}

// MARK: - 触摸板面板

struct ABTrackpadPanel: View {
    @Environment(\.hid) private var hid
    @State private var showButtons = true
    @AppStorage(AppSettings.touchpadSensitivityKey) private var pointerSensitivity = AppSettings.defaultPointerSensitivity
    @AppStorage(AppSettings.scrollSensitivityKey) private var scrollSensitivity = AppSettings.defaultScrollSensitivity

    var body: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 30)
                .fill(LinearGradient(colors: [ABTheme.bg, ABTheme.muted, ABTheme.bg],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(
                    RoundedRectangle(cornerRadius: 30)
                        .stroke(ABTheme.border, lineWidth: 1.5)
                )
            ABTouchSurface(
                onMove: { dx, dy in
                    let k = 0.4 + pointerSensitivity * 0.2
                    hid.move(dx: HIDInput.clamp(dx * k), dy: HIDInput.clamp(dy * k))
                },
                onTap: { hid.click(.left) },
                onRightTap: { hid.click(.right) },
                onScroll: { dy in
                    hid.scroll(HIDInput.clamp(dy * (0.4 + scrollSensitivity * 0.8)))
                }
            )
            if showButtons {
                HStack(spacing: 12) {
                    Button {
                        hid.click(.left)
                        Haptics.tap()
                    } label: {
                        Text("左键")
                            .font(.system(size: 22, weight: .medium))
                            .foregroundColor(ABTheme.ink)
                            .frame(maxWidth: .infinity, minHeight: 62)
                            .background(ABTheme.keyWhite)
                            .clipShape(RoundedRectangle(cornerRadius: 28))
                            .overlay(
                                RoundedRectangle(cornerRadius: 28)
                                    .stroke(ABTheme.keyStroke, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    Button {
                        hid.click(.right)
                        Haptics.tap()
                    } label: {
                        Text("右键")
                            .font(.system(size: 22, weight: .medium))
                            .foregroundColor(ABTheme.ink)
                            .frame(maxWidth: .infinity, minHeight: 62)
                            .background(ABTheme.keyWhite)
                            .clipShape(RoundedRectangle(cornerRadius: 28))
                            .overlay(
                                RoundedRectangle(cornerRadius: 28)
                                    .stroke(ABTheme.keyStroke, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
        .padding(.bottom, 4)
    }
}

// MARK: - 演示面板

struct ABPresentationPanel: View {
    @Environment(\.hid) private var hid
    @State private var page = 1

    var body: some View {
        VStack(spacing: 0) {
            Text("Mac 和 Windows 上的 PowerPoint 预设快捷键。")
                .font(.system(size: 17))
                .foregroundColor(ABPortrait.inkSoft)
                .padding(.top, 6)
                .padding(.bottom, 36)

            HStack(alignment: .bottom) {
                Spacer()
                VStack(spacing: 12) {
                    Button {
                        hid.tapRaw(0x4B) // PageUp
                        page = max(1, page - 1)
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 24, weight: .medium))
                            .foregroundColor(ABTheme.ink)
                            .frame(width: 92, height: 92)
                            .background(ABTheme.greenTap)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    Text("上一页").font(.system(size: 20)).foregroundColor(ABTheme.ink)
                }
                Spacer(minLength: 14)
                VStack(spacing: 12) {
                    Button {
                        hid.tapRaw(0x4E) // PageDown
                        page += 1
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 38, weight: .medium))
                            .foregroundColor(.white)
                            .frame(width: 150, height: 150)
                            .background(ABTheme.green)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    Text("下一页").font(.system(size: 20)).foregroundColor(ABTheme.ink)
                }
                Spacer()
            }
            .padding(.bottom, 44)

            HStack(spacing: 12) {
                actionButton("开始", icon: "play.rectangle", color: ABTheme.greenTap) {
                    hid.tap(.f5)
                }
                actionButton("黑屏", icon: "rectangle.slash", color: ABTheme.greenTap) {
                    hid.tap(.b)
                }
                actionButton("结束", icon: "stop.fill", color: ABTheme.danger, iconColor: .white) {
                    hid.tap(.escape)
                }
            }
            .padding(.bottom, 36)

            VStack(spacing: 12) {
                Button {
                    hid.tapRaw(0x4A) // Home
                    page = 1
                } label: {
                    Image(systemName: "chevron.left.to.line")
                        .font(.system(size: 30, weight: .medium))
                        .foregroundColor(ABTheme.ink)
                        .frame(maxWidth: 215, minHeight: 72)
                        .background(ABTheme.greenTap)
                        .clipShape(RoundedRectangle(cornerRadius: 22))
                }
                .buttonStyle(.plain)
                Text("第一页").font(.system(size: 20)).foregroundColor(ABTheme.ink)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
    }

    private func actionButton(_ title: String, icon: String, color: Color,
                              iconColor: Color = ABTheme.ink, action: @escaping () -> Void) -> some View {
        VStack(spacing: 10) {
            Button(action: action) {
                Image(systemName: icon)
                    .font(.system(size: 30, weight: .medium))
                    .foregroundColor(iconColor)
                    .frame(maxWidth: .infinity, minHeight: 74)
                    .background(color)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .buttonStyle(.plain)
            Text(title).font(.system(size: 20)).foregroundColor(ABTheme.ink)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 媒体面板

struct ABMediaPanel: View {
    @Environment(\.hid) private var hid
    @State private var subTab = 0
    private let tabs = ["媒体遥控", "阅读翻页", "视频滚动"]

    var body: some View {
        VStack(spacing: 0) {
            // 子标签
            HStack(spacing: 0) {
                ForEach(0..<tabs.count, id: \.self) { i in
                    Button {
                        subTab = i
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: i == 0 ? "play.circle" : (i == 1 ? "book.open" : "hand.draw"))
                                .font(.system(size: 24))
                            Text(tabs[i]).font(.system(size: 18))
                        }
                        .foregroundColor(ABTheme.ink)
                        .frame(maxWidth: .infinity, minHeight: 74)
                        .background(subTab == i ? ABTheme.keyWhite : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(6)
            .background(ABTheme.muted)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .padding(.horizontal, 14)
            .padding(.top, 4)

            Spacer(minLength: 20)

            if subTab == 0 {
                mediaRemote
            } else if subTab == 1 {
                readingPager
            } else {
                videoScroll
            }
            Spacer()
        }
    }

    private var mediaRemote: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom) {
                Spacer()
                roundButton("上一曲", icon: "backward.end.fill", size: 100, color: ABTheme.greenTap) {
                    hid.tap(consumer: .scanPrev)
                }
                Spacer(minLength: 12)
                roundButton("播放/暂停", icon: "play.fill", size: 165, color: ABTheme.green, iconColor: .white) {
                    hid.tap(consumer: .playPause)
                }
                Spacer(minLength: 12)
                roundButton("下一曲", icon: "forward.end.fill", size: 100, color: ABTheme.greenTap) {
                    hid.tap(consumer: .scanNext)
                }
                Spacer()
            }
            .padding(.bottom, 46)

            HStack(spacing: 12) {
                rectButton("降低音量", icon: "speaker.wave.1") { hid.tap(consumer: .volumeDown) }
                rectButton("静音", icon: "speaker.slash") { hid.tap(consumer: .mute) }
                rectButton("提高音量", icon: "speaker.wave.2") { hid.tap(consumer: .volumeUp) }
            }
            .padding(.bottom, 24)
        }
    }

    private var readingPager: some View {
        VStack(spacing: 34) {
            HStack(spacing: 22) {
                rectButton("上一页", icon: "chevron.left") { hid.tap(.leftArrow) }
                rectButton("下一页", icon: "chevron.right") { hid.tap(.rightArrow) }
            }
            HStack(spacing: 22) {
                rectButton("回到开头", icon: "chevron.left.to.line") { hid.tapRaw(0x4A) }
                rectButton("全屏阅读", icon: "arrow.up.left.and.arrow.down.right") { hid.tap(.f11) }
            }
        }
        .padding(.horizontal, 18)
    }

    private var videoScroll: some View {
        VStack(spacing: 30) {
            HStack(spacing: 22) {
                rectButton("向下滚动", icon: "arrow.down") { hid.scroll(-36) }
                rectButton("向上滚动", icon: "arrow.up") { hid.scroll(36) }
            }
            HStack(spacing: 22) {
                rectButton("播放/暂停", icon: "play.fill") { hid.tap(consumer: .playPause) }
                rectButton("静音", icon: "speaker.slash") { hid.tap(consumer: .mute) }
            }
        }
        .padding(.horizontal, 18)
    }

    private func roundButton(_ title: String, icon: String, size: CGFloat, color: Color,
                             iconColor: Color = ABTheme.ink, action: @escaping () -> Void) -> some View {
        VStack(spacing: 12) {
            Button(action: action) {
                Image(systemName: icon)
                    .font(.system(size: size * 0.24, weight: .medium))
                    .foregroundColor(iconColor)
                    .frame(width: size, height: size)
                    .background(color)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            Text(title).font(.system(size: 19)).foregroundColor(ABTheme.ink)
        }
    }

    private func rectButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 10) {
            Button(action: action) {
                Image(systemName: icon)
                    .font(.system(size: 27, weight: .medium))
                    .foregroundColor(ABTheme.ink)
                    .frame(maxWidth: .infinity, minHeight: 76)
                    .background(ABTheme.greenTap)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .buttonStyle(.plain)
            Text(title).font(.system(size: 18)).foregroundColor(ABTheme.ink)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 数字键盘面板

struct ABNumpadPanel: View {
    @Environment(\.hid) private var hid
    @Binding var showSettings: Bool
    @State private var showMore = false

    private let gap: CGFloat = 7
    private let toolHeight: CGFloat = 56

    var body: some View {
        GeometryReader { geo in
            let w = (geo.size.width - gap * 3) / 4
            let totalH = min(geo.size.height - 24, toolHeight + gap + 5 * (w * 1.05) + 4 * gap)
            let h = (totalH - toolHeight - gap - 4 * gap) / 5
            let cols = 4

            ZStack(alignment: .topLeading) {
                // 工具行
                toolKey("•••", x: 0, y: 0, w: w, h: toolHeight, plain: true) { showMore = true }
                toolKey("→|", x: 1, y: 0, w: w, h: toolHeight) { hid.tapRaw(0x4B) }
                toolKey("⌫", x: 2, y: 0, w: w, h: toolHeight) { hid.tap(.backspace) }
                toolKey("⚙", x: 3, y: 0, w: w, h: toolHeight, plain: true) { showSettings = true }

                // 数字区（y 从 toolHeight + gap 开始）
                let base = toolHeight + gap
                key("Num Lock", raw: 0x53, x: 0, y: base, w: w, h: h, fontSize: 17)
                key("÷", raw: 0x54, x: 1, y: base, w: w, h: h)
                key("×", raw: 0x55, x: 2, y: base, w: w, h: h)
                key("−", raw: 0x56, x: 3, y: base, w: w, h: h)

                key("7", raw: 0x5F, x: 0, y: base + (h + gap), w: w, h: h)
                key("8", raw: 0x60, x: 1, y: base + (h + gap), w: w, h: h)
                key("9", raw: 0x61, x: 2, y: base + (h + gap), w: w, h: h)
                key("+", raw: 0x57, x: 3, y: base + (h + gap), w: w, h: h * 2 + gap)

                key("4", raw: 0x5C, x: 0, y: base + 2 * (h + gap), w: w, h: h)
                key("5", raw: 0x5D, x: 1, y: base + 2 * (h + gap), w: w, h: h)
                key("6", raw: 0x5E, x: 2, y: base + 2 * (h + gap), w: w, h: h)

                key("1", raw: 0x59, x: 0, y: base + 3 * (h + gap), w: w, h: h)
                key("2", raw: 0x5A, x: 1, y: base + 3 * (h + gap), w: w, h: h)
                key("3", raw: 0x5B, x: 2, y: base + 3 * (h + gap), w: w, h: h)
                key("↵", raw: 0x58, x: 3, y: base + 3 * (h + gap), w: w, h: h * 2 + gap,
                    kind: .green, fontSize: 30)

                key("0", raw: 0x62, x: 0, y: base + 4 * (h + gap), w: w * 2 + gap, h: h)
                key(".", raw: 0x63, x: 2, y: base + 4 * (h + gap), w: w, h: h)
            }
            .frame(width: CGFloat(cols) * w + gap * 3, height: totalH)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .padding(.horizontal, 12)
        .sheet(isPresented: $showMore) { ABMoreSheet(showSettings: $showSettings) }
    }

    private func toolKey(_ label: String, x: Int, y: CGFloat, w: CGFloat, h: CGFloat,
                         plain: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                if !plain {
                    RoundedRectangle(cornerRadius: 13)
                        .fill(ABTheme.keyWhite)
                        .overlay(RoundedRectangle(cornerRadius: 13).stroke(ABTheme.keyStroke, lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.06), radius: 1, y: 1)
                }
                Text(label)
                    .font(.system(size: 21))
                    .foregroundColor(plain ? ABTheme.green : ABTheme.ink)
            }
            .frame(width: w, height: h)
        }
        .buttonStyle(.plain)
        .position(x: CGFloat(x) * (w + gap) + w / 2, y: y + h / 2)
    }

    private func key(_ label: String, raw: UInt8, x: Int, y: CGFloat, w: CGFloat, h: CGFloat,
                     kind: ABKey.ABKeyKind = .white, fontSize: CGFloat = 30) -> some View {
        Button {
            hid.tapRaw(raw)
            Haptics.tap()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 13)
                    .fill(kind == .green ? ABTheme.green : ABTheme.keyWhite)
                    .overlay(RoundedRectangle(cornerRadius: 13).stroke(ABTheme.keyStroke, lineWidth: 1))
                    .shadow(color: Color.black.opacity(0.06), radius: 1, y: 1)
                Text(label)
                    .font(.system(size: fontSize))
                    .foregroundColor(kind == .green ? .white : ABTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(width: w, height: h)
        }
        .buttonStyle(.plain)
        .position(x: CGFloat(x) * (w + gap) + w / 2, y: y + h / 2)
    }
}

// MARK: - 系统键盘 / 更多 / 设置

struct ABSystemKeyboardSheet: View {
    @Environment(\.hid) private var hid
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var sentLength = 0

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 12) {
                Text("用 iPhone 系统键盘输入，内容会实时发送到已配对的 iPad（仅支持英文、数字与符号）。")
                    .font(.system(size: 14))
                    .foregroundColor(ABPortrait.inkSoft)
                TextField("在这里输入…", text: $text)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()
                    #if os(iOS)
                        .textInputAutocapitalization(.never)
                    #endif
                Spacer()
            }
            .padding()
            .background(ABTheme.bg)
            .navigationTitle("系统键盘")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .onChange(of: text) { newValue in
            if newValue.count > sentLength {
                let added = String(newValue.dropFirst(sentLength))
                for ch in added { hid.type(ch) }
            }
            sentLength = newValue.count
        }
    }
}

struct ABMoreSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.hid) private var hid
    @EnvironmentObject private var store: AirBoardStore
    @AppStorage(AppSettings.touchpadSensitivityKey) private var pointerSensitivity = AppSettings.defaultPointerSensitivity
    @AppStorage(AppSettings.scrollSensitivityKey) private var scrollSensitivity = AppSettings.defaultScrollSensitivity
    @Binding var showSettings: Bool

    var body: some View {
        NavigationView {
            List {
                Section("快捷操作") {
                    Button {
                        sendCombo("c", primary: true)
                    } label: { Label("复制", systemImage: "doc.on.doc") }
                    Button {
                        sendCombo("v", primary: true)
                    } label: { Label("粘贴", systemImage: "doc.on.clipboard") }
                    Button {
                        sendCombo("a", primary: true)
                    } label: { Label("全选", systemImage: "select.all") }
                    Button {
                        sendCombo("z", primary: true)
                    } label: { Label("撤销", systemImage: "arrow.uturn.backward") }
                }
                Section("键盘布局") {
                    Picker("布局", selection: $store.layout) {
                        Text("Windows").tag(AirBoardLayout.win)
                        Text("Mac").tag(AirBoardLayout.mac)
                    }
                    .pickerStyle(.segmented)
                }
                Section("触控板") {
                    VStack(alignment: .leading) {
                        Text("指针速度 \(pointerSensitivity, specifier: "%.1f")")
                        Slider(value: $pointerSensitivity, in: AppSettings.pointerSensitivityRange, step: 0.5)
                    }
                    VStack(alignment: .leading) {
                        Text("滚动速度 \(scrollSensitivity, specifier: "%.1f")")
                        Slider(value: $scrollSensitivity, in: AppSettings.scrollSensitivityRange, step: 0.5)
                    }
                }
                Section {
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { showSettings = true }
                    } label: {
                        Label("自定义快捷键与文本片段", systemImage: "command.square")
                    }
                }
            }
            .navigationTitle("更多")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func sendCombo(_ key: String, primary: Bool) {
        guard let first = key.first else { return }
        let mods: KeyboardModifiers = primary ? store.layout.primaryModifier : []
        for report in HIDInput.keyReports(for: first, adding: mods) {
            hid.sendKeyboard(report)
        }
        dismiss()
    }
}

struct ABSettingsSheet: View {
    @EnvironmentObject private var deviceNames: DeviceNameStore
    @State private var deviceLabel: String = ""
    @State private var showCustomize = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("已连接设备名称")
                        .font(.headline)
                    TextField("自动识别（推荐留空）", text: $deviceLabel)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                    Text("填写被控 iPad 的蓝牙名称；留空则自动读取已连接设备名或设备别名。")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(14)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                Button {
                    showCustomize = true
                } label: {
                    HStack {
                        Image(systemName: "slider.horizontal.3")
                        Text("自定义快捷键与文本片段")
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .font(.body)
                    .padding(14)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)

                Spacer()
            }
            .padding()
            .navigationTitle("设置")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $showCustomize) { CustomizeView() }
        .onAppear { deviceLabel = deviceNames.displayOverride }
        .onChange(of: deviceLabel) { deviceNames.setDisplayOverride($0) }
    }
}

// MARK: - 通用工具

private extension HIDInput {
    func tapRaw(_ raw: UInt8, modifiers: KeyboardModifiers = []) {
        guard let key = Keycode(rawValue: raw) else { return }
        tap(key, modifiers: modifiers)
    }
}

// MARK: - 触摸板手势视图

#if os(iOS)
private struct ABTouchSurface: UIViewRepresentable {
    var onMove: (CGFloat, CGFloat) -> Void
    var onTap: () -> Void
    var onRightTap: () -> Void
    var onScroll: (CGFloat) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onMove: onMove, onTap: onTap, onRightTap: onRightTap, onScroll: onScroll)
    }

    func makeUIView(context: Context) -> SurfaceView {
        let view = SurfaceView()
        view.coordinator = context.coordinator
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = true
        return view
    }

    func updateUIView(_ uiView: SurfaceView, context: Context) {
        uiView.coordinator = context.coordinator
    }

    final class Coordinator {
        let onMove: (CGFloat, CGFloat) -> Void
        let onTap: () -> Void
        let onRightTap: () -> Void
        let onScroll: (CGFloat) -> Void
        var last: [ObjectIdentifier: CGPoint] = [:]
        var moved = false
        var maxTouches = 1

        init(onMove: @escaping (CGFloat, CGFloat) -> Void,
             onTap: @escaping () -> Void,
             onRightTap: @escaping () -> Void,
             onScroll: @escaping (CGFloat) -> Void) {
            self.onMove = onMove
            self.onTap = onTap
            self.onRightTap = onRightTap
            self.onScroll = onScroll
        }
    }

    final class SurfaceView: UIView {
        var coordinator: Coordinator!

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            for t in touches {
                coordinator.last[ObjectIdentifier(t)] = t.location(in: self)
            }
            coordinator.maxTouches = max(coordinator.maxTouches, touches.count)
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            let fingers = coordinator.last.count
            for t in touches {
                let id = ObjectIdentifier(t)
                let cur = t.location(in: self)
                let prev = coordinator.last[id] ?? cur
                let dx = cur.x - prev.x
                let dy = cur.y - prev.y
                if abs(dx) + abs(dy) > 1 { coordinator.moved = true }
                if fingers >= 2 {
                    coordinator.onScroll(dy)
                } else {
                    coordinator.onMove(dx, dy)
                }
                coordinator.last[id] = cur
            }
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            let endingCount = touches.count
            let totalBefore = coordinator.last.count
            let wasTap = !coordinator.moved && totalBefore == endingCount
            for t in touches {
                coordinator.last.removeValue(forKey: ObjectIdentifier(t))
            }
            if wasTap {
                if coordinator.maxTouches >= 2 { coordinator.onRightTap() }
                else { coordinator.onTap() }
                Haptics.tap()
            }
            if coordinator.last.isEmpty {
                coordinator.moved = false
                coordinator.maxTouches = 1
            }
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            for t in touches { coordinator.last.removeValue(forKey: ObjectIdentifier(t)) }
            if coordinator.last.isEmpty {
                coordinator.moved = false
                coordinator.maxTouches = 1
            }
        }
    }
}
#else
private struct ABTouchSurface: View {
    var onMove: (CGFloat, CGFloat) -> Void
    var onTap: () -> Void
    var onRightTap: () -> Void
    var onScroll: (CGFloat) -> Void
    var body: some View { Color.clear }
}
#endif
