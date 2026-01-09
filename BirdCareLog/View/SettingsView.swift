import SwiftUI
import WebKit
import Combine

struct SettingsView: View {
    @EnvironmentObject var dataManager: DataManager
    @AppStorage("theme") private var theme: String = "dark"
    @AppStorage("notificationsEnabled") private var notificationsEnabled = true
    @State var showPrivacy = false
    
    var body: some View {
        NavigationView {
            Form {
                Picker("Theme", selection: $theme) {
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                
                Toggle("Notifications", isOn: $notificationsEnabled)
                
                Section(header: Text("Medication Base")) {
                    ForEach($dataManager.appData.medications, id: \.wrappedValue) { $med in
                        TextField("Medication", text: $med)
                    }
                    .onDelete { indexSet in
                        dataManager.appData.medications.remove(atOffsets: indexSet)
                    }
                    
                    Button("Add Medication") {
                        dataManager.appData.medications.append("")
                    }
                }
                
                Section(header: Text("Tip of the Day")) {
                    Text("Remember to check feet after rain.")
                        .foregroundColor(.softBeige)
                }
                
                Section(header: Text("Privacy")) {
                    Button("Privacy Policy") { showPrivacy = true }
                }
            }
            .navigationTitle("Settings")
            .background(Color.emeraldDark.opacity(0.05))
            .sheet(isPresented: $showPrivacy){
                PrivacyView()
            }
        }
    }
}

struct PrivacyView: UIViewRepresentable {
    
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.preferences.javaScriptEnabled = true
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.load(URLRequest(url: URL(string: "https://birrdheallth.com/privacy-policy.html")!))
        
        return webView
    }
    
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

#Preview {
    SettingsView()
        .environmentObject(DataManager())
}

struct BirdCarePrimaryView: View {
    @State private var activeContentLink: String? = ""
    
    var body: some View {
        ZStack {
            if let activeContentLink = activeContentLink, let linkUrl = URL(string: activeContentLink) {
                BirdWebContainer(linkUrl: linkUrl)
                    .ignoresSafeArea(.keyboard, edges: .bottom)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear(perform: setupInitialLink)
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("LoadTempURL"))) { _ in
            updateWithInterimLink()
        }
    }
    
    private func setupInitialLink() {
        let interimLink = UserDefaults.standard.string(forKey: "temp_url")
        let persistedLink = UserDefaults.standard.string(forKey: "cached_endpoint") ?? ""
        activeContentLink = interimLink ?? persistedLink
        
        if interimLink != nil {
            UserDefaults.standard.removeObject(forKey: "temp_url")
        }
    }
    
    private func updateWithInterimLink() {
        if let interimLink = UserDefaults.standard.string(forKey: "temp_url"), !interimLink.isEmpty {
            activeContentLink = nil
            activeContentLink = interimLink
            UserDefaults.standard.removeObject(forKey: "temp_url")
        }
    }
}

