import Foundation

/// Thin wrappers around Eat Sattvic edge functions + DruidLoop-only helpers.
/// Existing function contracts are unchanged so the web app stays intact.
enum EdgeAPI {

    // MARK: Models

    struct AnalyzeFoodResult: Decodable {
        let isSattvic: Bool?
        let result: String?
        let explanation: String?
        let ingredientsList: [IngredientFlag]?
    }

    struct IngredientFlag: Decodable, Identifiable {
        var id: String { name }
        let name: String
        let isSattvic: Bool?
    }

    struct RecipeCheck: Decodable {
        let isSattvic: Bool?
        let explanation: String?
        let ingredientsList: [IngredientFlag]?
        let issues: [String]?
        let productNameEnglish: String?
    }

    struct GeneratedRecipe: Decodable, Identifiable, Hashable {
        var id: String { title }
        let title: String
        let description: String?
        let ingredients: [String]?
        let instructions: [String]?
        let cookTime: String?
        let difficulty: String?
        let plating: String?
        let garnish: String?
        let finishedLook: String?

        enum CodingKeys: String, CodingKey {
            case title, description, ingredients, instructions, cookTime, difficulty
            case plating, garnish, finishedLook, finished_look, time, steps
        }

        init(
            title: String,
            description: String? = nil,
            ingredients: [String]? = nil,
            instructions: [String]? = nil,
            cookTime: String? = nil,
            difficulty: String? = nil,
            plating: String? = nil,
            garnish: String? = nil,
            finishedLook: String? = nil
        ) {
            self.title = title
            self.description = description
            self.ingredients = ingredients
            self.instructions = instructions
            self.cookTime = cookTime
            self.difficulty = difficulty
            self.plating = plating
            self.garnish = garnish
            self.finishedLook = finishedLook
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            title = try c.decode(String.self, forKey: .title)
            description = try c.decodeIfPresent(String.self, forKey: .description)
            ingredients = try c.decodeIfPresent([String].self, forKey: .ingredients)
            if let inst = try c.decodeIfPresent([String].self, forKey: .instructions) {
                instructions = inst
            } else {
                instructions = try c.decodeIfPresent([String].self, forKey: .steps)
            }
            if let ct = try c.decodeIfPresent(String.self, forKey: .cookTime) {
                cookTime = ct
            } else {
                cookTime = try c.decodeIfPresent(String.self, forKey: .time)
            }
            difficulty = try c.decodeIfPresent(String.self, forKey: .difficulty)
            plating = try c.decodeIfPresent(String.self, forKey: .plating)
            garnish = try c.decodeIfPresent(String.self, forKey: .garnish)
            if let fl = try c.decodeIfPresent(String.self, forKey: .finishedLook) {
                finishedLook = fl
            } else {
                finishedLook = try c.decodeIfPresent(String.self, forKey: .finished_look)
            }
        }

        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(title, forKey: .title)
            try c.encodeIfPresent(description, forKey: .description)
            try c.encodeIfPresent(ingredients, forKey: .ingredients)
            try c.encodeIfPresent(instructions, forKey: .instructions)
            try c.encodeIfPresent(cookTime, forKey: .cookTime)
            try c.encodeIfPresent(difficulty, forKey: .difficulty)
            try c.encodeIfPresent(plating, forKey: .plating)
            try c.encodeIfPresent(garnish, forKey: .garnish)
            try c.encodeIfPresent(finishedLook, forKey: .finishedLook)
        }
    }

    struct GenerateRecipesResponse: Decodable {
        let recipes: [GeneratedRecipe]?
        // some functions return array at top level — handled in raw parse
    }

    struct ExtractItemsResponse: Decodable {
        let items: [String]?
        let ingredients: [String]?
        let foodItems: [String]?
    }

    struct CoCreateResponse: Decodable {
        let title: String?
        let recipe: GeneratedRecipe?
        let ingredients: [String]?
        let instructions: [String]?
        let description: String?
    }

    struct MenuProcessResponse: Decodable {
        let dishes: [MenuDish]?
        let items: [MenuDish]?
        let summary: String?
    }

    struct MenuDish: Decodable, Identifiable {
        var id: String { name }
        let name: String
        let isSattvic: Bool?
        let explanation: String?
        let waiterAsk: String?
    }

    struct YoutubeResponse: Decodable {
        let videos: [YoutubeVideo]?
    }

    struct YoutubeVideo: Decodable, Identifiable {
        var id: String { videoId ?? title ?? UUID().uuidString }
        let title: String?
        let videoId: String?
        let url: String?
        let thumbnail: String?
        let channel: String?
    }

    struct ZeroWasteResponse: Decodable {
        let tips: [String]?
        let ideas: [String]?
        let gramsSaved: Int?
    }

    struct FreshnessResponse: Decodable {
        let items: [FreshItem]?
        let summary: String?
    }

    struct FreshItem: Decodable, Identifiable {
        var id: String { name + (expiry ?? "") }
        let name: String
        let freshness: String?
        let expiry: String?
        let score: Double?
    }

    // MARK: Food check

    static func analyzeFood(
        imageDataURL: String,
        packs: Set<DietPackID>
    ) async throws -> AnalyzeFoodResult {
        let core = RestrictionsFromPrefs.coreRestrictions(for: packs)
        return try await SupabaseClient.shared.invoke(
            "analyze-food",
            body: [
                "imageData": imageDataURL,
                "coreRestrictions": core,
                "customRestrictions": [RestrictionsFromPrefs.dietBrief(for: packs)],
            ]
        )
    }

    static func checkIngredientsText(
        rawText: String,
        productName: String,
        packs: Set<DietPackID>
    ) async throws -> LocalDietEngine.Verdict {
        // Prefer DruidLoop multi-diet function; fall back to local + legacy sattvic check.
        do {
            let data = try await SupabaseClient.shared.invokeRaw(
                "check-diet-compliance",
                body: [
                    "rawText": rawText,
                    "productName": productName,
                    "packIds": packs.map(\.rawValue),
                ]
            )
            if let remote = try? JSONDecoder().decode(DietComplianceClient.RemoteResponse.self, from: data) {
                return remote.asLocal(productName: productName)
            }
        } catch {
            // function may not be deployed yet
        }

        // Local multi-diet always available
        var verdict = LocalDietEngine.evaluate(
            rawText: rawText,
            productName: productName,
            packIds: packs.map(\.rawValue)
        )

        // Enrich with legacy English translation path when non-ASCII
        if rawText.unicodeScalars.contains(where: { !$0.isASCII }) {
            if let legacy: RecipeCheck = try? await SupabaseClient.shared.invoke(
                "check-recipe-sattvic",
                body: ["rawText": rawText, "productName": productName]
            ), let english = legacy.ingredientsList?.map(\.name), !english.isEmpty {
                verdict = LocalDietEngine.evaluate(
                    rawText: english.joined(separator: ", "),
                    productName: legacy.productNameEnglish ?? productName,
                    packIds: packs.map(\.rawValue)
                )
            }
        }
        return verdict
    }

    static func processMenu(url: String, packs: Set<DietPackID>) async throws -> MenuProcessResponse {
        let core = RestrictionsFromPrefs.coreRestrictions(for: packs)
        return try await SupabaseClient.shared.invoke(
            "process-menu",
            body: [
                "url": url,
                "coreRestrictions": core,
                "customRestrictions": [RestrictionsFromPrefs.dietBrief(for: packs)],
            ]
        )
    }

    // MARK: Cook

    static func extractFoodItems(imageDataURL: String) async throws -> [String] {
        let raw = try await SupabaseClient.shared.invokeRaw(
            "extract-food-items",
            body: ["imageData": imageDataURL]
        )
        if let decoded = try? JSONDecoder().decode(ExtractItemsResponse.self, from: raw) {
            return decoded.items ?? decoded.ingredients ?? decoded.foodItems ?? []
        }
        if let arr = try? JSONDecoder().decode([String].self, from: raw) {
            return arr
        }
        return []
    }

    static func generateRecipes(
        ingredients: [String],
        packs: Set<DietPackID>
    ) async throws -> [GeneratedRecipe] {
        let data = try await SupabaseClient.shared.invokeRaw(
            "generate-recipes",
            body: [
                "ingredients": ingredients,
                "restrictions": RestrictionsFromPrefs.coreRestrictions(for: packs),
                "dietBrief": RestrictionsFromPrefs.dietBrief(for: packs),
                "preferences": packs.map(\.rawValue),
            ]
        )
        if let wrap = try? JSONDecoder().decode(GenerateRecipesResponse.self, from: data),
           let recipes = wrap.recipes {
            return recipes
        }
        if let arr = try? JSONDecoder().decode([GeneratedRecipe].self, from: data) {
            return arr
        }
        // Flexible parse
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let list = json["recipes"] as? [[String: Any]] {
            return list.compactMap { dict in
                guard let title = dict["title"] as? String else { return nil }
                return GeneratedRecipe(
                    title: title,
                    description: dict["description"] as? String,
                    ingredients: dict["ingredients"] as? [String],
                    instructions: (dict["instructions"] as? [String]) ?? (dict["steps"] as? [String]),
                    cookTime: dict["cookTime"] as? String ?? dict["time"] as? String,
                    difficulty: dict["difficulty"] as? String,
                    plating: dict["plating"] as? String,
                    garnish: dict["garnish"] as? String,
                    finishedLook: (dict["finishedLook"] as? String) ?? (dict["finished_look"] as? String)
                )
            }
        }
        return []
    }

    static func coCreateRecipe(prompt: String, packs: Set<DietPackID>) async throws -> GeneratedRecipe {
        let data = try await SupabaseClient.shared.invokeRaw(
            "ai-co-create-recipe",
            body: [
                "prompt": prompt,
                "message": prompt,
                "restrictions": RestrictionsFromPrefs.coreRestrictions(for: packs),
                "dietBrief": RestrictionsFromPrefs.dietBrief(for: packs),
            ]
        )
        if let recipe = try? JSONDecoder().decode(GeneratedRecipe.self, from: data) {
            return recipe
        }
        if let wrap = try? JSONDecoder().decode(CoCreateResponse.self, from: data) {
            if let r = wrap.recipe { return r }
            return GeneratedRecipe(
                title: wrap.title ?? "Your recipe",
                description: wrap.description,
                ingredients: wrap.ingredients,
                instructions: wrap.instructions,
                cookTime: nil,
                difficulty: nil
            )
        }
        throw SupabaseError.message("Could not co-create recipe")
    }

    static func modifyRecipe(
        recipe: GeneratedRecipe,
        instruction: String,
        packs: Set<DietPackID>
    ) async throws -> GeneratedRecipe {
        let data = try await SupabaseClient.shared.invokeRaw(
            "ai-modify-recipe",
            body: [
                "instruction": instruction,
                "recipe": [
                    "title": recipe.title,
                    "description": recipe.description as Any,
                    "ingredients": recipe.ingredients as Any,
                    "instructions": recipe.instructions as Any,
                ],
                "restrictions": RestrictionsFromPrefs.coreRestrictions(for: packs),
            ]
        )
        if let r = try? JSONDecoder().decode(GeneratedRecipe.self, from: data) { return r }
        if let wrap = try? JSONDecoder().decode(CoCreateResponse.self, from: data), let r = wrap.recipe {
            return r
        }
        throw SupabaseError.message("Modify failed")
    }

    static func youtubeRecipes(query: String) async throws -> [YoutubeVideo] {
        let data = try await SupabaseClient.shared.invokeRaw(
            "youtube-recipes",
            body: ["query": query, "dish": query]
        )
        if let wrap = try? JSONDecoder().decode(YoutubeResponse.self, from: data) {
            return wrap.videos ?? []
        }
        return []
    }

    static func zeroWaste(recipeTitle: String, ingredients: [String]) async throws -> [String] {
        let data = try await SupabaseClient.shared.invokeRaw(
            "generate-zero-waste",
            body: [
                "title": recipeTitle,
                "ingredients": ingredients,
            ]
        )
        if let wrap = try? JSONDecoder().decode(ZeroWasteResponse.self, from: data) {
            return wrap.tips ?? wrap.ideas ?? []
        }
        return []
    }

    static func saveRecipeToBank(recipe: GeneratedRecipe, pathway: String) async throws {
        _ = try await SupabaseClient.shared.invokeRaw(
            "save-recipe-to-bank",
            body: [
                "title": recipe.title,
                "description": recipe.description as Any,
                "ingredients": recipe.ingredients as Any,
                "instructions": recipe.instructions as Any,
                "pathway": pathway,
                "source": "druidloop-ios",
            ]
        )
    }

    static func freshnessTracker(imageDataURL: String) async throws -> FreshnessResponse {
        try await SupabaseClient.shared.invoke(
            "freshness-tracker",
            body: ["imageData": imageDataURL]
        )
    }

    static func recipeImagery(title: String, description: String?) async throws -> URL? {
        try await recipeImageryPlated(
            recipeIdea: title,
            ingredients: nil,
            instructions: nil,
            plating: description,
            garnish: nil,
            finishedLook: description,
            sourcePathway: "photo-to-recipe"
        )
    }

    /// Same plated chef-grade engine as Eat Sattvic web (`recipe-imagery-agent`).
    static func recipeImageryPlated(
        recipeIdea: String,
        ingredients: [String]?,
        instructions: [String]?,
        plating: String?,
        garnish: String?,
        finishedLook: String?,
        sourcePathway: String
    ) async throws -> URL? {
        var body: [String: Any] = [
            "recipeIdea": recipeIdea,
            "stage": "plated",
            "creative": true,
            "responseFormat": "url",
            "engine": "openai",
            "sourcePathway": sourcePathway,
        ]
        if let ingredients { body["ingredients"] = ingredients }
        if let instructions { body["instructions"] = instructions }
        if let plating { body["plating"] = plating }
        if let garnish { body["garnish"] = garnish }
        if let finishedLook { body["finishedLook"] = finishedLook }

        let data = try await SupabaseClient.shared.invokeRaw("recipe-imagery-agent", body: body)
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let urlStr = (json["imageUrl"] as? String) ?? (json["url"] as? String),
               let url = URL(string: urlStr) {
                return url
            }
            // Some responses return data URLs
            if let b64 = json["imageUrl"] as? String, b64.hasPrefix("data:image") {
                return URL(string: b64)
            }
        }
        return nil
    }

    static func platedImage(for recipe: GeneratedRecipe, pathway: String) async -> URL? {
        try? await recipeImageryPlated(
            recipeIdea: recipe.title,
            ingredients: recipe.ingredients,
            instructions: recipe.instructions,
            plating: recipe.plating,
            garnish: recipe.garnish,
            finishedLook: recipe.finishedLook ?? recipe.description,
            sourcePathway: pathway
        )
    }
}
