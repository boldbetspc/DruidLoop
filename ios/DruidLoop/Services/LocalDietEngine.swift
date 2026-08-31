import Foundation

/// Offline-capable diet engine mirroring `shared/diet-packs` + hard floor.
/// Server `check-diet-compliance` remains source of truth when online.
enum LocalDietEngine {
    struct PackResult: Identifiable, Equatable {
        let id: String
        let displayName: String
        let pass: Bool
        let hits: [String]
        var hardFloor: Bool = false
    }

    struct Verdict: Equatable {
        let overallPass: Bool
        let hardFloorPass: Bool
        let hardFloorHits: [String]
        let ingredients: [String]
        let productName: String
        let perPack: [PackResult]
    }

    private static let hardFloor: [String] = [
        "meat", "chicken", "beef", "pork", "lamb", "turkey", "duck", "veal",
        "fish", "seafood", "shrimp", "prawn", "crab", "lobster", "anchovy", "tuna", "salmon",
        "egg", "eggs", "egg white", "egg yolk", "albumin",
    ]

    private static let packs: [String: (name: String, banned: [String], exceptions: [String])] = [
        "sattvic": (
            "Sattvic",
            ["onion", "onions", "garlic", "leek", "shallot", "chives", "alcohol", "wine", "beer", "rum", "vodka",
             "coffee", "black tea", "green tea", "caffeine", "vinegar", "mushroom", "mushrooms", "blue cheese", "aged cheese"],
            ["ginger", "turmeric", "whey", "whey permeate", "milk", "ghee", "butter", "cream", "paneer", "yogurt"]
        ),
        "vegetarian": ("Vegetarian", [], ["milk", "cheese", "yogurt", "ghee", "butter", "whey", "honey"]),
        "vegan": (
            "Vegan",
            ["milk", "cream", "butter", "ghee", "cheese", "yogurt", "yoghurt", "whey", "casein", "lactose",
             "honey", "beeswax", "gelatin", "gelatine", "carmine", "shellac", "lard", "tallow", "rennet"],
            []
        ),
        "gluten_free": (
            "Gluten free",
            ["wheat", "barley", "rye", "malt", "semolina", "couscous", "spelt", "kamut", "triticale",
             "gluten", "wheat flour", "bread crumbs", "breadcrumbs", "seitan"],
            ["gluten free", "gluten-free"]
        ),
        "lactose_intolerant": (
            "Lactose intolerant",
            ["milk", "lactose", "whey", "whey permeate", "milk solids", "milk powder", "cream",
             "ice cream", "condensed milk", "evaporated milk", "buttermilk"],
            ["lactose free", "lactose-free", "ghee"]
        ),
        "jain": (
            "Jain",
            ["onion", "garlic", "potato", "carrot", "beet", "beetroot", "radish", "turnip",
             "ginger", "yam", "sweet potato", "garlic powder", "onion powder"],
            []
        ),
        "kosher": (
            "Kosher (veg)",
            ["pork", "shellfish", "shrimp", "crab", "lobster", "gelatin", "lard", "rennet", "carmine"],
            []
        ),
        "veg_keto": (
            "Veg-Keto",
            ["sugar", "sucrose", "glucose", "fructose", "high fructose corn syrup", "wheat", "rice",
             "potato", "corn", "oat", "barley", "bread", "pasta", "honey", "maple syrup", "maltodextrin"],
            ["stevia", "erythritol", "monk fruit", "cheese", "cream", "butter", "ghee"]
        ),
    ]

    static func evaluate(
        rawText: String,
        productName: String,
        packIds: [String]
    ) -> Verdict {
        let ingredients = split(rawText)
        let blob = ingredients.joined(separator: ", ")
        let hardHits = findHits(in: blob, terms: hardFloor)
        let hardPass = hardHits.isEmpty

        let perPack: [PackResult] = packIds.map { id in
            guard let pack = packs[id] else {
                return PackResult(id: id, displayName: id, pass: hardPass, hits: hardHits)
            }
            if !hardPass {
                return PackResult(id: id, displayName: pack.name, pass: false, hits: hardHits, hardFloor: true)
            }
            // Exception lines: if the whole blob is clearly exception-labeled gluten-free etc.
            let hits = findHits(in: blob, terms: pack.banned).filter { hit in
                !pack.exceptions.contains { ex in
                    wordBoundaryMatch(blob, term: ex) && (ex.contains("free") || wordBoundaryMatch(hit, term: ex))
                }
            }
            // Also: don't flag lactose hits if "lactose-free" present for that pack
            let refined: [String]
            if id == "lactose_intolerant" || id == "gluten_free" {
                let freeLabel = id == "gluten_free" ? "gluten" : "lactose"
                if wordBoundaryMatch(blob, term: "\(freeLabel)-free") || wordBoundaryMatch(blob, term: "\(freeLabel) free") {
                    refined = []
                } else {
                    refined = hits
                }
            } else {
                refined = hits
            }
            return PackResult(id: id, displayName: pack.name, pass: refined.isEmpty, hits: refined)
        }

        return Verdict(
            overallPass: hardPass && perPack.allSatisfy(\.pass),
            hardFloorPass: hardPass,
            hardFloorHits: hardHits,
            ingredients: ingredients,
            productName: productName,
            perPack: perPack
        )
    }

    private static func split(_ raw: String) -> [String] {
        raw
            .split(whereSeparator: { ",;".contains($0) })
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0.count < 120 }
    }

    private static func findHits(in text: String, terms: [String]) -> [String] {
        var hits: [String] = []
        for t in terms where wordBoundaryMatch(text, term: t) {
            hits.append(t)
        }
        return Array(Set(hits)).sorted()
    }

    private static func wordBoundaryMatch(_ text: String, term: String) -> Bool {
        let pattern = "\\b\(NSRegularExpression.escapedPattern(for: term))(?:es|s)?\\b"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return false
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.firstMatch(in: text, options: [], range: range) != nil
    }
}
