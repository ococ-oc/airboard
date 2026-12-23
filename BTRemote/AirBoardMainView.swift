import BTHIDKit
import SwiftUI

enum AirBoardMode: String, CaseIterable, Identifiable {
    case keyboard, trackpad, presentation, media

    var id: String { rawValue }
    var title: String {
        switch self {
        case .keyboard: return "键盘"
        case .trackpad: return "触控板"
        case .presentation: return "演示"
        case .media: return "媒体"
        }
    }
    var icon: String {
        switch self {
        case .keyboard: return "keyboard"
        case .trackpad: return "cursorarrow"
        case .presentation: return "play.rectangle"
        case .media: return "gamecontroller"
        }
    }
}

struct AirBoardMainView: View {
    let goToSetup: () -> Void

    @Environment(\.hid) private var hid
    @EnvironmentObject private var store: AirBoardStore
    @AppStorage(HIDSettings.developerModeKey) private var developerMode = false
    @State private var mode: AirBoardMode = .keyboard
    @State private var showCustomize = false

    private var connected: Bool { hid.isActive || developerMode }
    private var fullScreenKeyboard: Bool { connected && mode == .keyboard }

    var body: some View {
        VStack(spacing: 0) {
            if !fullScreenKeyboard {
                header
                Divider().background(Color.white.opacity(0.08))
            }
            Group {
                if connected {
                    switch mode {
                    case .keyboard:
                        AirBoardKeyboardView(
                            switchMode: { mode = $0 },
                            openCustomize: { showCustomize = true },
                            goToSetup: goToSetup
                        )
                    case .trackpad:
                        AirBoardTrackpadView()
                    case .presentation:
                        PresentationView()
                    case .media:
                        RemoteView(goToSetup: goToSetup)
                    }
                } else {
                    disconnectedView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if !fullScreenKeyboard {
                modeBar
            }
        }
        .background(AirBoardTheme.background.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showCustomize) {
            CustomizeView()
                .environmentObject(store)
        }
        .onChange(of: hid.isConnected) { isConnected in
            if isConnected { Haptics.tap() }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                        .foregroundStyle(AirBoardTheme.accent)
                    Text("AirBoard")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                }
                HStack(spacing: 5) {
                    Circle()
                        .fill(connected ? AirBoardTheme.online : AirBoardTheme.offline)
                        .frame(width: 7, height: 7)
                    Text(connected ? "蓝牙已就绪" : "等待配对")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            Spacer()
            layoutSwitch
            Button {
                Haptics.tap()
                showCustomize = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(width: 34, height: 30)
                    .background(AirBoardTheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
    }

    private var layoutSwitch: some View {
        HStack(spacing: 2) {
            ForEach(AirBoardLayout.allCases) { item in
                Button {
                    Haptics.tap()
                    store.layout = item
                } label: {
                    Text(item.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(store.layout == item ? .white : .white.opacity(0.55))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(store.layout == item ? AirBoardTheme.accent : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(AirBoardTheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 9))
    }

    private var disconnectedView: some View {
        VStack(spacing: 16) {
            Image(systemName: "bluetooth")
                .font(.system(size: 48))
                .foregroundStyle(AirBoardTheme.accent.opacity(0.8))
            Text("还没有连接设备")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
            Text("在 iPad 的「设置 → 蓝牙」中点击本机的蓝牙名称完成配对，\n配对后即可直接打字、移动光标和翻页。")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
            Button {
                goToSetup()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "gearshape.fill")
                    Text("查看蓝牙名称与配对指引")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(AirBoardTheme.accent)
                .clipShape(Capsule())
            }
            .padding(.top, 4)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var modeBar: some View {
        HStack(spacing: 6) {
            ForEach(AirBoardMode.allCases) { item in
                let active = mode == item
                Button {
                    Haptics.tap()
                    mode = item
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.icon)
                            .font(.system(size: 18, weight: active ? .semibold : .regular))
                        Text(item.title)
                            .font(.caption2.weight(active ? .semibold : .regular))
                    }
                    .foregroundStyle(active ? AirBoardTheme.accent : .white.opacity(0.5))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(active ? AirBoardTheme.accent.opacity(0.14) : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(AirBoardTheme.card)
    }
}

enum AirBoardTheme {
    static let background = Color(red: 0.07, green: 0.08, blue: 0.11)
    static let card = Color.white.opacity(0.08)
    static let cardHighlight = Color.white.opacity(0.14)
    static let accent = Color(red: 1.0, green: 0.48, blue: 0.38)
    static let online = Color(red: 0.30, green: 0.85, blue: 0.55)
    static let offline = Color.gray.opacity(0.6)
    static let text = Color.white
    static let muted = Color.white.opacity(0.55)
}
