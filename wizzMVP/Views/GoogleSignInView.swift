import SwiftUI
import GoogleSignIn

struct GoogleSignInView: View {
    @StateObject private var signInService = GoogleSignInService.shared
    @StateObject private var googleHomeService = GoogleHomeService()
    @State private var showingDeviceList = false
    @State private var isConnecting = false
    @State private var errorMessage: String?
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                // Header
                VStack(spacing: 16) {
                    Image(systemName: "house.circle.fill")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)
                    
                    Text("Wizz Smart Home")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Google Homeデバイスを制御")
                        .font(.headline)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 40)
                
                Spacer()
                
                // Sign In Status
                if let user = signInService.currentUser {
                    signedInView(user: user)
                } else {
                    signInButton
                }
                
                Spacer()
                
                // Footer
                VStack(spacing: 8) {
                    Text("Google Home APIs for iOS")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("750M+ デバイス対応")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(.bottom, 20)
            }
            .padding()
            .navigationBarHidden(true)
            .alert("エラー", isPresented: .constant(errorMessage != nil)) {
                Button("OK") {
                    errorMessage = nil
                }
            } message: {
                Text(errorMessage ?? "")
            }
            .fullScreenCover(isPresented: $showingDeviceList) {
                DeviceListView()
            }
        }
    }
    
    // MARK: - Sign In Button
    private var signInButton: some View {
        VStack(spacing: 16) {
            Button(action: {
                Task {
                    await signInWithGoogle()
                }
            }) {
                HStack {
                    Image(systemName: "globe")
                        .imageScale(.large)
                    
                    Text("Sign in with Google")
                        .fontWeight(.medium)
                }
                .foregroundColor(.white)
                .frame(width: 280, height: 50)
                .background(Color.blue)
                .cornerRadius(10)
            }
            
            Text("Google Sign-Inが必要です")
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }
    
    // MARK: - Signed In View
    private func signedInView(user: GIDGoogleUser) -> some View {
        VStack(spacing: 20) {
            // User Info
            VStack(spacing: 8) {
                if let imageURL = user.profile?.imageURL(withDimension: 100) {
                    AsyncImage(url: imageURL) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                    } placeholder: {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                    }
                    .frame(width: 60, height: 60)
                    .clipShape(Circle())
                }
                
                Text(user.profile?.name ?? "ユーザー")
                    .font(.headline)
                
                Text(user.profile?.email ?? "")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // Connect Button
            Button(action: {
                Task {
                    await connectToGoogleHome()
                }
            }) {
                HStack {
                    if isConnecting {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "house.fill")
                    }
                    
                    Text(isConnecting ? "接続中..." : "Google Homeに接続")
                        .fontWeight(.medium)
                }
                .foregroundColor(.white)
                .frame(width: 280, height: 50)
                .background(isConnecting ? Color.gray : Color.green)
                .cornerRadius(10)
            }
            .disabled(isConnecting)
            
            // Sign Out Button
            Button(action: {
                signOut()
            }) {
                Text("サインアウト")
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
    }
    
    // MARK: - Methods
    private func signInWithGoogle() async {
        do {
            try await signInService.signIn()
            print("✅ Google Sign-In successful")
        } catch {
            errorMessage = "サインインに失敗しました: \(error.localizedDescription)"
            print("❌ Sign-In error: \(error)")
        }
    }
    
    private func connectToGoogleHome() async {
        isConnecting = true
        errorMessage = nil
        
        do {
            try await googleHomeService.connect()
            print("✅ Connected to Google Home")
            
            // 接続成功したらデバイスリストを表示
            await MainActor.run {
                showingDeviceList = true
            }
        } catch {
            await MainActor.run {
                errorMessage = "接続に失敗しました: \(error.localizedDescription)"
            }
            print("❌ Connection error: \(error)")
        }
        
        isConnecting = false
    }
    
    private func signOut() {
        signInService.signOut()
        showingDeviceList = false
    }
}

// MARK: - Preview
struct GoogleSignInView_Previews: PreviewProvider {
    static var previews: some View {
        GoogleSignInView()
    }
}
