import Foundation
import SwiftUI

protocol TrackingRepository {
    func getTrackingUniqueId() -> String
    func fetchOrganicAttribution(linkParams: [String: Any]) async throws -> [String: Any]
    func obtainServerEndpoint(installData: [String: Any]) async throws -> URL
}


enum TreatmentCategory: String, CaseIterable, Codable {
    case vaccination = "Vaccination"
    case illness = "Illness"
    case prevention = "Prevention"
    case medicationCourse = "Medication Course"
    
    var icon: String {
        switch self {
        case .vaccination: return "syringe"
        case .illness: return "exclamationmark.triangle"
        case .prevention: return "shield"
        case .medicationCourse: return "pills"
        }
    }
    
    var color: Color {
        switch self {
        case .vaccination: return Color.green
        case .illness: return Color.red
        case .prevention: return Color.blue
        case .medicationCourse: return Color.orange
        }
    }
}


struct EndpointBuilder {
    private var applicationId = ""
    private var developerKey = ""
    private var uniqueId = ""
    private let baseUrl = "https://gcdsdk.appsflyer.com/install_data/v4.0/"
    
    func withApplicationId(_ id: String) -> Self { clone(applicationId: id) }
    func withDeveloperKey(_ key: String) -> Self { clone(developerKey: key) }
    func withUniqueId(_ id: String) -> Self { clone(uniqueId: id) }
    
    func build() -> URL? {
        guard !applicationId.isEmpty, !developerKey.isEmpty, !uniqueId.isEmpty else { return nil }
        var components = URLComponents(string: baseUrl + "id" + applicationId)!
        components.queryItems = [
            URLQueryItem(name: "devkey", value: developerKey),
            URLQueryItem(name: "device_id", value: uniqueId)
        ]
        return components.url
    }
    
    private func clone(applicationId: String = "", developerKey: String = "", uniqueId: String = "") -> Self {
        var new = self
        if !applicationId.isEmpty { new.applicationId = applicationId }
        if !developerKey.isEmpty { new.developerKey = developerKey }
        if !uniqueId.isEmpty { new.uniqueId = uniqueId }
        return new
    }
}
