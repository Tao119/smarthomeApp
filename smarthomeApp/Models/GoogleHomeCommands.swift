import Foundation

// MARK: - API Command Support Types
struct APICommand: Codable {
    let command: String
    let params: [String: AnyCodable]
}

struct AnyCodable: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        switch value {
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let dict as [String: Any]:
            let encodableDict = dict.mapValues { AnyCodable($0) }
            try container.encode(encodableDict)
        default:
            try container.encodeNil()
        }
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else {
            value = NSNull()
        }
    }
}

// MARK: - Google Home API Commands
enum HomeAPICommand {
    case onOff(Bool)
    case brightness(Double)
    case thermostatTemperature(Double)
    case openClose(Double)
    case colorTemperature(Double)
    case volume(Double)
    
    var commandName: String {
        switch self {
        case .onOff:
            return "action.devices.commands.OnOff"
        case .brightness:
            return "action.devices.commands.BrightnessAbsolute"
        case .thermostatTemperature:
            return "action.devices.commands.ThermostatTemperatureSetpoint"
        case .openClose:
            return "action.devices.commands.OpenClose"
        case .colorTemperature:
            return "action.devices.commands.ColorAbsolute"
        case .volume:
            return "action.devices.commands.setVolume"
        }
    }
    
    var parameters: [String: Any] {
        switch self {
        case .onOff(let isOn):
            return ["on": isOn]
        case .brightness(let brightness):
            return ["brightness": brightness / 100.0]
        case .thermostatTemperature(let temperature):
            return ["thermostatTemperatureSetpoint": temperature]
        case .openClose(let openPercent):
            return ["openPercent": openPercent]
        case .colorTemperature(let temperature):
            return ["color": ["temperatureK": temperature]]
        case .volume(let volume):
            return ["volumeLevel": volume]
        }
    }
    
    func toAPICommand() -> APICommand {
        switch self {
        case .onOff(let isOn):
            return APICommand(
                command: "action.devices.commands.OnOff",
                params: ["on": AnyCodable(isOn)]
            )
        case .brightness(let brightness):
            return APICommand(
                command: "action.devices.commands.BrightnessAbsolute",
                params: ["brightness": AnyCodable(brightness / 100.0)] // 0-100 を 0-1 に変換
            )
        case .openClose(let openPercent):
            return APICommand(
                command: "action.devices.commands.OpenClose",
                params: ["openPercent": AnyCodable(openPercent)]
            )
        case .thermostatTemperature(let temperature):
            return APICommand(
                command: "action.devices.commands.ThermostatTemperatureSetpoint",
                params: ["thermostatTemperatureSetpoint": AnyCodable(temperature)]
            )
        case .colorTemperature(let temperature):
            return APICommand(
                command: "action.devices.commands.ColorAbsolute",
                params: ["color": AnyCodable(["temperatureK": temperature])]
            )
        case .volume(let volume):
            return APICommand(
                command: "action.devices.commands.setVolume",
                params: ["volumeLevel": AnyCodable(volume)]
            )
        }
    }
}

// MARK: - HomeGraph API Commands
enum HomeGraphCommand {
    case onOff(Bool)
    case brightness(Double)
    case thermostatTemperature(Double)
    case openClose(Double)
    case colorTemperature(Double)
    case volume(Double)
    
    var commandName: String {
        switch self {
        case .onOff:
            return "action.devices.commands.OnOff"
        case .brightness:
            return "action.devices.commands.BrightnessAbsolute"
        case .thermostatTemperature:
            return "action.devices.commands.ThermostatTemperatureSetpoint"
        case .openClose:
            return "action.devices.commands.OpenClose"
        case .colorTemperature:
            return "action.devices.commands.ColorAbsolute"
        case .volume:
            return "action.devices.commands.setVolume"
        }
    }
    
    var parameters: [String: Any] {
        switch self {
        case .onOff(let isOn):
            return ["on": isOn]
        case .brightness(let brightness):
            return ["brightness": brightness / 100.0]
        case .thermostatTemperature(let temperature):
            return ["thermostatTemperatureSetpoint": temperature]
        case .openClose(let openPercent):
            return ["openPercent": openPercent]
        case .colorTemperature(let temperature):
            return ["color": ["temperatureK": temperature]]
        case .volume(let volume):
            return ["volumeLevel": volume]
        }
    }
    
    func toHomeGraphCommand(deviceId: String) -> HomeGraphDeviceCommand {
        let target = HomeGraphDeviceCommand.HomeGraphDeviceTarget(id: deviceId)
        
        let execution = HomeGraphDeviceCommand.HomeGraphExecution(
            command: commandName,
            params: parameters
        )
        
        return HomeGraphDeviceCommand(
            devices: [target],
            execution: [execution]
        )
    }
}

// MARK: - Command Execution Models
struct HomeGraphDeviceCommand: Codable {
    let devices: [HomeGraphDeviceTarget]
    let execution: [HomeGraphExecution]
    
    struct HomeGraphDeviceTarget: Codable {
        let id: String
    }
    
    struct HomeGraphExecution: Codable {
        let command: String
        let params: [String: Any]
        
        init(command: String, params: [String: Any]) {
            self.command = command
            self.params = params
        }
        
        enum CodingKeys: String, CodingKey {
            case command, params
        }
        
        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(command, forKey: .command)
            
            // [String: Any] を JSONSerialization で変換
            let jsonData = try JSONSerialization.data(withJSONObject: params)
            let jsonObject = try JSONSerialization.jsonObject(with: jsonData)
            try container.encode(AnyCodableValue(jsonObject), forKey: .params)
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            command = try container.decode(String.self, forKey: .command)
            
            let anyCodable = try container.decode(AnyCodableValue.self, forKey: .params)
            if let dict = anyCodable.value as? [String: Any] {
                params = dict
            } else {
                params = [:]
            }
        }
    }
}

// MARK: - Helper for Any Codable Values
struct AnyCodableValue: Codable {
    let value: Any
    
    init(_ value: Any) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self) {
            value = string
        } else if let array = try? container.decode([AnyCodableValue].self) {
            value = array.map { $0.value }
        } else if let dictionary = try? container.decode([String: AnyCodableValue].self) {
            value = dictionary.mapValues { $0.value }
        } else {
            value = NSNull()
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        switch value {
        case let bool as Bool:
            try container.encode(bool)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let string as String:
            try container.encode(string)
        case let array as [Any]:
            try container.encode(array.map { AnyCodableValue($0) })
        case let dictionary as [String: Any]:
            try container.encode(dictionary.mapValues { AnyCodableValue($0) })
        default:
            try container.encodeNil()
        }
    }
}

// MARK: - Home API Command Builder
struct HomeAPICommandBuilder {
    
    static func buildExecuteRequest(for device: Device, command: HomeAPICommand) -> HomeAPIExecuteRequest {
        return HomeAPIExecuteRequest(
            requestId: UUID().uuidString,
            inputs: [
                HomeAPIExecuteInput(
                    intent: "action.devices.EXECUTE",
                    payload: HomeAPIExecutePayload(
                        commands: [
                            HomeAPIDeviceCommand(
                                devices: [HomeAPIDeviceTarget(id: device.googleHomeId ?? device.id)],
                                execution: [
                                    HomeAPIExecution(
                                        command: command.commandName,
                                        params: command.parameters
                                    )
                                ]
                            )
                        ]
                    )
                )
            ]
        )
    }
}

// MARK: - Home API Request Models
struct HomeAPIExecuteRequest: Codable {
    let requestId: String
    let inputs: [HomeAPIExecuteInput]
}

struct HomeAPIExecuteInput: Codable {
    let intent: String
    let payload: HomeAPIExecutePayload
}

struct HomeAPIExecutePayload: Codable {
    let commands: [HomeAPIDeviceCommand]
}

struct HomeAPIDeviceCommand: Codable {
    let devices: [HomeAPIDeviceTarget]
    let execution: [HomeAPIExecution]
}

struct HomeAPIDeviceTarget: Codable {
    let id: String
}

struct HomeAPIExecution: Codable {
    let command: String
    let params: [String: Any]
    
    enum CodingKeys: String, CodingKey {
        case command, params
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(command, forKey: .command)
        
        let jsonData = try JSONSerialization.data(withJSONObject: params)
        let jsonObject = try JSONSerialization.jsonObject(with: jsonData)
        try container.encode(AnyCodableValue(jsonObject), forKey: .params)
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        command = try container.decode(String.self, forKey: .command)
        
        let anyCodable = try container.decode(AnyCodableValue.self, forKey: .params)
        if let dict = anyCodable.value as? [String: Any] {
            params = dict
        } else {
            params = [:]
        }
    }
    
    init(command: String, params: [String: Any]) {
        self.command = command
        self.params = params
    }
}
