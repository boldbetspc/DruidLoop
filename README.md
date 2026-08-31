# DruidLoop

Native **iOS** app for food & recipe checking across multiple dietary preferences — built as a **separate project** from Eat Sattvic. Shares the same Supabase project with **additive-only** backend changes so the web app stays unbroken.

**Repo:** https://github.com/boldbetspc/DruidLoop  
**Open in Xcode:** `ios/DruidLoop.xcodeproj`

## Hard floor (all diets)

No meat, fish, eggs, or other non-vegetarian animal flesh. Dairy is allowed unless a selected preference forbids it (e.g. vegan, lactose-intolerant, Jain variants).

## Launch preferences (v1)

| Preference | Intent |
|---|---|
| Sattvic | Vedic sattvic rules (onion/garlic/etc. as configured) |
| Vegetarian | Lacto-ovo excluded: no meat/fish; eggs out per hard floor |
| Vegan | No animal products including dairy & honey |
| Gluten-free | No wheat/barley/rye/gluten sources |
| Lactose-intolerant | No lactose / milk sugars; clarify whey/casein policy in prefs |
| Jain | No root vegetables / strict Jain pack |
| Kosher | Kosher rules (pareve/dairy/meat — meat always blocked by hard floor) |
| Veg-Keto | Vegetarian + keto macros constraints |

More packs can be added later without changing the iOS client contract.

## Repo layout

```
DruidLoop/
  docs/                 # Product & architecture plans
  ios/DruidLoop/        # SwiftUI app sources
  supabase/             # ADDITIVE migrations + NEW edge functions only
  shared/               # Diet pack definitions (source of truth for rules)
```

## Safety rule for backend

- **Never** edit Eat Sattvic’s existing function contracts in a breaking way.
- Prefer **new** functions (`check-diet-compliance`, …) and **new** tables (`druidloop_*`).
- Eat Sattvic web continues calling existing endpoints unchanged.

## Next steps

See [docs/PLAN.md](docs/PLAN.md).
