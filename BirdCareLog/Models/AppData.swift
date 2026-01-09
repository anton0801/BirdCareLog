import Foundation
import AppsFlyerLib

struct Config {
    static let appsFlyerId = "6755790499"
    static let appsFlyerKey = "fxSHnri96hoMwze37MFpqn"
}


struct AppData: Codable {
    var birds: [Bird] = []
    var treatments: [TreatmentRecord] = []
    var vaccinations: [Vaccination] = []
    var medications: [String] = ["Antibiotic", "Vitamin", "Vaccine A", "Vaccine B"] // Editable base
}

class TrackingRepositoryImpl: TrackingRepository {
    private let appsFlyer: AppsFlyerLib = AppsFlyerLib.shared()
    private let urlSession = URLSession.shared
    
    func getTrackingUniqueId() -> String {
        appsFlyer.getAppsFlyerUID()
    }
    
    func fetchOrganicAttribution(linkParams: [String: Any]) async throws -> [String: Any] {
        guard let attributionUrl = constructAttributionUrl() else {
            throw CareError.urlConstructionFailed
        }
        let (responseData, response) = try await urlSession.data(from: attributionUrl)
        try verifyResponse(response, data: responseData)
        guard let json = try? JSONSerialization.jsonObject(with: responseData) as? [String: Any] else {
            throw CareError.dataParsingFailed
        }
        return integrateParams(json, with: linkParams)
    }
    
    private func constructAttributionUrl() -> URL? {
        EndpointBuilder()
            .withApplicationId(Config.appsFlyerId)
            .withDeveloperKey(Config.appsFlyerKey)
            .withUniqueId(getTrackingUniqueId())
            .build()
    }
    
    private func verifyResponse(_ response: URLResponse, data: Data) throws {
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw CareError.invalidServerResponse
        }
    }
    
    private func integrateParams(_ baseJson: [String: Any], with extras: [String: Any]) -> [String: Any] {
        var integrated = baseJson
        for (key, value) in extras where integrated[key] == nil {
            integrated[key] = value
        }
        return integrated
    }
    
    func obtainServerEndpoint(installData: [String: Any]) async throws -> URL {
        guard let configUrl = URL(string: "https://birrdheallth.com/config.php") else {
            throw CareError.urlConstructionFailed
        }
        var requestPayload = buildRequestPayload(from: installData)
        let requestBody = try encodePayload(requestPayload)
        let postRequest = configurePostRequest(to: configUrl, body: requestBody)
        let (responseData, _) = try await urlSession.data(for: postRequest)
        return try extractEndpoint(from: responseData)
    }
    
    private func buildRequestPayload(from base: [String: Any]) -> [String: Any] {
        var payload = base
        payload["os"] = "iOS"
        payload["af_id"] = getTrackingUniqueId()
        payload["bundle_id"] = LocalStorageRepositoryImpl().getBundleId()
        payload["firebase_project_id"] = LocalStorageRepositoryImpl().getFirebaseSenderId()
        payload["store_id"] = LocalStorageRepositoryImpl().getAppStoreIdentifier()
        payload["push_token"] = LocalStorageRepositoryImpl().getPushNotificationToken()
        payload["locale"] = LocalStorageRepositoryImpl().getDeviceLanguage()
        return payload
    }
    
    private func encodePayload(_ payload: [String: Any]) throws -> Data {
        guard let data = try? JSONSerialization.data(withJSONObject: payload) else {
            throw CareError.dataEncodingFailed
        }
        return data
    }
    
    private func configurePostRequest(to url: URL, body: Data) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        return request
    }
    
    private func extractEndpoint(from data: Data) throws -> URL {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let isSuccess = json["ok"] as? Bool, isSuccess,
              let urlString = json["url"] as? String,
              let url = URL(string: urlString) else {
            throw CareError.dataParsingFailed
        }
        return url
    }
}
