// GoogleHomeRESTService.swift
// REST APIを使用した代替実装（SDKが使えない場合）

import Foundation

@MainActor
class GoogleHomeRESTService {
    private let baseURL = "https://homegraph.googleapis.com/v1"
    private let tokenManager: GoogleTokenManager
    
    init() {
        self.tokenManager = GoogleTokenManager()
    }
    
    // デバイス一覧を取得（REST API使用）
    func fetchDevicesViaREST() async throws -> [Device] {
        guard let accessToken = tokenManager.getAccessToken() else {
            throw HomeServiceError.unauthenticated
        }
        
        let url = URL(string: "\(baseURL)/devices")!
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw HomeServiceError.connectionFailed("REST API request failed")
        }
        
        // レスポンスをパース
        let devicesResponse = try JSONDecoder().decode(DevicesResponse.self, from: data)
        return devicesResponse.devices.map { Device(from: $0) }
    }
}
