import BTHIDKit
import SwiftUI

// MARK: - 按键定义

private enum KeyRole {
    case normal
    case modifier(KeyboardModifiers)
    case shift
    case capsLock
    case settings
}

private struct KeyDef: Identifiable {
    let id = UUID()
    let main: String
    let top: String?
    let char: Character?
    let code: Keycode?
    let weight: CGFloat
    let role: KeyRole
    let repeats: Bool

    init(_ main: String, top: String? = nil, char: Character? = nil, code: Keycode? = nil,
         weight: CGFloat = 1, role: KeyRole = .normal, repeats: Bool = false) {
        self.main = main
        self.top = top
        self.char = char
        self.code = code
        self.weight = weight
        self.role = role
        self.repeats = repeats
    }
}

// MARK: - 全屏键盘

struct AirBoardKeyboardView: View {
    let switchMode: (AirBoardMode) -> Void
    let openCustomize: () -> Void
    let goToSetup: () -> Void

    @Environment(\.hid) private var hid
    @EnvironmentObject private var store: AirBoardStore
    @State private var mods: KeyboardModifiers = []
    @State private var shiftLatched = false
    @State private var capsLock = false
    @State private var pressedKeyID: UUID?
    @StateObject private var repeater = KeyRepeater()

    private var isMac: Bool { store.layout == .mac }

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                keyboardRows(width: geo.size.width)
                    .padding(.horizontal, 8)
                    .padding(.top, 6)
                Spacer(minLength: 0)
                toolBar
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background(AirBoardKeyboardTheme.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onDisappear { repeater.stop() }
    }

    // MARK: 行布局

    private func keyboardRows(width: CGFloat) -> some View {
        let gap: CGFloat = width < 620 ? 4 : 6
        let h: CGFloat = max(34, min(56, (UIScreen.main.bounds.height * 0.12)))
        return VStack(spacing: gap) {
            keyRow(fRow, gap: gap, height: h)
            keyRow(numberRow, gap: gap, height: h)
            keyRow(qRow, gap: gap, height: h)
            keyRow(aRow, gap: gap, height: h)
            keyRow(zRow, gap: gap, height: h)
            bottomBlock(gap: gap, height: h, width: width)
        }
    }

    private func keyRow(_ keys: [KeyDef], gap: CGFloat, height: CGFloat) -> some View {
        GeometryReader { geo in
            let total = keys.reduce(0) { $0 + $1.weight }
            let unit = max(0, (geo.size.width - gap * CGFloat(keys.count - 1)) / total)
            HStack(spacing: gap) {
                ForEach(keys) { key in
                    keyCap(key).frame(width: unit * key.weight, height: height)
                }
            }
        }
        .frame(height: height)
    }

    private func bottomBlock(gap: CGFloat, height: CGFloat, width: CGFloat) -> some View {
        let arrowUnit = max(0, (width - 16 - gap * 13) / 14)
        let arrowWidth = arrowUnit * 3 + gap * 2
        return HStack(spacing: gap) {
            GeometryReader { geo in
                let total = bottomModifiers.reduce(0) { $0 + $1.weight }
                let unit = max(0, (geo.size.width - gap * CGFloat(bottomModifiers.count - 1)) / total)
                HStack(spacing: gap) {
                    ForEach(bottomModifiers) { key in
                        keyCap(key).frame(width: unit * key.weight, height: height)
                    }
                }
            }
            VStack(spacing: gap) {
                HStack(spacing: gap) {
                    Spacer(minLength: 0)
                    keyCap(arrowUp).frame(width: arrowUnit, height: height)
                    Spacer(minLength: 0)
                }
                HStack(spacing: gap) {
                    keyCap(arrowLeft).frame(width: arrowUnit, height: height)
                    keyCap(arrowDown).frame(width: arrowUnit, height: height)
                    keyCap(arrowRight).frame(width: arrowUnit, height: height)
                }
            }
            .frame(width: arrowWidth)
        }
        .frame(height: height * 2 + gap)
    }

    // MARK: 键帽

    private func keyCap(_ key: KeyDef) -> some View {
        let armed = isArmed(key)
        return ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(armed ? AirBoardKeyboardTheme.accent : AirBoardKeyboardTheme.keyFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(armed ? AirBoardKeyboardTheme.accent : AirBoardKeyboardTheme.keyBorder, lineWidth: 1)
                )
            if let top = key.top {
                VStack(spacing: 0) {
                    Text(top)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(armed ? .white : AirBoardKeyboardTheme.secondary)
                    Text(key.main)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.white)
                }
            } else {
                Text(key.main)
                    .font(.system(size: key.main.count > 3 ? 11 : 15, weight: .medium))
                    .foregroundStyle(armed ? .white : .white.opacity(0.92))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if pressedKeyID != key.id {
                        pressedKeyID = key.id
                        Haptics.tap()
                        press(key)
                        if key.repeats { repeater.start(key: key, fire: repeatPress) }
                    }
                }
                .onEnded { _ in
                    pressedKeyID = nil
                    repeater.stop()
                }
        )
    }

    private func isArmed(_ key: KeyDef) -> Bool {
        switch key.role {
        case let .modifier(mod): return mods.contains(mod)
        case .shift: return shiftLatched || mods.contains(.leftShift)
        case .capsLock: return capsLock
        default: return false
        }
    }

    // MARK: 按键发送

    private func press(_ key: KeyDef) {
        switch key.role {
        case let .modifier(mod):
            if mods.contains(mod) { mods.subtract(mod) } else { mods.insert(mod) }
            return
        case .shift:
            shiftLatched.toggle()
            if shiftLatched { mods.insert(.leftShift) } else { mods.remove(.leftShift) }
            return
        case .capsLock:
            capsLock.toggle()
            return
        case .settings:
            openCustomize()
            return
        case .normal:
            break
        }

        let activeShift = shiftLatched || capsLock
        var reports: [KeyboardReport] = []

        if let char = key.char {
            let upper = char.uppercased().first ?? char
            let effective = activeShift ? upper : char
            var extra: KeyboardModifiers = mods
            extra.remove(.leftShift)
            extra.remove(.rightShift)
            reports = HIDInput.keyReports(for: effective, adding: extra)
        } else if let code = key.code {
            reports = HIDInput.keyReports(for: code, modifiers: mods)
        }

        if !reports.isEmpty {
            KeyTypist.shared.send = hid.sendKeyboard
            KeyTypist.shared.enqueue(reports)
        }

        // 普通键按完释放锁存的修饰键（大写锁定除外）
        if shiftLatched {
            shiftLatched = false
            mods.remove(.leftShift)
        }
        mods = []
    }

    private func repeatPress(_ key: KeyDef) {
        guard let code = key.code else { return }
        hid.sendKeyboard(KeyboardReport(modifiers: mods, keys: [code]))
        hid.sendKeyboard(.zero)
    }

    // MARK: 键位表（对照 AirBoard 全屏键盘）

    private var fRow: [KeyDef] {
        var keys: [KeyDef] = [KeyDef("esc", code: .escape)]
        for i in 1 ... 12 {
            keys.append(KeyDef("F\(i)", code: Keycode(rawValue: 0x3A + UInt8(i - 1))!))
        }
        keys.append(KeyDef("⚙", role: .settings))
        return keys
    }

    private var numberRow: [KeyDef] {
        [
            KeyDef("`", top: "~", char: "`"),
            KeyDef("1", top: "!", char: "1"), KeyDef("2", top: "@", char: "2"),
            KeyDef("3", top: "#", char: "3"), KeyDef("4", top: "$", char: "4"),
            KeyDef("5", top: "%", char: "5"), KeyDef("6", top: "^", char: "6"),
            KeyDef("7", top: "&", char: "7"), KeyDef("8", top: "*", char: "8"),
            KeyDef("9", top: "(", char: "9"), KeyDef("0", top: ")", char: "0"),
            KeyDef("-", top: "_", char: "-"), KeyDef("=", top: "+", char: "="),
            KeyDef("⌫", code: .backspace, repeats: true)
        ]
    }

    private var qRow: [KeyDef] {
        [
            KeyDef("⇥", code: .tab, weight: 1.5),
            KeyDef("Q", char: "q"), KeyDef("W", char: "w"), KeyDef("E", char: "e"),
            KeyDef("R", char: "r"), KeyDef("T", char: "t"), KeyDef("Y", char: "y"),
            KeyDef("U", char: "u"), KeyDef("I", char: "i"), KeyDef("O", char: "o"),
            KeyDef("P", char: "p"),
            KeyDef("[", top: "{", char: "["), KeyDef("]", top: "}", char: "]"),
            KeyDef("\\", top: "|", char: "\\", weight: 1.5)
        ]
    }

    private var aRow: [KeyDef] {
        [
            KeyDef("⇪", role: .capsLock, weight: 1.75),
            KeyDef("A", char: "a"), KeyDef("S", char: "s"), KeyDef("D", char: "d"),
            KeyDef("F", char: "f"), KeyDef("G", char: "g"), KeyDef("H", char: "h"),
            KeyDef("J", char: "j"), KeyDef("K", char: "k"), KeyDef("L", char: "l"),
            KeyDef(";", top: ":", char: ";"), KeyDef("'", top: "\"", char: "'"),
            KeyDef("↵", code: .return, weight: 2.25)
        ]
    }

    private var zRow: [KeyDef] {
        [
            KeyDef("⇧", role: .shift, weight: 2.25),
            KeyDef("Z", char: "z"), KeyDef("X", char: "x"), KeyDef("C", char: "c"),
            KeyDef("V", char: "v"), KeyDef("B", char: "b"), KeyDef("N", char: "n"),
            KeyDef("M", char: "m"),
            KeyDef(",", top: "<", char: ","), KeyDef(".", top: ">", char: "."),
            KeyDef("/", top: "?", char: "/"),
            KeyDef("⇧", role: .shift, weight: 2.75)
        ]
    }

    private var bottomModifiers: [KeyDef] {
        if isMac {
            return [
                KeyDef("fn", code: .f1, weight: 1),
                KeyDef("≡", code: .f2, weight: 1),
                KeyDef("ctrl", role: .modifier(.leftCtrl), weight: 1),
                KeyDef("opt", role: .modifier(.leftAlt), weight: 1),
                KeyDef("cmd", role: .modifier(.leftGUI), weight: 1.2),
                KeyDef("space", char: " ", weight: 4.2),
                KeyDef("cmd", role: .modifier(.rightGUI), weight: 1.2),
                KeyDef("opt", role: .modifier(.rightAlt), weight: 1),
                KeyDef("ctrl", role: .modifier(.rightCtrl), weight: 1)
            ]
        } else {
            return [
                KeyDef("fn", code: .f1, weight: 1),
                KeyDef("Win", role: .modifier(.leftGUI), weight: 1),
                KeyDef("ctrl", role: .modifier(.leftCtrl), weight: 1),
                KeyDef("alt", role: .modifier(.leftAlt), weight: 1),
                KeyDef("space", char: " ", weight: 4.2),
                KeyDef("alt", role: .modifier(.rightAlt), weight: 1),
                KeyDef("ctrl", role: .modifier(.rightCtrl), weight: 1),
                KeyDef("≡", code: .f2, weight: 1),
                KeyDef("Win", role: .modifier(.rightGUI), weight: 1)
            ]
        }
    }

    private var arrowUp: KeyDef { KeyDef("↑", code: .upArrow, repeats: true) }
    private var arrowLeft: KeyDef { KeyDef("←", code: .leftArrow, repeats: true) }
    private var arrowDown: KeyDef { KeyDef("↓", code: .downArrow, repeats: true) }
    private var arrowRight: KeyDef { KeyDef("→", code: .rightArrow, repeats: true) }

    // MARK: 底部工具条

    private var toolBar: some View {
        HStack(spacing: 8) {
            toolButton("键盘", icon: "keyboard", active: true) { }
            toolButton("触控板", icon: "hand.point.up.left", active: false) { switchMode(.trackpad) }
            toolButton("演示", icon: "play.rectangle", active: false) { switchMode(.presentation) }
            toolButton("媒体", icon: "gamecontroller", active: false) { switchMode(.media) }
            toolButton("更多", icon: "square.grid.2x2", active: false) { openCustomize() }
            Button {
                Haptics.tap()
                store.layout = isMac ? .win : .mac
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "command")
                        .font(.caption2)
                    Text(isMac ? "Mac" : "Win")
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(AirBoardKeyboardTheme.card)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                Image(systemName: "bluetooth")
                    .foregroundStyle(hid.isConnected ? AirBoardKeyboardTheme.online : .gray)
                Text(hid.isConnected ? "已连接" : "未连接")
                    .font(.caption2)
                    .foregroundStyle(hid.isConnected ? AirBoardKeyboardTheme.online : .gray)
            }
            .onTapGesture { goToSetup() }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(AirBoardKeyboardTheme.bar)
    }

    private func toolButton(_ title: String, icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            if active {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 34)
                    .background(AirBoardKeyboardTheme.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                VStack(spacing: 2) {
                    Image(systemName: icon).font(.system(size: 14))
                    Text(title).font(.system(size: 9))
                }
                .foregroundStyle(.white.opacity(0.7))
                .frame(width: 40, height: 34)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 连发器

@MainActor
private final class KeyRepeater: ObservableObject {
    var active: KeyDef?
    private var task: Task<Void, Never>?

    func start(key: KeyDef, fire: @escaping (KeyDef) -> Void) {
        stop()
        active = key
        task = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 450_000_000)
            while !Task.isCancelled {
                fire(key)
                try? await Task.sleep(nanoseconds: 90_000_000)
            }
            self?.active = nil
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        active = nil
    }
}

// MARK: - 配色

private enum AirBoardKeyboardTheme {
    static let background = Color(red: 0.055, green: 0.06, blue: 0.075)
    static let bar = Color(red: 0.075, green: 0.08, blue: 0.10)
    static let keyFill = Color(red: 0.085, green: 0.095, blue: 0.115)
    static let keyBorder = Color.white.opacity(0.14)
    static let secondary = Color.white.opacity(0.55)
    static let accent = Color(red: 0.05, green: 0.58, blue: 0.54)
    static let online = Color(red: 0.28, green: 0.85, blue: 0.48)
    static let card = Color.white.opacity(0.08)
}
