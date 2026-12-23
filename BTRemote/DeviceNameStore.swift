import BTHIDKit
import Combine
import Foundation

@MainActor
final class DeviceNameStore: ObservableObject {
    @Published private var names: [String: String]
    @Published var displayOverride: String = UserDefaults.standard.string(forKey: "airboardConnectedDeviceLabel") ?? ""

    private static let overrideKey = "airboardConnectedDeviceLabel"

    init() {
        names = UserDefaults.standard.dictionary(forKey: AppSettings.deviceNamesKey) as? [String: String] ?? [:]
    }

    func name(for id: UUID) -> String? {
        names[id.uuidString]
    }

    func setName(_ name: String, for id: UUID) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            names.removeValue(forKey: id.uuidString)
        } else {
            names[id.uuidString] = trimmed
        }
        UserDefaults.standard.set(names, forKey: AppSettings.deviceNamesKey)
    }

    func setDisplayOverride(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        displayOverride = trimmed
        if trimmed.isEmpty {
            UserDefaults.standard.removeObject(forKey: Self.overrideKey)
        } else {
            UserDefaults.standard.set(trimmed, forKey: Self.overrideKey)
        }
    }

    /// 当前已连接设备（iPad）的显示名：手动设置 > 设备别名 > 扫描名 > UUID 短码
    func connectedDisplayName(connected: Set<UUID>, inactive: Set<UUID>,
                              discovered: [DiscoveredPeripheral]) -> String? {
        if !displayOverride.isEmpty { return displayOverride }
        guard let uuid = connected.first(where: { !inactive.contains($0) }) ?? connected.first else { return nil }
        if let alias = name(for: uuid) { return alias }
        if let found = discovered.first(where: { $0.id == uuid && $0.isNamed }) { return found.name }
        return String(uuid.uuidString.suffix(6))
    }

    func clear() {
        names = [:]
        displayOverride = ""
        UserDefaults.standard.removeObject(forKey: AppSettings.deviceNamesKey)
        UserDefaults.standard.removeObject(forKey: Self.overrideKey)
    }
}
