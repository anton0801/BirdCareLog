import Foundation

struct Vaccination: Identifiable, Codable {
    let id: UUID
    var birdID: UUID
    var name: String
    var date: Date
    var revaccinationDate: Date?
    var status: VaccinationStatus = .completed
}

enum VaccinationStatus: String, Codable {
    case completed = "Completed"
    case pending = "Pending"
}
