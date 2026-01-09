import Foundation

struct TreatmentRecord: Identifiable, Codable {
    let id: UUID
    var birdID: UUID
    var category: TreatmentCategory
    var name: String
    var dosage: String
    var startDate: Date
    var durationDays: Int
    var notes: String
    var photoData: Data? // Optional photo of package
    var reminderEnabled: Bool = true
}
