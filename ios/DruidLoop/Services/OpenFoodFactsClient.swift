import Foundation

struct OFFProduct: Equatable {
    let barcode: String
    let name: String
    let ingredientsText: String
    let imageURL: URL?
}

enum OpenFoodFactsClient {
    enum OFFError: LocalizedError {
        case notFound
        case network
        case badResponse

        var errorDescription: String? {
            switch self {
            case .notFound: return "Product not found in Open Food Facts."
            case .network: return "Network error talking to Open Food Facts."
            case .badResponse: return "Unexpected product response."
            }
        }
    }

    static func fetch(barcode: String) async throws -> OFFProduct {
        let code = barcode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty,
              let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(code).json?fields=product_name,product_name_en,ingredients_text,ingredients_text_en,image_front_url,image_url")
        else { throw OFFError.badResponse }

        var req = URLRequest(url: url)
        req.setValue("DruidLoop/1.0 (iOS; dietary checker)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw OFFError.network
        }
        guard
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let status = json["status"] as? Int, status == 1,
            let product = json["product"] as? [String: Any]
        else { throw OFFError.notFound }

        let name = (product["product_name_en"] as? String)?.nilIfEmpty
            ?? (product["product_name"] as? String)?.nilIfEmpty
            ?? "Unknown product"
        let ingredients = (product["ingredients_text_en"] as? String)?.nilIfEmpty
            ?? (product["ingredients_text"] as? String)?.nilIfEmpty
            ?? ""
        let image = (product["image_front_url"] as? String).flatMap(URL.init(string:))
            ?? (product["image_url"] as? String).flatMap(URL.init(string:))

        return OFFProduct(barcode: code, name: name, ingredientsText: ingredients, imageURL: image)
    }
}

private extension String {
    var nilIfEmpty: String? {
        let t = trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }
}
