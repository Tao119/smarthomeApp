import Foundation

// MARK: - App Configuration
struct AppConfig {
    
    // MARK: - App Info
    static let appName = "smarthome MVP"
    static let version = "1.0.0"
    static let buildNumber = "1"
    
    // MARK: - Feature Flags
    struct FeatureFlags {
        static let enableGoogleHomeAPI = true
        static let enableMockData = true
        static let enableDebugLogging = true
        static let skipAuthentication = false // テスト用
    }
    
    // MARK: - API Configuration
    struct API {
        static let timeout: TimeInterval = 30.0
        static let retryCount = 3
        static let rateLimitDelay: TimeInterval = 1.0
        
        // Google Home API
        static let googleHomeBaseURL = "https://homegraph.googleapis.com/v1"
        static let smartDeviceManagementURL = "https://smartdevicemanagement.googleapis.com/v1"
    }
    
    // MARK: - UI Configuration
    struct UI {
        static let animationDuration: TimeInterval = 0.3
        static let hapticFeedback = true
        static let autoRefreshInterval: TimeInterval = 30.0
    }
    
    // MARK: - Debug Settings
    struct Debug {
        static let logLevel: LogLevel = .info
        static let mockDelay: TimeInterval = 0.5
        static let simulateErrors = false
        static let showDebugInfo = true
    }
    
    enum LogLevel: String, CaseIterable {
        case verbose = "VERBOSE"
        case debug = "DEBUG"
        case info = "INFO"
        case warning = "WARNING"
        case error = "ERROR"
    }
}

// MARK: - Environment Detection
extension AppConfig {
    
    static var isDebug: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }
    
    static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }
    
    static var shouldUseMockData: Bool {
        return FeatureFlags.enableMockData || isSimulator
    }
}

// MARK: - Logging Utility
class AppLogger {
    
    static let shared = AppLogger()
    private init() {}
    
    func log(_ level: AppConfig.LogLevel, _ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        guard AppConfig.Debug.logLevel.priority <= level.priority else { return }
        
        let fileName = (file as NSString).lastPathComponent
        let timestamp = DateFormatter.logFormatter.string(from: Date())
        
        let logMessage = "\(timestamp) [\(level.rawValue)] \(fileName):\(line) \(function) - \(message)"
        
        print(logMessage)
        
        // 実際のアプリでは、ログファイルやクラッシュレポートサービスに送信
        #if DEBUG
        if AppConfig.Debug.showDebugInfo {
            NotificationCenter.default.post(
                name: .debugLogReceived,
                object: logMessage
            )
        }
        #endif
    }
    
    func info(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.info, message, file: file, function: function, line: line)
    }
    
    func debug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.debug, message, file: file, function: function, line: line)
    }
    
    func warning(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.warning, message, file: file, function: function, line: line)
    }
    
    func error(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.error, message, file: file, function: function, line: line)
    }
}

// MARK: - Extensions
extension AppConfig.LogLevel {
    var priority: Int {
        switch self {
        case .verbose: return 0
        case .debug: return 1
        case .info: return 2
        case .warning: return 3
        case .error: return 4
        }
    }
}

extension DateFormatter {
    static let logFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return formatter
    }()
}

extension Notification.Name {
    static let debugLogReceived = Notification.Name("debugLogReceived")
    static let oauthCallbackReceived = Notification.Name("oauthCallbackReceived")
    static let apiTypeChanged = Notification.Name("apiTypeChanged")
    static let googleTokenUpdated = Notification.Name("googleTokenUpdated")
}

// MARK: - Performance Monitor
class PerformanceMonitor {
    
    static let shared = PerformanceMonitor()
    private init() {}
    
    private var startTimes: [String: Date] = [:]
    
    func startTimer(_ identifier: String) {
        startTimes[identifier] = Date()
        AppLogger.shared.debug("⏱️ Started timer: \(identifier)")
    }
    
    func endTimer(_ identifier: String) -> TimeInterval? {
        guard let startTime = startTimes.removeValue(forKey: identifier) else {
            AppLogger.shared.warning("⚠️ No start time found for timer: \(identifier)")
            return nil
        }
        
        let duration = Date().timeIntervalSince(startTime)
        AppLogger.shared.debug("⏱️ Timer \(identifier) completed in \(String(format: "%.3f", duration))s")
        
        return duration
    }
    
    func measureAsync<T>(_ identifier: String, operation: () async throws -> T) async rethrows -> T {
        startTimer(identifier)
        let result = try await operation()
        _ = endTimer(identifier)
        return result
    }
}

// MARK: - App State Manager
class AppStateManager: ObservableObject {
    
    static let shared = AppStateManager()
    
    @Published var isOnline = true
    @Published var lastAPICall: Date?
    @Published var errorCount = 0
    @Published var totalRequests = 0
    
    private init() {
        startNetworkMonitoring()
    }
    
    private func startNetworkMonitoring() {
        // 実際のアプリでは Network framework を使用
        // 今回は簡略化
        Timer.scheduledTimer(withTimeInterval: 10.0, repeats: true) { _ in
            // ネットワーク状態チェック
            self.checkNetworkStatus()
        }
    }
    
    private func checkNetworkStatus() {
        // 簡易的なネットワークチェック
        guard let url = URL(string: "https://www.google.com") else { return }
        
        URLSession.shared.dataTask(with: url) { _, response, error in
            DispatchQueue.main.async {
                self.isOnline = error == nil && (response as? HTTPURLResponse)?.statusCode == 200
            }
        }.resume()
    }
    
    func recordAPICall(success: Bool) {
        lastAPICall = Date()
        totalRequests += 1
        
        if !success {
            errorCount += 1
        }
        
        AppLogger.shared.info("📊 API Call recorded - Total: \(totalRequests), Errors: \(errorCount)")
    }
}
