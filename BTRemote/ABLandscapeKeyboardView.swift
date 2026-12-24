import BTHIDKit
import SwiftUI
#if os(iOS)
    import UIKit
#endif

// MARK: - 横屏根视图（按横竖屏自动切换）

struct ABLandscapeView: View {
    @EnvironmentObject private var lowEnergy: HIDPeripheral
    @EnvironmentObject private var central: HIDCentral
    @EnvironmentObject private var deviceNames: DeviceNameStore
    @State private var panel: ABPanel = .keyboard
    @State private var showSettings = false
    @State private var showMore = false
    @State private var showSystemKeyboard = false
    @State private var isMacLayout = false

    var body: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            Group {
                if landscape {
                    VStack(spacing: 0) {
                        Group {
                            switch panel {
                            case .keyboard:
                                ABLandscapeKeyboard(showSettings: $showSettings,
                                                    showMore: $showMore,
                                                    isMacLayout: $isMacLayout)
                            case .trackpad: ABLandscapeTrackpadPanel(showSettings: $showSettings)
                            case .presentation: ABLandscapePresentationPanel(showSettings: $showSettings)
                            case .media: ABLandscapeMediaPanel(showSettings: $showSettings)
                            case .numpad: ABLandscapeNumpadPanel(showSettings: $showSettings)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        landscapeBar
                    }
                    .background(ABTheme.bg.ignoresSafeArea())
                } else {
                    AirBoardPanelView()
                }
            }
        }
        .sheet(isPresented: $showSettings) { ABSettingsSheet() }
        .sheet(isPresented: $showMore) { ABMoreSheet(showSettings: $showSettings) }
        .sheet(isPresented: $showSystemKeyboard) { ABSystemKeyboardSheet() }
    }

    private var connectionLabel: String {
        if let name = deviceNames.connectedDisplayName(
            connected: lowEnergy.connectedCentrals,
            inactive: lowEnergy.inactiveCentrals,
            discovered: central.discovered
        ) {
            return "已连接: \(name)"
        }
        return "等待连接 · \(lowEnergy.localName)"
    }

    private var landscapeBar: some View {
        HStack(spacing: 8) {
            ForEach(ABPanel.allCases) { item in
                Button {
                    panel = item
                    Haptics.tap()
                } label: {
                    Group {
                        if item.usesDotsIcon {
                            dotsIcon
                        } else {
                            Image(systemName: item.icon)
                                .font(.system(size: 17, weight: .medium))
                        }
                    }
                    .foregroundColor(ABTheme.ink)
                    .frame(width: 36, height: 38)
                    .background(panel == item ? ABTheme.greenTap : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }

            // Windows / Mac 布局切换
            Button {
                isMacLayout.toggle()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: isMacLayout ? "apple.logo" : "square.grid.2x2.fill")
                        .font(.system(size: 15, weight: .semibold))
                    Text(isMacLayout ? "Mac" : "Windows")
                        .font(.system(size: 16, weight: .semibold))
                        .lineLimit(1)
                        .fixedSize()
                }
                .foregroundColor(ABTheme.ink)
                .padding(.horizontal, 15)
                .padding(.vertical, 8)
                .background(Color(red: 0.937, green: 0.957, blue: 0.925))
                .clipShape(Capsule())
                .fixedSize()
            }
            .buttonStyle(.plain)

            // 更多胶囊（图标式，贴合参考图）
            Button {
                showMore = true
            } label: {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(ABTheme.ink)
                    .frame(width: 42, height: 38)
                    .background(Color(red: 0.937, green: 0.957, blue: 0.925))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            // 系统键盘按钮（仅键盘页显示）
            if panel == .keyboard {
                Button {
                    showSystemKeyboard = true
                } label: {
                    Image(systemName: "keyboard")
                        .font(.system(size: 16))
                        .foregroundColor(ABTheme.ink)
                        .frame(width: 38, height: 38)
                        .background(ABTheme.bg)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(ABTheme.green, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 5) {
                Image(systemName: "bluetooth")
                    .font(.system(size: 14, weight: .semibold))
                Text(connectionLabel)
                    .font(.system(size: 15, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundColor(ABTheme.green)
            .layoutPriority(1)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
    }

    private var dotsIcon: some View {
        VStack(spacing: 2.5) {
            ForEach(0..<3) { _ in
                HStack(spacing: 2.5) {
                    ForEach(0..<3) { _ in
                        Circle().fill(ABTheme.ink).frame(width: 3, height: 3)
                    }
                }
            }
        }
    }
}

// MARK: - 键帽描述

private enum LKeyKind { case white, gray, green }

private struct LItem {
    let label: String
    var top: String? = nil
    var sub: String? = nil
    var kind: LKeyKind = .white
    var weight: CGFloat = 1
    var fontSize: CGFloat = 15
    let action: () -> Void
}

// MARK: - 完整桌面键盘（6 行，Windows / Mac 两套布局）

struct ABLandscapeKeyboard: View {
    @Environment(\.hid) private var hid
    @Binding var showSettings: Bool
    @Binding var showMore: Bool
    @Binding var isMacLayout: Bool
    @State private var sticky: KeyboardModifiers = []
    @State private var caps = false

    var body: some View {
        GeometryReader { geo in
            let gap: CGFloat = 5
            let padX: CGFloat = 14
            let rowH = max(34, (geo.size.height - 8 - gap * 5) / 6)
            let unit = (geo.size.width - padX * 2 - gap * 13) / 14

            VStack(spacing: gap) {
                weightedRow(numberRow, rowH: rowH, gap: gap)
                weightedRow(qRow, rowH: rowH, gap: gap)
                weightedRow(aRow, rowH: rowH, gap: gap)
                weightedRow(zRow, rowH: rowH, gap: gap)
                weightedRow(bottomRow, rowH: rowH, gap: gap)
                HStack(spacing: gap) {
                    Spacer(minLength: 0)
                    LKey(item: LItem(label: "←") { tap(.leftArrow) }, width: unit * 1.06, rowH: rowH)
                    LKey(item: LItem(label: "↓") { tap(.downArrow) }, width: unit * 1.06, rowH: rowH)
                    LKey(item: LItem(label: "→") { tap(.rightArrow) }, width: unit * 1.06, rowH: rowH)
                }
            }
            .padding(.horizontal, padX)
            .padding(.top, 8)
        }
    }

    // MARK: 行定义

    private var numberRow: [LItem] {
        let pairs: [(String, String)] = [
            ("~", "`"), ("!", "1"), ("@", "2"), ("#", "3"), ("$", "4"),
            ("%", "5"), ("^", "6"), ("&", "7"), ("*", "8"), ("(", "9"),
            (")", "0"), ("_", "-"), ("+", "=")
        ]
        var items: [LItem] = pairs.enumerated().map { idx, pair in
            if idx == 0 {
                // 参考图中 ~ 在上、` 在下（主字符为 `）
                return LItem(label: "`", top: "~", fontSize: 16) {
                    sendPair("`", "~")
                }
            }
            return LItem(label: pair.1, top: pair.0, fontSize: 16) {
                sendPair(pair.1, pair.0)
            }
        }
        items.append(LItem(label: isMacLayout ? "⌫" : "Bksp", fontSize: 14) {
            tap(.backspace)
        })
        return items
    }

    private var qRow: [LItem] {
        var items: [LItem] = [
            LItem(label: isMacLayout ? "⇥" : "Tab", fontSize: 14) { tap(.tab) }
        ]
        items += "QWERTYUIOP".map { c in
            LItem(label: String(c)) { sendLetter(String(c)) }
        }
        items += [
            LItem(label: "[", top: "{") { sendPair("[", "{") },
            LItem(label: "]", top: "}") { sendPair("]", "}") },
            LItem(label: "\\", top: "|") { sendPair("\\", "|") }
        ]
        return items
    }

    private var aRow: [LItem] {
        var items: [LItem] = [
            LItem(label: isMacLayout ? "⇧" : "Caps", weight: 1.05, fontSize: 14) {
                caps.toggle()
                Haptics.tap()
            }
        ]
        items += "ASDFGHJKL".map { c in
            LItem(label: String(c)) { sendLetter(String(c)) }
        }
        items += [
            LItem(label: ";", top: ":") { sendPair(";", ":") },
            LItem(label: "'", top: "\"") { sendPair("'", "\"") },
            LItem(label: "↵", kind: .green, weight: 1.05, fontSize: 16) { tap(.return) }
        ]
        return items
    }

    private var zRow: [LItem] {
        var items: [LItem] = [
            LItem(label: isMacLayout ? "⇧" : "Shift", kind: .gray, weight: 1.9, fontSize: 14) {
                toggle(.leftShift)
            }
        ]
        items += "ZXCVBNM".map { c in
            LItem(label: String(c)) { sendLetter(String(c)) }
        }
        items += [
            LItem(label: ",", top: "<") { sendPair(",", "<") },
            LItem(label: ".", top: ">") { sendPair(".", ">") },
            LItem(label: "/", top: "?") { sendPair("/", "?") },
            LItem(label: isMacLayout ? "⇧" : "Shift", kind: .gray, weight: 1.9, fontSize: 14) {
                toggle(.rightShift)
            }
        ]
        return items
    }

    private var bottomRow: [LItem] {
        if isMacLayout {
            return [
                LItem(label: "fn", kind: .gray, weight: 1, fontSize: 14) { Haptics.tap() },
                LItem(label: "≡", kind: .gray, weight: 1) { showMore = true },
                LItem(label: "ctrl", sub: "^", kind: .gray, weight: 1.15, fontSize: 14) { toggle(.leftCtrl) },
                LItem(label: "opt", sub: "⌥", kind: .gray, weight: 1.15, fontSize: 14) { toggle(.leftAlt) },
                LItem(label: "cmd", sub: "⌘", kind: .gray, weight: 1.7, fontSize: 14) { toggle(.leftGUI) },
                LItem(label: "", weight: 4) { tap(.space) },
                LItem(label: "cmd", sub: "⌘", kind: .gray, weight: 1.7, fontSize: 14) { toggle(.rightGUI) },
                LItem(label: "opt", sub: "⌥", kind: .gray, weight: 1.15, fontSize: 14) { toggle(.rightAlt) },
                LItem(label: "↑", weight: 1) { tap(.upArrow) },
                LItem(label: "ctrl", sub: "^", kind: .gray, weight: 1.15, fontSize: 14) { toggle(.rightCtrl) }
            ]
        }
        return [
            LItem(label: "Fn", kind: .gray, weight: 1, fontSize: 14) { Haptics.tap() },
            LItem(label: "≡", kind: .gray, weight: 1) { showMore = true },
            LItem(label: "Ctrl", kind: .gray, weight: 1.15, fontSize: 14) { toggle(.leftCtrl) },
            LItem(label: "Win", kind: .gray, weight: 1.15, fontSize: 14) { toggle(.leftGUI) },
            LItem(label: "Alt", kind: .gray, weight: 1.7, fontSize: 14) { toggle(.leftAlt) },
            LItem(label: "", weight: 4) { tap(.space) },
            LItem(label: "Alt", kind: .gray, weight: 1.7, fontSize: 14) { toggle(.rightAlt) },
            LItem(label: "Win", kind: .gray, weight: 1.15, fontSize: 14) { toggle(.rightGUI) },
            LItem(label: "↑", weight: 1) { tap(.upArrow) },
            LItem(label: "Ctrl", kind: .gray, weight: 1.15, fontSize: 14) { toggle(.rightCtrl) }
        ]
    }

    // MARK: 行渲染

    private func weightedRow(_ items: [LItem], rowH: CGFloat, gap: CGFloat) -> some View {
        GeometryReader { g in
            let total = items.reduce(CGFloat(0)) { $0 + $1.weight }
            let unit = total > 0 ? (g.size.width - gap * CGFloat(items.count - 1)) / total : 0
            HStack(spacing: gap) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    LKey(item: item, width: max(0, unit * item.weight), rowH: rowH)
                }
            }
        }
        .frame(height: rowH)
    }

    // MARK: 按键发送

    private func toggle(_ mod: KeyboardModifiers) {
        if sticky.contains(mod) { sticky.remove(mod) } else { sticky.insert(mod) }
        Haptics.tap()
    }

    private func isShifted() -> Bool {
        sticky.contains(.leftShift) || sticky.contains(.rightShift)
    }

    private func modifiersForChar() -> KeyboardModifiers {
        var m = sticky
        if isShifted() { m.insert(.leftShift) }
        return m
    }

    private func tap(_ key: Keycode) {
        if key == .space {
            sticky = []
            hid.tap(.space)
            Haptics.tap()
            return
        }
        hid.tap(key, modifiers: sticky)
        sticky = []
        Haptics.tap()
    }

    private func sendLetter(_ c: String) {
        guard let ch = c.lowercased().first, let ascii = ch.asciiValue,
              let code = Keycode(rawValue: 0x04 + UInt8(ascii - 97)) else { return }
        let upper = caps || isShifted()
        hid.tap(code, modifiers: modifiersForChar().union(upper ? .leftShift : []))
        sticky = []
        Haptics.tap()
    }

    private func sendPair(_ lower: String, _ upper: String) {
        let ch = (caps || isShifted()) ? upper : lower
        hid.type(Character(ch))
        sticky = []
        Haptics.tap()
    }
}

// MARK: - 横屏键帽

private struct LKey: View {
    let item: LItem
    let width: CGFloat
    let rowH: CGFloat
    @State private var pressed = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(pressed ? ABTheme.greenTap : fill)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(ABTheme.keyStroke, lineWidth: 1))
                .shadow(color: Color.black.opacity(0.06), radius: 1, y: 1)
            if let top = item.top {
                VStack(spacing: 2) {
                    Text(top)
                        .font(.system(size: item.fontSize * 0.66, weight: .regular))
                        .foregroundColor(ABTheme.inkSoft)
                    Text(item.label)
                        .font(.system(size: item.fontSize, weight: .regular))
                        .foregroundColor(ABTheme.ink)
                }
            } else if let sub = item.sub {
                VStack(spacing: 0) {
                    Text(sub)
                        .font(.system(size: item.fontSize * 0.62, weight: .regular))
                        .foregroundColor(ABTheme.inkSoft)
                    Text(item.label)
                        .font(.system(size: item.fontSize, weight: .regular))
                        .foregroundColor(ABTheme.ink)
                }
            } else {
                Text(item.label)
                    .font(.system(size: item.fontSize, weight: .regular))
                    .foregroundColor(item.kind == .green ? .white : ABTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
        .frame(width: width, height: rowH)
        .contentShape(Rectangle())
        // Fire exactly once on touch-down, matching the portrait keys. A plain
        // Button can fire repeatedly on some iOS versions and leave a key stuck.
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !pressed {
                        pressed = true
                        Haptics.tap()
                        item.action()
                    }
                }
                .onEnded { _ in pressed = false }
        )
        .onDisappear { pressed = false }
    }

    private var fill: Color {
        switch item.kind {
        case .white: return ABTheme.keyWhite
        case .gray: return ABTheme.keyGray
        case .green: return ABTheme.green
        }
    }
}
