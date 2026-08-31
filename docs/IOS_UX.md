# DruidLoop UX (reimagined for iOS)

Not a web port. Native loops:

1. **Guide** — orb + intent field + quick tiles (routes to Check/Cook journeys)
2. **Check** — Photo (analyze-food) · Barcode (Vision + OFF + multi-diet) · Menu URL (process-menu)
3. **Cook** — Photo pipeline · Voice/text co-create · Fridge list · Grandma · Fridge health
4. **Bank** — local cache + save-recipe-to-bank when signed in
5. **You** — multi-diet prefs + auth (same Supabase)

Hard floor on every path. Existing Eat Sattvic edge functions called as-is; `check-diet-compliance` is additive.
