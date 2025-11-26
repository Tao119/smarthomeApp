import Foundation
import SwiftUI

// MARK: - Simple Device Model for MVP
struct Device: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let type: DeviceType
    let googleHomeId: String? // Google Home での Device ID
    var isOn: Bool
    var brightness: Double // 0-100
    var position: Double   // カーテンなどの位置 0-100
    var roomId: String?
    var colorTemperature: Int?
    var temperature: Double?
    var isMatter: Bool = false
    
    // カスタムinitは残すが、Codableに準拠させる
    init(id: String = UUID().uuidString, name: String, type: DeviceType, googleHomeId: String? = nil, roomId: String? = nil, isOn: Bool = false, brightness: Double = 100.0, position: Double = 0.0, colorTemperature: Int? = nil, temperature: Double? = nil, isMatter: Bool = false) {
        self.id = id
        self.name = name
        self.type = type
        self.googleHomeId = googleHomeId
        self.roomId = roomId
        self.isOn = isOn
        self.brightness = brightness
        self.position = position
        self.colorTemperature = colorTemperature
        self.temperature = temperature
        self.isMatter = isMatter
    }
    
    // DeviceResponseから初期化するためのイニシャライザ
    init(from response: DeviceResponse) {
        self.id = response.id
        self.name = response.name
        self.type = DeviceType(rawValue: response.type) ?? .unknown
        self.googleHomeId = response.id
        self.roomId = response.roomHint
        self.isOn = false // デフォルト値
        self.brightness = 100.0 // デフォルト値
        self.position = 0.0 // デフォルト値
        self.colorTemperature = nil
        self.temperature = nil
        self.isMatter = response.traits.contains("action.devices.traits.OnOff") // traitsからMatterデバイスか判定
    }
    
    // Equatable準拠のため
    static func == (lhs: Device, rhs: Device) -> Bool {
        return lhs.id == rhs.id &&
               lhs.name == rhs.name &&
               lhs.type == rhs.type &&
               lhs.googleHomeId == rhs.googleHomeId &&
               lhs.isOn == rhs.isOn &&
               lhs.brightness == rhs.brightness &&
               lhs.position == rhs.position
    }
}

// MARK: - Device Types
enum DeviceType: String, CaseIterable, Codable {
    case light = "light"
    case curtain = "curtain"
    case switch_ = "switch"
    case thermostat = "thermostat"
    case camera = "camera"
    case vacuum = "vacuum"
    case unknown = "unknown"
    
    var displayName: String {
        switch self {
        case .light: return "照明"
        case .curtain: return "カーテン"
        case .switch_: return "スイッチ"
        case .thermostat: return "エアコン"
        case .camera: return "カメラ"
        case .vacuum: return "掃除機"
        case .unknown: return "不明なデバイス"
        }
    }
    
    var icon: String {
        switch self {
        case .light: return "lightbulb.fill"
        case .curtain: return "rectangle.portrait.on.rectangle.portrait.angled"
        case .switch_: return "power"
        case .thermostat: return "thermometer.sun.fill"
        case .camera: return "camera.fill"
        case .vacuum: return "square.3.layers.3d.down.left"
        case .unknown: return "questionmark.circle"
        }
    }
    
    var color: Color {
        switch self {
        case .light: return .yellow
        case .curtain: return .blue
        case .switch_: return .green
        case .thermostat: return .red
        case .camera: return .purple
        case .vacuum: return .indigo
        case .unknown: return .gray
        }
    }
}
