# DruidLoop — solid plan (native iOS + shared Supabase)

## 1. Principles

1. **Separate workspace** — `/Boldbets/DruidLoop` only. Never modify `eat-sattvic-main` source for DruidLoop features.
2. **Same Supabase project** — Auth, products, recipes DB; extend **additively**.
3. **Hard floor** — every check rejects meat, fish, seafood, eggs, and non-veg flesh first.
4. **Prefs engine** — diet packs are data (JSON), not hardcoded `if (sattvic)` trees.
5. **Mobile-native** — SwiftUI, Vision/AVFoundation barcode, offline prefs cache, glanceable pass/fail UI.

## 2. Feature parity (Eat Sattvic → DruidLoop)

| Eat Sattvic web | DruidLoop iOS | Mobile adaptation |
|---|---|---|
| Photo food check | Camera + Photos → `analyze-food` wrapper / new multi-diet analyze | Full-screen camera, one-tap Check |
| Barcode scan | Native barcode → OFF + `check-diet-compliance` | Instant stop-on-match, torch, haptic |
| Sattvic-only result | Multi-pref result cards (per selected pack) | Segmented “why failed” chips |
| Recipe generate / chat | Same edge functions + diet filters in prompts | Bottom sheet composer, voice later |
| Menu / QR scan | Camera + `process-menu` | Share sheet from Photos |
| Recipe bank / grandma | Same tables; DruidLoop-branded UI | Lists + pull-to-refresh |
| Friends / fridge (if used) | Phase 2 | Widgets / Live Activities later |

## 3. Prefs engine (feasibility: high)

```
ingredients[] + user_prefs[]
        ↓
  HARD_FLOOR (meat/fish/eggs)  → fail fast
        ↓
  for each selected pack: match rules (word-boundary + exceptions)
        ↓
  { overallPass, perPack: [{ id, pass, hits[] }] }
```

- Packs live in `shared/diet-packs/*.json` and are mirrored into Supabase (`druidloop_diet_packs`).
- Client caches packs; server is source of truth for scoring.
- Adding “Halal-veg” later = new JSON pack + deploy; no app rewrite.

## 4. Supabase strategy (do not break web)

| Change type | Approach |
|---|---|
| New tables | `druidloop_user_prefs`, `druidloop_diet_packs`, `druidloop_scan_history` |
| New edge functions | `check-diet-compliance`, `analyze-food-multi` (optional) |
| Existing functions | Call as-is from iOS where useful; **do not** change request/response shapes used by web |
| Auth | Same Supabase Auth; DruidLoop uses its own Apple bundle ID redirect / deep links |
| RLS | Policies scoped so web rows stay untouched; DruidLoop tables isolated by prefix |

## 5. iOS architecture (next-gen)

- **SwiftUI** + Observation, NavigationStack, TabView.
- **Tabs:** Scan · Check · Recipes · Profile (prefs).
- **Services:** `SupabaseClient`, `BarcodeScannerService`, `DietEngine` (local preview), `OpenFoodFactsClient`.
- **Onboarding:** pick prefs once → home always shows active packs.
- **Result UX:** big Pass/Fail, then expandable per-diet rows (Sattvic ✓, Vegan ✗ lactose, …).
- **Later:** App Intents (“Is this gluten-free?”), Widget, Watch glance.

## 6. Phased delivery

| Phase | Deliverable |
|---|---|
| **P0** | Repo + plan + diet pack JSON + additive SQL stubs + SwiftUI shell |
| **P1** | Auth + prefs onboarding + barcode → OFF → `check-diet-compliance` |
| **P2** | Camera food analyze multi-diet + result UX polish |
| **P3** | Recipes parity (generate / modify / bank) filtered by prefs |
| **P4** | Menu scan, history, polish, TestFlight |

## 7. Explicit non-goals (now)

- Do not fork or rewrite Eat Sattvic web.
- Do not remove dairy globally (vegan pack handles that).
- Do not ship meat-inclusive “kosher meat” modes — hard floor always applies.
