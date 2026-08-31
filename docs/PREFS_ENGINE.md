# Diet pack contract

Each pack is JSON. The engine unions **hits** from `banned` with word-boundary matching, minus `allowedExceptions`, then applies pack-specific notes.

Global hard floor is applied **before** every pack (meat, fish, seafood, eggs).

```json
{
  "id": "vegan",
  "displayName": "Vegan",
  "version": 1,
  "banned": ["milk", "cream", "whey", "honey"],
  "allowedExceptions": [],
  "notes": "No animal products."
}
```
