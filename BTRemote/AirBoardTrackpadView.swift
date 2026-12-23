import BTHIDKit
import SwiftUI

struct AirBoardTrackpadView: View {
    @Environment(\.hid) private var hid
    @AppStorage(AppSettings.touchpadSensitivityKey) private var touchpadSensitivity = AppSettings.defaultPointerSensitivity
    @AppStorage(AppSettings.scrollSensitivityKey) private var scrollSensitivity = AppSettings.defaultScrollSensitivity
    @State private var showSensitivity = false

    var body: some View {
        VStack(spacing: 12) {
            surface
            mouseButtons
            if showSensitivity {
                sensitivityPanel
            }
            hintText
        }
        .padding(14)
    }

    private var surface: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(AirBoardTheme.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(AirBoardTheme.accent.opacity(0.35), lineWidth: 1)
                )
            VStack(spacing: 6) {
                Image(systemName: "hand.point.up.left")
                    .font(.system(size: 26))
                    .foregroundStyle(AirBoardTheme.muted.opacity(0.5))
                Text("在此滑动控制光标")
                    .font(.caption)
                    .foregroundStyle(AirBoardTheme.muted.opacity(0.6))
            }
            #if os(iOS)
                TouchpadView(
                    moveSensitivity: touchpadSensitivity,
                    scrollSensitivity: scrollSensitivity,
                    onMove: { hid.move(dx: $0, dy: $1) },
                    onScroll: { hid.scroll($0) },
                    onLeftClick: { Haptics.tap(); hid.click(.left) },
                    onRightClick: { Haptics.tap(); hid.click(.right) }
                )
            #endif
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .minHeight(180)
    }

    private var mouseButtons: some View {
        HStack(spacing: 8) {
            mouseButton("左键", icon: "cursorarrow", button: .left)
            mouseButton("中键", icon: "circle.fill", button: .middle)
            mouseButton("右键", icon: "cursorarrow.rays", button: .right)
            Button {
                Haptics.tap()
                showSensitivity.toggle()
            } label: {
                VStack(spacing: 3) {
                    Image(systemName: "speedometer").font(.system(size: 15))
                    Text("灵敏度").font(.caption2)
                }
                .foregroundStyle(showSensitivity ? AirBoardTheme.accent : AirBoardTheme.muted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(showSensitivity ? AirBoardTheme.accent.opacity(0.16) : AirBoardTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
    }

    private func mouseButton(_ title: String, icon: String, button: MouseButtons) -> some View {
        HoldButton(
            onPress: { hid.sendMouse(MouseReport(buttons: button)) },
            onRelease: { hid.sendMouse(.zero) },
            background: { AirBoardTheme.card },
            label: {
                VStack(spacing: 3) {
                    Image(systemName: icon).font(.system(size: 15))
                    Text(title).font(.caption2)
                }
                .foregroundStyle(.white)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .frame(height: 52)
    }

    private var sensitivityPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("光标速度").font(.caption).foregroundStyle(AirBoardTheme.muted)
                Spacer()
                Text(String(format: "%.1f×", touchpadSensitivity))
                    .font(.caption2)
                    .foregroundStyle(AirBoardTheme.muted)
            }
            Slider(value: $touchpadSensitivity, in: AppSettings.pointerSensitivityRange, step: 0.1)
                .tint(AirBoardTheme.accent)
            HStack {
                Text("滚动速度").font(.caption).foregroundStyle(AirBoardTheme.muted)
                Spacer()
                Text(String(format: "%.1f×", scrollSensitivity))
                    .font(.caption2)
                    .foregroundStyle(AirBoardTheme.muted)
            }
            Slider(value: $scrollSensitivity, in: AppSettings.scrollSensitivityRange, step: 0.1)
                .tint(AirBoardTheme.accent)
        }
        .padding(12)
        .background(AirBoardTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var hintText: some View {
        Text("单指拖动移动 · 单指点按左键 · 双指点按右键 · 双指拖动滚动")
            .font(.caption2)
            .foregroundStyle(AirBoardTheme.muted)
            .multilineTextAlignment(.center)
    }
}

private extension View {
    func minHeight(_ height: CGFloat) -> some View {
        frame(minHeight: height)
    }
}
