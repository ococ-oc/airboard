import BTHIDKit
import SwiftUI

struct PresentationView: View {
    @Environment(\.hid) private var hid
    @EnvironmentObject private var store: AirBoardStore
    @State private var elapsed = 0
    @State private var running = false
    @State private var laserActive = false
    @State private var laserPoint: CGPoint = .zero
    @State private var lastTranslation: CGSize = .zero

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                statusRow
                pageButtons
                utilityRow
                laserPad
                shortcutRow
            }
            .padding(14)
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if running { elapsed += 1 }
            }
        }
    }

    private var statusRow: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("演示计时")
                    .font(.caption)
                    .foregroundStyle(AirBoardTheme.muted)
                Text(String(format: "%02d:%02d", elapsed / 60, elapsed % 60))
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }
            Spacer()
            Button {
                Haptics.tap()
                running.toggle()
            } label: {
                Label(running ? "暂停" : "开始", systemImage: running ? "pause.fill" : "play.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(AirBoardTheme.cardHighlight)
                    .clipShape(Capsule())
            }
            Button {
                Haptics.tap()
                elapsed = 0
                running = false
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.75))
                    .frame(width: 30, height: 30)
                    .background(AirBoardTheme.card)
                    .clipShape(Circle())
            }
        }
        .padding(12)
        .background(AirBoardTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var pageButtons: some View {
        HStack(spacing: 12) {
            pageButton(label: "上一页", icon: store.presentationUsesArrows ? "chevron.left" : "chevron.up") {
                turn(forward: false)
            }
            pageButton(label: "下一页", icon: store.presentationUsesArrows ? "chevron.right" : "chevron.down") {
                turn(forward: true)
            }
        }
        .frame(height: 132)
    }

    private func pageButton(label: String, icon: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 30, weight: .semibold))
                Text(label)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AirBoardTheme.accent.opacity(0.22))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(AirBoardTheme.accent.opacity(0.55), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var utilityRow: some View {
        HStack(spacing: 8) {
            utilityButton("翻页方向", icon: "arrow.left.and.right") {
                store.presentationUsesArrows.toggle()
            }
            utilityButton("黑屏", icon: "moon.fill") {
                hid.tap(.b)
            }
            utilityButton("开始放映", icon: "play.rectangle.fill") {
                var mods = store.layout.primaryModifier
                mods.insert(.leftShift)
                hid.sendKeyboard(KeyboardReport(modifiers: mods, keys: [.p]))
                hid.sendKeyboard(.zero)
            }
            utilityButton("退出", icon: "escape") {
                hid.tap(.escape)
            }
        }
    }

    private func utilityButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 16))
                Text(title).font(.caption2)
            }
            .foregroundStyle(.white.opacity(0.85))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(AirBoardTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private var laserPad: some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(laserActive ? Color.red.opacity(0.14) : AirBoardTheme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(laserActive ? Color.red.opacity(0.7) : Color.white.opacity(0.08), lineWidth: 1)
                    )
                VStack(spacing: 6) {
                    Image(systemName: "dot.radiowaves.left.and.right")
                        .font(.system(size: 24))
                        .foregroundStyle(laserActive ? .red : .white.opacity(0.8))
                    Text(laserActive ? "激光笔开启中…" : "按住移动 = 激光笔")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(laserActive ? .red : AirBoardTheme.muted)
                }
                if laserActive {
                    Circle()
                        .fill(Color.red.opacity(0.85))
                        .frame(width: 20, height: 20)
                        .shadow(color: .red, radius: 10)
                        .position(laserPoint)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        laserPoint = value.location
                        if !laserActive {
                            laserActive = true
                            lastTranslation = .zero
                            hid.sendMouse(MouseReport(buttons: .left))
                        }
                        let dx = value.translation.width - lastTranslation.width
                        let dy = value.translation.height - lastTranslation.height
                        lastTranslation = value.translation
                        hid.sendMouse(MouseReport(buttons: .left, dX: HIDInput.clamp(dx), dY: HIDInput.clamp(dy)))
                    }
                    .onEnded { _ in
                        laserActive = false
                        hid.sendMouse(.zero)
                    }
            )
        }
        .frame(height: 118)
    }

    private var shortcutRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("自定义快捷键")
                .font(.caption)
                .foregroundStyle(AirBoardTheme.muted)
            if store.shortcuts.isEmpty {
                Text("暂无，点右上角滑块添加")
                    .font(.caption2)
                    .foregroundStyle(AirBoardTheme.muted)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(store.shortcuts) { item in
                            Button {
                                store.send(item, via: hid)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.displayName)
                                        .font(.caption.weight(.semibold))
                                    Text(store.shortcutLabel(item))
                                        .font(.caption2)
                                        .foregroundStyle(AirBoardTheme.muted)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(AirBoardTheme.card)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func turn(forward: Bool) {
        let key: Keycode
        if store.presentationUsesArrows {
            key = forward ? .rightArrow : .leftArrow
        } else {
            key = forward ? .downArrow : .upArrow
        }
        hid.tap(key)
    }
}
