import Foundation
import UserNotifications
import SwiftUI
import FirebaseMessaging
import Network
import AppsFlyerLib
import Combine

enum CarePhase {
    case initializing, active, archived, offline
}

class DataManager: ObservableObject {
    @Published var appData: AppData {
        didSet {
            saveData()
        }
    }
    
    init() {
        if let data = UserDefaults.standard.data(forKey: "appData"),
           let decoded = try? JSONDecoder().decode(AppData.self, from: data) {
            appData = decoded
        } else {
            appData = AppData()
        }
    }
    
    func saveData() {
        if let encoded = try? JSONEncoder().encode(appData) {
            UserDefaults.standard.set(encoded, forKey: "appData")
        }
    }
    
    // Reminder Scheduling
    func scheduleReminder(for treatment: TreatmentRecord) {
        guard treatment.reminderEnabled else { return }
        
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                let content = UNMutableNotificationContent()
                content.title = "Bird Care Reminder"
                content.body = "Time for \(treatment.name) for bird."
                content.sound = UNNotificationSound.default
                
                var date = treatment.startDate
                for _ in 0..<treatment.durationDays {
                    let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
                    let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                    let request = UNNotificationRequest(identifier: treatment.id.uuidString, content: content, trigger: trigger)
                    UNUserNotificationCenter.current().add(request)
                    date = Calendar.current.date(byAdding: .day, value: 1, to: date)!
                }
            }
        }
    }
}

final class CareTrackerViewModel: ObservableObject {
    @Published var currentCarePhase: CarePhase = .initializing
    @Published var careEndpoint: URL?
    @Published var showPermissionPrompt = false
    
    private var installData: [String: Any] = [:]
    private var linkParams: [String: Any] = [:]
    private var subscriptions = Set<AnyCancellable>()
    private let networkMonitor = NWPathMonitor()
    
    private let localRepo: LocalStorageRepository
    private let trackRepo: TrackingRepository
    
    init(localRepo: LocalStorageRepository = LocalStorageRepositoryImpl(), trackRepo: TrackingRepository = TrackingRepositoryImpl()) {
        self.localRepo = localRepo
        self.trackRepo = trackRepo
        setupNetworkMonitoring()
        setupTimeoutHandler()
    }
    
    deinit {
        networkMonitor.cancel()
    }
    
    func handleInstallDataReceived(_ data: [String: Any]) {
        installData = data
        updatePhase()
    }
    
    func handleLinkParamsReceived(_ data: [String: Any]) {
        linkParams = data
    }
    
    private func setupTimeoutHandler() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 30.0) {
            if self.installData.isEmpty && self.linkParams.isEmpty && self.currentCarePhase == .initializing {
                self.transitionToArchived()
            }
        }
    }
    
    private func isAfterExpiration() -> Bool {
        let components = DateComponents(year: 2026, month: 1, day: 12)
        if let expirationDate = Calendar.current.date(from: components) {
            return Date() >= expirationDate
        }
        return false
    }
    
    @objc private func updatePhase() {
        if !isAfterExpiration() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.transitionToArchived()
            }
            return
        }
        
        if installData.isEmpty {
            loadCachedEndpoint()
            return
        }
        
        if localRepo.getCurrentAppStatus() == "Inactive" {
            transitionToArchived()
            return
        }
        
        if calculatePhase() == .initializing && localRepo.isFirstTimeLaunch {
            initiateSetupProcess()
            return
        }
        
        if let interimUrlString = UserDefaults.standard.string(forKey: "temp_url"),
           let interimUrl = URL(string: interimUrlString),
           careEndpoint == nil {
            careEndpoint = interimUrl
            setPhase(to: .active)
            return
        }
        
        if careEndpoint == nil {
            if shouldDisplayPermissionPrompt() {
                showPermissionPrompt = true
            } else {
                loadTrackingConfiguration()
            }
        }
    }
    
    private func calculatePhase() -> CarePhase {
        if installData.isEmpty {
            return .archived
        }
        if localRepo.getCurrentAppStatus() == "Inactive" {
            return .archived
        }
        if localRepo.isFirstTimeLaunch && (installData["af_status"] as? String == "Organic") {
            return .initializing
        }
        if UserDefaults.standard.string(forKey: "temp_url") != nil {
            return .active
        }
        return .initializing
    }
    
    private func shouldDisplayPermissionPrompt() -> Bool {
        guard !localRepo.hasPermissionsBeenAccepted(),
              !localRepo.hasPermissionsBeenDenied() else {
            return false
        }
        if let lastRequest = localRepo.getLastPermissionRequestTime(),
           Date().timeIntervalSince(lastRequest) < 259200 {
            return false
        }
        return true
    }
    
    func processPermissionSkip() {
        localRepo.setLastPermissionRequestTime(Date())
        showPermissionPrompt = false
        loadTrackingConfiguration()
    }
    
    func processPermissionApproval() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { [weak self] approved, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                self.localRepo.setPermissionsAccepted(approved)
                if !approved {
                    self.localRepo.setPermissionsDenied(true)
                }
                if approved {
                    UIApplication.shared.registerForRemoteNotifications()
                }
                self.showPermissionPrompt = false
                if self.careEndpoint != nil {
                    self.setPhase(to: .active)
                } else {
                    self.loadTrackingConfiguration()
                }
            }
        }
    }
    
    private func initiateSetupProcess() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            Task { [weak self] in
                await self?.fetchOrganicInstallData()
            }
        }
    }
    
    private func transitionToArchived() {
        localRepo.setCurrentAppStatus("Inactive")
        localRepo.recordLaunchCompleted()
        setPhase(to: .archived)
    }
    
    private func loadCachedEndpoint() {
        if let cached = localRepo.getSavedEndpoint() {
            careEndpoint = cached
            setPhase(to: .active)
        } else {
            transitionToArchived()
        }
    }
    
    private func persistValidEndpoint(_ endpointString: String, resolvedUrl: URL) {
        localRepo.saveEndpoint(endpointString)
        localRepo.setCurrentAppStatus("CareView")
        localRepo.recordLaunchCompleted()
        
        if shouldDisplayPermissionPrompt() {
            careEndpoint = resolvedUrl
            showPermissionPrompt = true
        } else {
            careEndpoint = resolvedUrl
            setPhase(to: .active)
        }
    }
    
}

extension CareTrackerViewModel {
    
    func fetchOrganicInstallData() async {
        do {
            let mergedData = try await trackRepo.fetchOrganicAttribution(linkParams: linkParams)
            installData = mergedData
            loadTrackingConfiguration()
        } catch {
            transitionToArchived()
        }
    }
    
    func setupNetworkMonitoring() {
        networkMonitor.pathUpdateHandler = { [weak self] path in
            if path.status != .satisfied {
                DispatchQueue.main.async {
                    guard let self else { return }
                    if self.localRepo.getCurrentAppStatus() == "CareView" {
                        self.setPhase(to: .offline)
                    } else {
                        self.transitionToArchived()
                    }
                }
            }
        }
        networkMonitor.start(queue: .global())
    }
    
    func loadTrackingConfiguration() {
        Task { [weak self] in
            do {
                guard let self else { return }
                let resolvedUrl = try await self.trackRepo.obtainServerEndpoint(installData: self.installData)
                let endpointString = resolvedUrl.absoluteString
                self.persistValidEndpoint(endpointString, resolvedUrl: resolvedUrl)
            } catch {
                self?.loadCachedEndpoint()
            }
        }
    }
    
    func setPhase(to phase: CarePhase) {
        currentCarePhase = phase
    }
    
}

enum CareError: Error {
    case urlConstructionFailed
    case invalidServerResponse
    case dataParsingFailed
    case dataEncodingFailed
}
