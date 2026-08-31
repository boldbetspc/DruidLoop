import Foundation

/// Calls NEW DruidLoop-only edge function when configured; falls back to LocalDietEngine.
struct DietComplianceClient {
    var supabaseURL: URL
    var anonKey: String

    var isConfigured: Bool {
        !supabaseURL.absoluteString.contains("YOUR_PROJECT")
            && !anonKey.contains("YOUR_ANON")
            && !anonKey.isEmpty
    }

    struct RemoteResponse: Decodable, Sendable {
        let overallPass: Bool
        let hardFloor: HardFloor
        let ingredients: [String]?
        let perPack: [PackResult]
        let engine: String?

        struct HardFloor: Decodable {
            let pass: Bool
            let hits: [String]
        }

        struct PackResult: Decodable {
            let id: String
            let displayName: String
            let pass: Bool
            let hits: [String]?
        }

        func asLocal(productName: String) -> LocalDietEngine.Verdict {
            LocalDietEngine.Verdict(
                overallPass: overallPass,
                hardFloorPass: hardFloor.pass,
                hardFloorHits: hardFloor.hits,
                ingredients: ingredients ?? [],
                productName: productName,
                perPack: perPack.map {
                    .init(id: $0.id, displayName: $0.displayName, pass: $0.pass, hits: $0.hits ?? [])
                }
            )
        }
    }

    func check(
        rawText: String,
        productName: String,
        packIds: [String]
    ) async -> LocalDietEngine.Verdict {
        guard isConfigured else {
            return LocalDietEngine.evaluate(rawText: rawText, productName: productName, packIds: packIds)
        }
        do {
            let url = supabaseURL.appendingPathComponent("functions/v1/check-diet-compliance")
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
            req.setValue(anonKey, forHTTPHeaderField: "apikey")
            let body: [String: Any] = [
                "rawText": rawText,
                "productName": productName,
                "packIds": packIds,
            ]
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                throw URLError(.badServerResponse)
            }
            let remote = try JSONDecoder().decode(RemoteResponse.self, from: data)
            return remote.asLocal(productName: productName)
        } catch {
            return LocalDietEngine.evaluate(rawText: rawText, productName: productName, packIds: packIds)
        }
    }
}
