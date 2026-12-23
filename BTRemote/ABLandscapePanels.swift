import BTHIDKit
import SwiftUI
#if os(iOS)
    import UIKit
#endif

// MARK: - 横屏专用 4 个面板（按横屏截图还原）
// 横屏键盘在 ABLandscapeKeyboardView.swift；横屏触摸板复用 ABTrackpadPanel

private extension HIDInput {
    func abRawTap(_ raw: UInt8) {
        guard let key = Keycode(rawValue: raw) else { return }
        tap(key)
    }
}

// MARK: 横屏触摸板（大触摸板 + 底部左键/右键 + 右上齿轮）

struct ABLandscapeTrackpadPanel: View {
    @Binding var showSettings: Bool

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ABTrackpadPanel()
            Button {
                showSettings = true
                Haptics.tap()
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 28))
                    .foregroundColor(ABTheme.ink)
                    .frame(width: 48, height: 48)
                    .padding(.trailing, 12)
                    .padding(.top, 4)
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: 横屏演示（3 列 x 2 行大块按钮）

struct ABLandscapePresentationPanel: View {
    @Environment(\.hid) private var hid
    @Binding var showSettings: Bool

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                Text("Mac 和 Windows 上的 PowerPoint 预设快捷键。")
                    .font(.system(size: clamp(geo.size.width * 0.016, 14, 22)))
                    .foregroundColor(ABTheme.inkSoft)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
                    .padding(.bottom, geo.size.height * 0.03)

                let gap: CGFloat = 16
                let colW = (geo.size.width - 40 - gap * 2) / 3
                let rowH = (geo.size.height - 78 - gap) / 2

                HStack(spacing: gap) {
                    VStack(spacing: gap) {
                        demoButton("上一页", fill: ABTheme.greenTap, height: rowH) {
                            hid.abRawTap(0x4B) // PageUp
                        }
                        demoButton("黑屏", fill: ABTheme.keyWhite, height: rowH) {
                            hid.tap(.b)
                        }
                    }
                    VStack(spacing: gap) {
                        demoButton("开始", fill: ABTheme.keyWhite, height: rowH) {
                            hid.tap(.f5)
                        }
                        demoButton("结束", fill: ABTheme.danger, textColor: .white, height: rowH) {
                            hid.tap(.escape)
                        }
                    }
                    VStack(spacing: gap) {
                        demoButton("下一页", fill: ABTheme.greenTap, height: rowH) {
                            hid.abRawTap(0x4E) // PageDown
                        }
                        demoButton("第一页", fill: ABTheme.keyWhite, height: rowH) {
                            hid.abRawTap(0x4A) // Home
                        }
                    }
                }
                .frame(width: colW * 3 + gap * 2)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 20)
                Spacer(minLength: 0)
            }
            .overlay(alignment: .topTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 26))
                        .foregroundColor(ABTheme.ink)
                        .frame(width: 44, height: 44)
                        .padding(.trailing, 14)
                        .padding(.top, 2)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func demoButton(_ title: String, fill: Color, textColor: Color = ABTheme.ink,
                            height: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 22)
                    .fill(fill)
                    .overlay(RoundedRectangle(cornerRadius: 22).stroke(ABTheme.keyStroke, lineWidth: 1))
                    .shadow(color: Color.black.opacity(0.05), radius: 1, y: 1)
                Text(title)
                    .font(.system(size: clamp(height * 0.22, 18, 34)))
                    .foregroundColor(textColor)
            }
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
        }
        .buttonStyle(.plain)
    }

    private func clamp(_ v: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat {
        max(lo, min(hi, v))
    }
}

// MARK: 横屏媒体（3 子标签 + 3 列 x 2 行方块大按钮）

struct ABLandscapeMediaPanel: View {
    @Environment(\.hid) private var hid
    @Binding var showSettings: Bool
    @State private var subTab = 0
    private let tabs = ["媒体遥控", "阅读翻页", "视频滚动"]

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    ForEach(Array(tabs.enumerated()), id: \.offset) { idx, tab in
                        Button {
                            subTab = idx
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: idx == 0 ? "play.circle" : (idx == 1 ? "book.open" : "hand.draw"))
                                    .font(.system(size: clamp(geo.size.height * 0.045, 18, 30)))
                                Text(tab)
                                    .font(.system(size: clamp(geo.size.height * 0.032, 14, 22)))
                            }
                            .foregroundColor(ABTheme.ink)
                            .frame(maxWidth: .infinity, minHeight: geo.size.height * 0.15)
                            .background(subTab == idx ? ABTheme.keyWhite : Color.clear)
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                        }
                        .buttonStyle(.plain)
                    }
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 26))
                            .foregroundColor(ABTheme.ink)
                            .frame(width: 48, height: 48)
                    }
                    .buttonStyle(.plain)
                }
                .padding(8)
                .background(ABTheme.muted)
                .clipShape(RoundedRectangle(cornerRadius: 22))
                .padding(.horizontal, 16)
                .padding(.top, 4)

                Spacer(minLength: 12)

                let gap: CGFloat = 16
                let rowH = (geo.size.height * 0.74 - gap) / 2

                if subTab == 0 {
                    HStack(spacing: gap) {
                        VStack(spacing: gap) {
                            mediaButton("—", title: "降低音量", fill: ABTheme.keyWhite, height: rowH) {
                                hid.tap(consumer: .volumeDown)
                            }
                            mediaButton("speaker.slash", title: "静音", fill: ABTheme.keyWhite, height: rowH) {
                                hid.tap(consumer: .mute)
                            }
                        }
                        VStack(spacing: gap) {
                            mediaButton("backward.end.fill", title: "上一曲", fill: ABTheme.keyWhite, height: rowH) {
                                hid.tap(consumer: .scanPrev)
                            }
                            mediaButton("play.fill", title: "播放/暂停", fill: ABTheme.greenTap, height: rowH) {
                                hid.tap(consumer: .playPause)
                            }
                        }
                        VStack(spacing: gap) {
                            mediaButton("+", title: "提高音量", fill: ABTheme.keyWhite, height: rowH) {
                                hid.tap(consumer: .volumeUp)
                            }
                            mediaButton("forward.end.fill", title: "下一曲", fill: ABTheme.keyWhite, height: rowH) {
                                hid.tap(consumer: .scanNext)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                } else if subTab == 1 {
                    HStack(spacing: gap) {
                        mediaButton("chevron.left", title: "上一页", fill: ABTheme.keyWhite, height: rowH) { hid.tap(.leftArrow) }
                        mediaButton("chevron.right", title: "下一页", fill: ABTheme.greenTap, height: rowH) { hid.tap(.rightArrow) }
                        mediaButton("chevron.left.to.line", title: "回到开头", fill: ABTheme.keyWhite, height: rowH) { hid.abRawTap(0x4A) }
                    }
                    .padding(.horizontal, 16)
                } else {
                    HStack(spacing: gap) {
                        mediaButton("arrow.down", title: "向下滚动", fill: ABTheme.keyWhite, height: rowH) { hid.scroll(-36) }
                        mediaButton("play.fill", title: "播放/暂停", fill: ABTheme.greenTap, height: rowH) { hid.tap(consumer: .playPause) }
                        mediaButton("arrow.up", title: "向上滚动", fill: ABTheme.keyWhite, height: rowH) { hid.scroll(36) }
                    }
                    .padding(.horizontal, 16)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func mediaButton(_ icon: String, title: String, fill: Color,
                             height: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(fill)
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(ABTheme.keyStroke.opacity(fill == .white ? 1 : 0), lineWidth: 1))
                VStack(spacing: height * 0.08) {
                    if icon == "—" || icon == "+" {
                        Text(icon)
                            .font(.system(size: clamp(height * 0.18, 22, 40), weight: .medium))
                            .foregroundColor(ABTheme.ink)
                    } else {
                        Image(systemName: icon)
                            .font(.system(size: clamp(height * 0.16, 20, 36), weight: .medium))
                            .foregroundColor(ABTheme.ink)
                    }
                    Text(title)
                        .font(.system(size: clamp(height * 0.115, 15, 26)))
                        .foregroundColor(ABTheme.ink)
                }
            }
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
        }
        .buttonStyle(.plain)
    }

    private func clamp(_ v: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat {
        max(lo, min(hi, v))
    }
}

// MARK: 横屏数字键盘（右侧/左侧停靠 + 拖动提示）

struct ABLandscapeNumpadPanel: View {
    @Environment(\.hid) private var hid
    @Binding var showSettings: Bool
    @State private var showMore = false
    @State private var onRight = true
    private let gap: CGFloat = 9

    var body: some View {
        GeometryReader { geo in
            let totalW = min(geo.size.width * 0.32, 360)
            let colW = (totalW - gap * 3) / 4
            let toolH: CGFloat = 56
            let availH = geo.size.height - 30
            let maxKeyH = (availH - toolH - gap - gap * 4) / 5
            let keyH = min(colW * 1.18, maxKeyH)
            let numH = toolH + gap + keyH * 5 + gap * 4
            let pad = numpad(totalW: totalW, colW: colW, keyH: keyH, toolH: toolH)

            HStack(spacing: 0) {
                if !onRight { pad }
                Spacer(minLength: 0)
                dockHint
                    .frame(maxWidth: .infinity)
                Spacer(minLength: 0)
                if onRight { pad }
            }
            .frame(height: numH)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .padding(.horizontal, 14)
        .sheet(isPresented: $showMore) { ABMoreSheet(showSettings: $showSettings) }
    }

    private var dockHint: some View {
        VStack(spacing: 22) {
            Image(systemName: "arrow.left.and.right")
                .font(.system(size: 30, weight: .medium))
                .foregroundColor(ABTheme.ink)
            Text("拖动把手，将数字键盘停靠在左侧或右侧。")
                .font(.system(size: 20))
                .foregroundColor(ABTheme.inkSoft)
                .multilineTextAlignment(.center)
            HStack(spacing: 16) {
                dockButton("靠左", active: !onRight) { onRight = false }
                dockButton("靠右", active: onRight) { onRight = true }
            }
        }
        .padding(.bottom, 20)
    }

    private func dockButton(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 20))
                .foregroundColor(ABTheme.ink)
                .frame(width: 110, height: 56)
                .background(active ? ABTheme.keyWhite : Color.clear)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(ABTheme.keyStroke, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func numpad(totalW: CGFloat, colW: CGFloat, keyH: CGFloat, toolH: CGFloat) -> some View {
        let base = toolH + gap
        ZStack(alignment: .topLeading) {
            numTool("•••", x: 0, colW: colW, w: colW, h: toolH, plain: true) { showMore = true }
            numTool("→|", x: 1, colW: colW, w: colW, h: toolH) { hid.abRawTap(0x4B) }
            numTool("⌫", x: 2, colW: colW, w: colW, h: toolH) { hid.tap(.backspace) }
            numTool("⚙", x: 3, colW: colW, w: colW, h: toolH, plain: true) { showSettings = true }

            numKey("Num Lock", raw: 0x53, x: 0, y: base, colW: colW, w: colW, h: keyH, fontSize: 17)
            numKey("÷", raw: 0x54, x: 1, y: base, colW: colW, w: colW, h: keyH)
            numKey("×", raw: 0x55, x: 2, y: base, colW: colW, w: colW, h: keyH)
            numKey("−", raw: 0x56, x: 3, y: base, colW: colW, w: colW, h: keyH)

            numKey("7", raw: 0x5F, x: 0, y: base + (keyH + gap), colW: colW, w: colW, h: keyH)
            numKey("8", raw: 0x60, x: 1, y: base + (keyH + gap), colW: colW, w: colW, h: keyH)
            numKey("9", raw: 0x61, x: 2, y: base + (keyH + gap), colW: colW, w: colW, h: keyH)
            numKey("+", raw: 0x57, x: 3, y: base + (keyH + gap), colW: colW, w: colW, h: keyH * 2 + gap)

            numKey("4", raw: 0x5C, x: 0, y: base + 2 * (keyH + gap), colW: colW, w: colW, h: keyH)
            numKey("5", raw: 0x5D, x: 1, y: base + 2 * (keyH + gap), colW: colW, w: colW, h: keyH)
            numKey("6", raw: 0x5E, x: 2, y: base + 2 * (keyH + gap), colW: colW, w: colW, h: keyH)

            numKey("1", raw: 0x59, x: 0, y: base + 3 * (keyH + gap), colW: colW, w: colW, h: keyH)
            numKey("2", raw: 0x5A, x: 1, y: base + 3 * (keyH + gap), colW: colW, w: colW, h: keyH)
            numKey("3", raw: 0x5B, x: 2, y: base + 3 * (keyH + gap), colW: colW, w: colW, h: keyH)
            numKey("↵", raw: 0x58, x: 3, y: base + 3 * (keyH + gap), colW: colW, w: colW, h: keyH * 2 + gap,
                   kind: .green, fontSize: 30)

            numKey("0", raw: 0x62, x: 0, y: base + 4 * (keyH + gap), colW: colW, w: colW * 2 + gap, h: keyH)
            numKey(".", raw: 0x63, x: 2, y: base + 4 * (keyH + gap), colW: colW, w: colW, h: keyH)
        }
        .frame(width: totalW, height: base + keyH * 5 + gap * 4)
    }

    private func numTool(_ label: String, x: Int, colW: CGFloat, w: CGFloat, h: CGFloat,
                         plain: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                if !plain {
                    RoundedRectangle(cornerRadius: 13)
                        .fill(ABTheme.keyWhite)
                        .overlay(RoundedRectangle(cornerRadius: 13).stroke(ABTheme.keyStroke, lineWidth: 1))
                        .shadow(color: Color.black.opacity(0.05), radius: 1, y: 1)
                }
                Text(label)
                    .font(.system(size: 21))
                    .foregroundColor(plain ? ABTheme.green : ABTheme.ink)
            }
            .frame(width: w, height: h)
        }
        .buttonStyle(.plain)
        .position(x: CGFloat(x) * (colW + gap) + w / 2, y: h / 2)
    }

    private func numKey(_ label: String, raw: UInt8, x: Int, y: CGFloat, colW: CGFloat, w: CGFloat, h: CGFloat,
                        kind: NPKind = .white, fontSize: CGFloat = 30) -> some View {
        Button {
            hid.abRawTap(raw)
            Haptics.tap()
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 13)
                    .fill(kind == .green ? ABTheme.green : ABTheme.keyWhite)
                    .overlay(RoundedRectangle(cornerRadius: 13).stroke(ABTheme.keyStroke, lineWidth: 1))
                    .shadow(color: Color.black.opacity(0.05), radius: 1, y: 1)
                Text(label)
                    .font(.system(size: fontSize))
                    .foregroundColor(kind == .green ? .white : ABTheme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(width: w, height: h)
        }
        .buttonStyle(.plain)
        .position(x: CGFloat(x) * (colW + gap) + w / 2, y: y + h / 2)
    }

    private enum NPKind { case white, green }
}
