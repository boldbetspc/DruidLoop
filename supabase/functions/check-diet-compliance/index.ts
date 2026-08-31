import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

/**
 * NEW DruidLoop-only edge function.
 * Does not replace check-recipe-sattvic / analyze-food used by Eat Sattvic web.
 *
 * Body: {
 *   ingredients?: string[],
 *   rawText?: string,
 *   productName?: string,
 *   packIds: string[]   // e.g. ["sattvic","vegan","gluten_free"]
 * }
 */

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const HARD_FLOOR = [
  "meat", "chicken", "beef", "pork", "lamb", "turkey", "duck", "veal",
  "fish", "seafood", "shrimp", "prawn", "crab", "lobster", "anchovy", "tuna", "salmon",
  "egg", "eggs", "albumin",
];

// Minimal inlined packs for v1 bootstrap; later load from druidloop_diet_packs.
const PACKS: Record<string, { banned: string[]; allowedExceptions: string[]; displayName: string }> = {
  sattvic: {
    displayName: "Sattvic",
    banned: ["onion", "garlic", "leek", "shallot", "alcohol", "wine", "beer", "rum", "coffee", "vinegar", "mushroom"],
    allowedExceptions: ["ginger", "whey", "milk", "ghee", "butter", "cream", "paneer", "yogurt"],
  },
  vegetarian: { displayName: "Vegetarian", banned: [], allowedExceptions: [] },
  vegan: {
    displayName: "Vegan",
    banned: ["milk", "cream", "butter", "ghee", "cheese", "yogurt", "whey", "casein", "lactose", "honey", "gelatin"],
    allowedExceptions: [],
  },
  gluten_free: {
    displayName: "Gluten free",
    banned: ["wheat", "barley", "rye", "malt", "gluten", "semolina", "spelt", "breadcrumbs"],
    allowedExceptions: [],
  },
  lactose_intolerant: {
    displayName: "Lactose intolerant",
    banned: ["milk", "lactose", "whey", "cream", "milk powder", "milk solids"],
    allowedExceptions: ["ghee"],
  },
  jain: {
    displayName: "Jain",
    banned: ["onion", "garlic", "potato", "carrot", "beet", "radish", "ginger", "yam"],
    allowedExceptions: [],
  },
  kosher: {
    displayName: "Kosher (veg)",
    banned: ["shellfish", "shrimp", "gelatin", "lard", "carmine"],
    allowedExceptions: [],
  },
  veg_keto: {
    displayName: "Veg-Keto",
    banned: ["sugar", "wheat", "rice", "potato", "corn", "bread", "pasta", "honey"],
    allowedExceptions: ["stevia", "erythritol", "cheese", "cream", "butter", "ghee"],
  },
};

const escapeRegex = (s: string) => s.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
const wordHit = (text: string, term: string) =>
  new RegExp(`\\b${escapeRegex(term)}(?:es|s)?\\b`, "i").test(text);

function findHits(text: string, terms: string[]): string[] {
  const hits: string[] = [];
  for (const t of terms) {
    if (wordHit(text, t)) hits.push(t);
  }
  return Array.from(new Set(hits));
}

function splitIngredients(raw: string, list?: string[]): string[] {
  if (Array.isArray(list) && list.length) return list.map(String);
  return raw
    .split(/[,;]+/)
    .map((s) => s.trim())
    .filter((s) => s.length > 0 && s.length < 120);
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  try {
    const body = await req.json();
    const packIds: string[] = Array.isArray(body.packIds) ? body.packIds.map(String) : ["vegetarian"];
    const productName = typeof body.productName === "string" ? body.productName : "";
    const rawText = typeof body.rawText === "string" ? body.rawText : "";
    const ingredients = splitIngredients(rawText, body.ingredients);
    const blob = ingredients.join(", ").toLowerCase();

    const hardHits = findHits(blob, HARD_FLOOR);
    const hardPass = hardHits.length === 0;

    const perPack = packIds.map((id) => {
      const pack = PACKS[id];
      if (!pack) {
        return { id, displayName: id, pass: hardPass, hits: hardHits, error: "unknown_pack" };
      }
      if (!hardPass) {
        return { id, displayName: pack.displayName, pass: false, hits: hardHits, hardFloor: true };
      }
      const hits = findHits(blob, pack.banned).filter((h) => {
        // crude exception: if exception term also present as own word, drop soft conflicts later
        return !pack.allowedExceptions.some((ex) => wordHit(h, ex));
      });
      return {
        id,
        displayName: pack.displayName,
        pass: hits.length === 0,
        hits,
      };
    });

    const overallPass = hardPass && perPack.every((p) => p.pass);

    return new Response(
      JSON.stringify({
        overallPass,
        hardFloor: { pass: hardPass, hits: hardHits },
        productName,
        ingredients,
        perPack,
        engine: "druidloop-check-diet-compliance@1",
      }),
      { headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (e) {
    return new Response(JSON.stringify({ error: (e as Error).message }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
