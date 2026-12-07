import Foundation

extension Contact {
    /// Data spec 7.14: a prefilled `mailto:` URL. The building goes into the subject and body only when the request takes one.
    func mailURL(for requestID: String, building: Building? = nil) -> URL? {
        guard let request = requests.first(where: { $0.id == requestID }) else { return nil }
        let buildingName = request.includesBuilding ? building?.name : nil
        let subject = [request.subjectTag, buildingName].compactMap(\.self).joined(separator: " ")
        let buildingLine = building.map { "\($0.name), \($0.street)" } ?? ""
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = email
        components.queryItems = [
            URLQueryItem(name: "subject", value: subject),
            URLQueryItem(name: "body", value: request.body.replacingOccurrences(of: "{building}", with: buildingLine)),
        ]
        return components.url
    }
}
