import Foundation

enum Gender: String, CaseIterable, Codable {
    case male = "Male"
    case female = "Female"
    case unknown = "Unknown"
}


protocol LocalStorageRepository {
    var isFirstTimeLaunch: Bool { get }
    func getSavedEndpoint() -> URL?
    func saveEndpoint(_ url: String)
    func setCurrentAppStatus(_ status: String)
    func recordLaunchCompleted()
    func getCurrentAppStatus() -> String?
    func setLastPermissionRequestTime(_ date: Date)
    func setPermissionsAccepted(_ accepted: Bool)
    func setPermissionsDenied(_ denied: Bool)
    func hasPermissionsBeenAccepted() -> Bool
    func hasPermissionsBeenDenied() -> Bool
    func getLastPermissionRequestTime() -> Date?
    func getPushNotificationToken() -> String?
    func getDeviceLanguage() -> String
    func getBundleId() -> String
    func getFirebaseSenderId() -> String?
    func getAppStoreIdentifier() -> String
}
