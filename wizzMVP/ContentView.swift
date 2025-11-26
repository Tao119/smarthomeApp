import SwiftUI

struct ContentView: View {
    @StateObject private var authBridge = AuthServiceBridge.shared
    @State private var skipAuth = false // テスト用フラグ
    
    var body: some View {
        NavigationView {
            Group {
                if authBridge.isAuthenticated || skipAuth {
                    DeviceListView()
                } else {
                    AuthView {
                        // 認証成功時の処理は AuthServiceBridge で管理される
                    }
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("スキップ (テスト)") {
                                skipAuth = true
                            }
                            .font(.caption)
                            .foregroundColor(.orange)
                        }
                    }
                }
            }
        }
        .onAppear {
            print("📱 App started - Auth status: \(authBridge.isAuthenticated)")
        }
    }
}
