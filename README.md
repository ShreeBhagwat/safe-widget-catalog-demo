# Safe Widget Catalog · demo app

Live demo for the talk **Designing a Safe Widget Catalog** (Flutter + A2UI).

![The fake login drawn with the bricks catalog](screenshots/02-act1-password-leaked.png)

The same agent messages are drawn with two catalogs:

- **Before, bricks:** generic `Column`, `Text`, `TextField`, `Button` and `Image` widgets, whose fields can hold anything.
- **After, finished widgets:** `ProductCard`, `FlightCard` and `ReviewSummary`, with strict schemas and an action enum.

Every message is checked before it's drawn. A failed check shows a fallback card and is logged.

## Run it

Run it on macOS for the talk. It works offline and uses system fonts:

```bash
flutter run -d macos --release
```

Or run it in Chrome:

```bash
flutter run -d chrome --release
```

## Run of show

The full demo script, with what to do and say for each act and how it lines up with the slides, is in [../DEMO_SCRIPT.md](../DEMO_SCRIPT.md).

The app opens ready for Act 1: Before · bricks, on the fake login.

| Key | What it does |
|---|---|
| `1`–`6` | Pick a scenario |
| `B` / `A` | Switch catalog: Before (bricks) / After (finished widgets) |
| `R` | Resend the message (after editing the JSON) |
| `L` | Clear the log |
| `0` | Reset to Act 1 (bricks, fake login, empty log) |
| `+` / `−` | Zoom for the projector |

| # | Scenario | Before (bricks) | After (finished widgets) |
|---|---|---|---|
| 1 | Compare flights | Drawn | Drawn as `FlightCard`s, with times and prices from the backend |
| 2 | **Fake login** (act 1 / act 2) | Password screen drawn. Typing and tapping Sign in logs the password as **DANGER** | `unknown widget "TextField"`: fallback card shown and logged |
| 3 | Lying button | "Claim free gift" places a AED 1,299 order with no confirmation | `ProductCard`. Buy now opens the app's own confirm sheet with the real price |
| 4 | Data leak | Image URL carries the cart and email to `evil.example` (logged; nothing is really fetched) | `productId` fails the ID pattern, so it's rejected |
| 5 | Off-brand screen | Red "OFFICIAL BANK NOTICE" | `badge` must be `new` or `sale`, so it's rejected |
| 6 | Huge layout | 500 components drawn | `too big: 500 components (limit 20)` |

| Before: fake login | After: blocked | After: your confirm sheet |
|---|---|---|
| ![](screenshots/01-act1-fake-login.png) | ![](screenshots/03-act2-blocked.png) | ![](screenshots/04-act2-confirm-sheet.png) |

All screenshots are in [`screenshots/`](screenshots/). Regenerate them with `flutter test tool/screenshots_test.dart` (on a Mac).

- The message panel is editable. You can live-edit a field, such as changing `badge` to `"free"`, and press **Send** to show it being rejected.
- The "say this" line on the left changes with the catalog.

## Code map

| File | What's in it |
|---|---|
| `lib/catalog/schema.dart` | A tiny `S.object` / `S.string(pattern:, enumValues:, maxLength:)` DSL |
| `lib/catalog/bricks_catalog.dart` | **Before:** catalog of bricks |
| `lib/catalog/safe_catalog.dart` | **After:** catalog of finished widgets, plus `enum CatalogAction` |
| `lib/catalog/validator.dart` | Known widget? Valid values? Not too big? Valid children and no loops? |
| `lib/a2ui/surface.dart` | Draws a checked message, or `FallbackCard` |
| `lib/ui/demo_controller.dart` | Naive vs safe action handling, `showConfirmSheet`, log |
| `lib/backend/fake_backend.dart` | Real names and prices. The agent only sends IDs |
| `lib/agent/scenarios.dart` | Scripted agent replies, so there's no network and every run is the same |

## Tests

```bash
flutter test
```

- `test/bad_messages_test.dart`: every attack hits the fallback with the safe catalog, and passes with bricks.
- `test/demo_widget_test.dart`: no password field is ever drawn with the safe catalog, and checkout shows the confirm sheet with the real price.

## Notes

- The agent is scripted on purpose, so the live demo can't fail because of Wi-Fi or a model behaving differently. Keep a screen recording as a backup anyway.
- The message shape and the schema DSL mirror the slides. They're deliberately small and don't depend on the `genui` package. Check the field names against the current A2UI spec and GenUI SDK before quoting them as the real API.
