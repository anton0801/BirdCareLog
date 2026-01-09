import Foundation
import SwiftUI

enum HealthStatus: String, Codable {
    case healthy = "Healthy"
    case underObservation = "Under Observation"
    case sick = "Sick"
    
    var color: Color {
        switch self {
        case .healthy: return Color.green
        case .underObservation: return Color.yellow
        case .sick: return Color.red
        }
    }
}
