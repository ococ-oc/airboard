import BTHIDKit
import Foundation
import SwiftUI

// MARK: - 布局

enum AirBoardLayout: String, CaseIterable, Identifiable {
    case mac
    case win

    var id: String { rawValue }
    var title: String { self == .mac ? "Mac" : "Win" }
    var primaryName: String { self == .mac ? "⌘ Command" : "Ctrl" }
    var secondaryName: String { self == .mac ? "⌥ Option" : "Alt" }

    var primaryModifier: KeyboardModifiers {
        self == .mac ? .leftGUI : .leftCtrl
    }
}

// MARK: - 数据模型

struct ShortcutItem: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var usePrimary: Bool
    var shift: Bool
    var alt: Bool
    var key: String

    var displayName: String {
        name.isEmpty ? key.uppercased() : name
    }
}

struct SnippetItem: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var title: String
    var text: String
}

// MARK: - 按键名映射

enum AirBoardKeys {
    static let selectable: [(String, String)] = [
        ("a", "A"), ("b", "B"), ("c", "C"), ("d", "D"), ("e", "E"), ("f", "F"),
        ("g", "G"), ("h", "H"), ("i", "I"), ("j", "J"), ("k", "K"), ("l", "L"),
        ("m", "M"), ("n", "N"), ("o", "O"), ("p", "P"), ("q", "Q"), ("r", "R"),
        ("s", "S"), ("t", "T"), ("u", "U"), ("v", "V"), ("w", "W"), ("x", "X"),
        ("y", "Y"), ("z", "Z"),
        ("0", "0"), ("1", "1"), ("2", "2"), ("3", "3"), ("4", "4"),
        ("5", "5"), ("6", "6"), ("7", "7"), ("8", "8"), ("9", "9"),
        ("space", "空格"), ("return", "回车"), ("escape", "Esc"), ("tab", "Tab"),
        ("backspace", "退格"), ("f1", "F1"), ("f2", "F2"), ("f3", "F3"), ("f4", "F4"),
        ("f5", "F5"), ("f6", "F6"), ("f7", "F7"), ("f8", "F8"),
        ("f9", "F9"), ("f10", "F10"), ("f11", "F11"), ("f12", "F12"),
        ("leftArrow", "←"), ("rightArrow", "→"), ("upArrow", "↑"), ("downArrow", "↓")
    ]

    static func keycode(for name: String) -> Keycode? {
        if name.count == 1, let scalar = name.unicodeScalars.first?.value {
            if scalar >= 97, scalar <= 122 {
                return Keycode(rawValue: 0x04 + UInt8(scalar - 97))
            }
            if scalar >= 48, scalar <= 57 {
                return Keycode(rawValue: 0x1E + UInt8(scalar - 48))
            }
        }
        switch name {
        case "space": return .space
        case "return": return .return
        case "escape": return .escape
        case "tab": return .tab
        case "backspace": return .backspace
        case "f1": return .f1
        case "f2": return .f2
        case "f3": return .f3
        case "f4": return .f4
        case "f5": return .f5
        case "f6": return .f6
        case "f7": return .f7
        case "f8": return .f8
        case "f9": return .f9
        case "f10": return .f10
        case "f11": return .f11
        case "f12": return .f12
        case "leftArrow": return .leftArrow
        case "rightArrow": return .rightArrow
        case "upArrow": return .upArrow
        case "downArrow": return .downArrow
        default: return nil
        }
    }

    static func label(for name: String) -> String {
        selectable.first { $0.0 == name }?.1 ?? name.uppercased()
    }
}

// MARK: - 持久化状态

@MainActor
final class AirBoardStore: ObservableObject {
    private enum Key {
        static let layout = "airboard.layout"
        static let shortcuts = "airboard.shortcuts"
        static let snippets = "airboard.snippets"
        static let presentationArrows = "airboard.presentationArrows"
    }

    @Published var layout: AirBoardLayout {
        didSet { UserDefaults.standard.set(layout.rawValue, forKey: Key.layout) }
    }
    @Published var shortcuts: [ShortcutItem] {
        didSet { save(shortcuts, forKey: Key.shortcuts) }
    }
    @Published var snippets: [SnippetItem] {
        didSet { save(snippets, forKey: Key.snippets) }
    }
    @Published var presentationUsesArrows: Bool {
        didSet { UserDefaults.standard.set(presentationUsesArrows, forKey: Key.presentationArrows) }
    }

    init() {
        let defaults = UserDefaults.standard
        layout = AirBoardLayout(rawValue: defaults.string(forKey: Key.layout) ?? "") ?? .mac
        presentationUsesArrows = defaults.object(forKey: Key.presentationArrows) as? Bool ?? true
        shortcuts = Self.load(forKey: Key.shortcuts) ?? Self.defaultShortcuts
        snippets = Self.load(forKey: Key.snippets) ?? Self.defaultSnippets
    }

    private static func load<T: Decodable>(forKey key: String) -> [T]? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode([T].self, from: data)
    }

    private func save<T: Encodable>(_ value: [T], forKey key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }

    static let defaultShortcuts: [ShortcutItem] = [
        ShortcutItem(name: "复制", usePrimary: true, shift: false, alt: false, key: "c"),
        ShortcutItem(name: "粘贴", usePrimary: true, shift: false, alt: false, key: "v"),
        ShortcutItem(name: "全选", usePrimary: true, shift: false, alt: false, key: "a"),
        ShortcutItem(name: "保存", usePrimary: true, shift: false, alt: false, key: "s"),
        ShortcutItem(name: "撤销", usePrimary: true, shift: false, alt: false, key: "z"),
        ShortcutItem(name: "截图", usePrimary: true, shift: true, alt: false, key: "4")
    ]

    static let defaultSnippets: [SnippetItem] = [
        SnippetItem(title: "问候", text: "Hello, nice to meet you!"),
        SnippetItem(title: "稍等", text: "Please give me a moment."),
        SnippetItem(title: "感谢", text: "Thank you very much.")
    ]

    func shortcutLabel(_ item: ShortcutItem) -> String {
        var parts: [String] = []
        if item.usePrimary { parts.append(layout == .mac ? "⌘" : "Ctrl") }
        if item.alt { parts.append(layout == .mac ? "⌥" : "Alt") }
        if item.shift { parts.append("⇧") }
        parts.append(AirBoardKeys.label(for: item.key))
        return parts.joined(separator: "+")
    }

    func send(_ item: ShortcutItem, via hid: HIDInput) {
        var mods: KeyboardModifiers = []
        if item.usePrimary { mods.insert(layout.primaryModifier) }
        if item.shift { mods.insert(.leftShift) }
        if item.alt { mods.insert(.leftAlt) }
        guard let key = AirBoardKeys.keycode(for: item.key) else { return }
        Haptics.tap()
        hid.sendKeyboard(KeyboardReport(modifiers: mods, keys: [key]))
        hid.sendKeyboard(.zero)
    }

    func send(_ snippet: SnippetItem, via hid: HIDInput) {
        var reports: [KeyboardReport] = []
        for character in snippet.text {
            reports += HIDInput.keyReports(for: character)
        }
        guard !reports.isEmpty else { return }
        reports.append(.zero)
        Haptics.tap()
        KeyTypist.shared.send = hid.sendKeyboard
        KeyTypist.shared.enqueue(reports)
    }
}
