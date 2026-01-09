import SwiftUI
import Combine
import Firebase
import UserNotifications
import AppsFlyerLib
import AppTrackingTransparency

@main
struct BirdCareLogApp: App {
    
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup {
            SplashScreen()
        }
    }
}

extension Color {
    static let emeraldDark = Color(hex: "#1B3B35")
    static let goldenYellow = Color(hex: "#FFD93D")
    static let reddishOrange = Color(hex: "#FF6B6B")
    static let softBeige = Color(hex: "#FFF8E1")
    static let accentBlue = Color(hex: "#4A90E2")
    static let shadowColor = Color.black.opacity(0.15)
    
    static let gradientBackground = LinearGradient(colors: [.emeraldDark, .emeraldDark.opacity(0.85), .emeraldDark.opacity(0.7)], startPoint: .top, endPoint: .bottom)
    static let cardGradient = LinearGradient(colors: [.softBeige.opacity(0.15), .softBeige.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let highlightGradient = LinearGradient(colors: [.goldenYellow, .goldenYellow.opacity(0.8)], startPoint: .top, endPoint: .bottom)
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

extension HealthStatus: CaseIterable {
    static var allCases: [HealthStatus] {
        [.healthy, .underObservation, .sick]
    }
}

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var selectedData: Data?
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage,
               let data = image.jpegData(compressionQuality: 0.8) {
                parent.selectedData = data
            }
            picker.dismiss(animated: true)
        }
    }
}

class SoundPlayer {
    static func playChirp() {
//        guard let url = Bundle.main.url(forResource: "chirp", withExtension: "mp3") else { return } // Assume you add a chirp.mp3 sound file to the bundle
//        do {
//            let player = try AVAudioPlayer(contentsOf: url)
//            player.play()
//        } catch {}
    }
}

struct EmptyStateView: View {
    let title: String
    let subtitle: String
    let imageName: String
    @State private var scale: CGFloat = 0.5
    @State private var opacity: Double = 0.0
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: imageName)
                .resizable()
                .scaledToFit()
                .frame(height: 150)
                .foregroundColor(.goldenYellow.opacity(0.7))
                .scaleEffect(scale)
                .opacity(opacity)
            
            Text(title)
                .font(.title2.bold())
                .foregroundColor(.softBeige)
            
            Text(subtitle)
                .font(.subheadline)
                .foregroundColor(.softBeige.opacity(0.8))
                .multilineTextAlignment(.center)
        }
        .padding()
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                scale = 1.0
                opacity = 1.0
            }
        }
    }
}

class AppDelegate: UIResponder, UIApplicationDelegate, AppsFlyerLibDelegate, MessagingDelegate, UNUserNotificationCenterDelegate, DeepLinkDelegate {
    
    private var careData: [AnyHashable: Any] = [:]
    private var careDeeps: [AnyHashable: Any] = [:]
    private let trackingSentKey = "trackingDataSent"
    
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Messaging.messaging().apnsToken = deviceToken
    }
    
    func application(_ app: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        FirebaseApp.configure()
        confugDelegates()
        UIApplication.shared.registerForRemoteNotifications()
        handleLaunchNotifications(launchOptions: launchOptions)
        configAppsFlyer()
        configObservers()
        return true
    }
    
    private var careTimer: Timer?
    
    private func confugDelegates() {
        Messaging.messaging().delegate = self
        UNUserNotificationCenter.current().delegate = self
    }
    
    func didResolveDeepLink(_ result: DeepLinkResult) {
        guard case .found = result.status,
              let deeplinkObject = result.deepLink else { return }
        guard !UserDefaults.standard.bool(forKey: trackingSentKey) else { return }
        
        careDeeps = deeplinkObject.clickEvent
        NotificationCenter.default.post(name: Notification.Name("deeplink_values"), object: nil, userInfo: ["deeplinksData": careDeeps])
        careTimer?.invalidate()
        
        if !careData.isEmpty {
            sendMergedData()
        }
    }
    
    private func configAppsFlyer() {
        AppsFlyerLib.shared().appsFlyerDevKey = Config.appsFlyerKey
        AppsFlyerLib.shared().appleAppID = Config.appsFlyerId
        AppsFlyerLib.shared().delegate = self
        AppsFlyerLib.shared().deepLinkDelegate = self
    }
    
    @objc private func startTracking() {
        if #available(iOS 14.0, *) {
            AppsFlyerLib.shared().waitForATTUserAuthorization(timeoutInterval: 60)
            ATTrackingManager.requestTrackingAuthorization { _ in
                DispatchQueue.main.async {
                    AppsFlyerLib.shared().start()
                }
            }
        }
    }
    
    private func configObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(startTracking),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) {
        parseNotification(response.notification.request.content.userInfo)
        completionHandler()
    }
    
    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        parseNotification(userInfo)
        completionHandler(.newData)
    }
    
    func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        messaging.token { [weak self] token, error in
            guard error == nil, let activeToken = token else { return }
            self?.updateToken(activeToken)
        }
    }
    
    private func updateToken(_ token: String) {
        UserDefaults.standard.set(token, forKey: "fcm_token")
        UserDefaults.standard.set(token, forKey: "push_token")
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification, withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let infoPayload = notification.request.content.userInfo
        parseNotification(infoPayload)
        completionHandler([.banner, .sound])
    }
    
    func onConversionDataSuccess(_ data: [AnyHashable: Any]) {
        careData = data
        startMergeTimer()
        if !careDeeps.isEmpty {
            sendMergedData()
        }
    }
    
    func onConversionDataFail(_ error: Error) {
        sendData(data: [:])
    }
}

extension AppDelegate {
    
    private func startMergeTimer() {
        careTimer?.invalidate()
        careTimer = Timer.scheduledTimer(withTimeInterval: 10.0, repeats: false) { [weak self] _ in
            self?.sendMergedData()
        }
    }
    
    private func parseNotification(_ info: [AnyHashable: Any]) {
        let extractor = FishPushExtractor()
        if let urlString = extractor.extract(info: info) {
            UserDefaults.standard.set(urlString, forKey: "temp_url")
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                NotificationCenter.default.post(
                    name: NSNotification.Name("LoadTempURL"),
                    object: nil,
                    userInfo: ["temp_url": urlString]
                )
            }
        }
    }
    
    func handleLaunchNotifications(launchOptions: [UIApplication.LaunchOptionsKey: Any]?) {
        if let notificationInfo = launchOptions?[.remoteNotification] as? [AnyHashable: Any] {
            parseNotification(notificationInfo)
        }
    }
    
    private func sendData(data: [AnyHashable: Any]) {
        NotificationCenter.default.post(
            name: Notification.Name("ConversionDataReceived"),
            object: nil,
            userInfo: ["conversionData": data]
        )
    }
    
    private func sendMergedData() {
        var mergedData = careData
        for (key, value) in careDeeps {
            if mergedData[key] == nil {
                mergedData[key] = value
            }
        }
        sendData(data: mergedData)
        UserDefaults.standard.set(true, forKey: trackingSentKey)
    }
}

struct FishPushExtractor {
    func extract(info: [AnyHashable: Any]) -> String? {
        var parsedLink: String?
        if let link = info["url"] as? String {
            parsedLink = link
        } else if let subInfo = info["data"] as? [String: Any],
                  let subLink = subInfo["url"] as? String {
            parsedLink = subLink
        }
        if let activeLink = parsedLink {
            return activeLink
        }
        return nil
    }
}
