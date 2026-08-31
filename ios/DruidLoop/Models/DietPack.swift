import Foundation

enum DietPackID: String, CaseIterable, Identifiable, Codable, Hashable {
    case sattvic
    case vegetarian
    case vegan
    case glutenFree = "gluten_free"
    case lactoseIntolerant = "lactose_intolerant"
    case jain
    case kosher
    case vegKeto = "veg_keto"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sattvic: return "Sattvic"
        case .vegetarian: return "Vegetarian"
        case .vegan: return "Vegan"
        case .glutenFree: return "Gluten free"
        case .lactoseIntolerant: return "Lactose intolerant"
        case .jain: return "Jain"
        case .kosher: return "Kosher (veg)"
        case .vegKeto: return "Veg-Keto"
        }
    }

    var subtitle: String {
        switch self {
        case .sattvic: return "Vedic sattvic — dairy OK, no onion/garlic"
        case .vegetarian: return "Plant + dairy — never flesh or eggs"
        case .vegan: return "No animal products at all"
        case .glutenFree: return "No wheat, barley, rye, gluten"
        case .lactoseIntolerant: return "Skip lactose-bearing dairy"
        case .jain: return "No underground vegetables"
        case .kosher: return "Veg kosher heuristics"
        case .vegKeto: return "Low-carb vegetarian labels"
        }
    }

    var symbol: String {
        switch self {
        case .sattvic: return "sparkles"
        case .vegetarian: return "leaf"
        case .vegan: return "leaf.circle"
        case .glutenFree: return "slash.circle"
        case .lactoseIntolerant: return "drop"
        case .jain: return "circle.hexagongrid"
        case .kosher: return "checkmark.seal"
        case .vegKeto: return "flame"
        }
    }
}

struct ScanResultModel: Identifiable, Equatable {
    let id = UUID()
    let barcode: String?
    let product: OFFProduct?
    let verdict: LocalDietEngine.Verdict
    let sourceLabel: String
}
