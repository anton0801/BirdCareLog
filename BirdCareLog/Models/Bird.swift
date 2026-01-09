import Foundation
import Firebase
import FirebaseMessaging
import AppsFlyerLib

struct Bird: Identifiable, Codable {
    let id: UUID
    var name: String
    var species: Species
    var gender: Gender
    var birthDate: Date
    var notes: String
    var photoData: Data?
    var healthStatus: HealthStatus = .healthy
    
    var age: String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: birthDate, to: Date())
        return "\(components.year ?? 0)y \(components.month ?? 0)m \(components.day ?? 0)d"
    }
}



class LocalStorageRepositoryImpl: LocalStorageRepository {
    private let storage: UserDefaults
    
    init(storage: UserDefaults = .standard) {
        self.storage = storage
    }
    
    var isFirstTimeLaunch: Bool {
        !storage.bool(forKey: "launchedBefore")
    }
    
    func getSavedEndpoint() -> URL? {
        if let str = storage.string(forKey: "cached_endpoint"), let url = URL(string: str) {
            return url
        }
        return nil
    }
    
    func saveEndpoint(_ url: String) {
        storage.set(url, forKey: "cached_endpoint")
    }
    
    func setCurrentAppStatus(_ status: String) {
        storage.set(status, forKey: "app_status")
    }
    
    func recordLaunchCompleted() {
        storage.set(true, forKey: "launchedBefore")
    }
    
    func getCurrentAppStatus() -> String? {
        storage.string(forKey: "app_status")
    }
    
    func setLastPermissionRequestTime(_ date: Date) {
        storage.set(date, forKey: "permission_request_time")
    }
    
    func setPermissionsAccepted(_ accepted: Bool) {
        storage.set(accepted, forKey: "permissions_accepted")
    }
    
    func setPermissionsDenied(_ denied: Bool) {
        storage.set(denied, forKey: "permissions_denied")
    }
    
    func hasPermissionsBeenAccepted() -> Bool {
        storage.bool(forKey: "permissions_accepted")
    }
    
    func hasPermissionsBeenDenied() -> Bool {
        storage.bool(forKey: "permissions_denied")
    }
    
    func getLastPermissionRequestTime() -> Date? {
        storage.object(forKey: "permission_request_time") as? Date
    }
    
    func getPushNotificationToken() -> String? {
        storage.string(forKey: "push_token") ?? Messaging.messaging().fcmToken
    }
    
    func getDeviceLanguage() -> String {
        Locale.preferredLanguages.first?.prefix(2).uppercased() ?? "EN"
    }
    
    func getBundleId() -> String {
        "com.birdcarelog.app"
    }
    
    func getFirebaseSenderId() -> String? {
        FirebaseApp.app()?.options.gcmSenderID
    }
    
    func getAppStoreIdentifier() -> String {
        "id\(Config.appsFlyerId)"
    }
}
