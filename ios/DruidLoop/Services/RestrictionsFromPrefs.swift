import Foundation

/// Maps selected DruidLoop packs → restriction strings accepted by existing
/// Eat Sattvic edge functions (`analyze-food`, `generate-recipes`, etc.)
/// without changing those function contracts.
enum RestrictionsFromPrefs {
    static let hardFloor: [String] = [
        "Meat", "Fish", "Seafood", "Chicken", "Beef", "Pork", "Lamb", "Eggs", "Egg",
    ]

    static func coreRestrictions(for packs: Set<DietPackID>) -> [String] {
        var set = Set(hardFloor.map { $0.lowercased() })
        for pack in packs {
            for term in bannedTerms(for: pack) {
                set.insert(term.lowercased())
            }
        }
        return Array(set).sorted().map { $0.capitalized }
    }

    static func dietBrief(for packs: Set<DietPackID>) -> String {
        let names = packs.map(\.title).sorted().joined(separator: ", ")
        return """
        User diets: \(names).
        HARD RULE: never include meat, fish, seafood, eggs, or any non-vegetarian flesh.
        Prefer recipes and analysis aligned with all selected diets simultaneously.
        """
    }

    private static func bannedTerms(for pack: DietPackID) -> [String] {
        switch pack {
        case .sattvic:
            return ["Onion", "Garlic", "Alcohol", "Vinegar", "Mushroom", "Coffee", "Tea"]
        case .vegetarian:
            return []
        case .vegan:
            return ["Milk", "Cream", "Butter", "Ghee", "Cheese", "Yogurt", "Whey", "Honey", "Gelatin"]
        case .glutenFree:
            return ["Wheat", "Barley", "Rye", "Malt", "Gluten", "Semolina"]
        case .lactoseIntolerant:
            return ["Milk", "Lactose", "Whey", "Cream", "Milk powder"]
        case .jain:
            return ["Onion", "Garlic", "Potato", "Carrot", "Beet", "Radish", "Ginger", "Yam"]
        case .kosher:
            return ["Shellfish", "Gelatin", "Lard", "Carmine"]
        case .vegKeto:
            return ["Sugar", "Wheat", "Rice", "Potato", "Corn", "Bread", "Pasta", "Honey"]
        }
    }
}
