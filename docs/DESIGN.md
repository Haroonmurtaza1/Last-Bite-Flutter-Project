# LastBite visual direction

Subject: end-of-day food bags moving from shop counter to customer or charity pickup. Audience: customers checking short pickup windows, busy shop staff, and charity collectors. Main job: make availability and pickup instructions clear. Assumption: English-language Android demo.

Raw material: bakery label, paper pickup ticket, counter, closing time, bread crust, charity handoff, market sign.

| Role | Hex | Use |
| --- | --- | --- |
| Leaf | `#1F5138` | Primary action and active navigation |
| Ink | `#182821` | Body text |
| Chalk | `#F5F7F2` | Background |
| Wheat | `#E5A744` | Price and pickup time |
| Pale leaf | `#DDEBDD` | Quiet surfaces |
| Error | `#A42D28` | Errors |

Use platform Roboto to stay readable offline. Type scale: display 30/36 bold; heading 22/28 semibold; title 18/24 semibold; body 16/24 regular; detail 14/20 medium. Check text contrast at 4.5:1, large text and control contrast at 3:1; aim for 48 dp touch targets.

Checked pairs: ink/chalk 14.27:1, white/leaf 9.16:1, ink/wheat 7.29:1, error/chalk 6.52:1, leaf/pale leaf 7.42:1.

Layout: compact shop rows, with price and pickup window forming a clear ticket-like band. Align names, quantities and times left.

```text
+----------------------------------+
| LastBite               Favourites |
| Food available near you           |
| [food] [price] [distance]          |
| Shop name                 1.2 km  |
| Bakery bag                        |
| Rs 350        Pick up 7:00–8:00   |
| [View bag]                       |
+----------------------------------+
```

The pickup ticket is the single bold element. Borders distinguish offers or statuses; avoid identical shadow cards. Use short user-triggered motion and respect reduced-motion settings. Errors explain the next step. Empty states offer an action.

Revision after self-check: an initial cream-and-clay direction resembled a generic food app, so market green, chalk and wheat replaced it. Decorative gradients and repeated shadow cards were removed from the direction.

Critique: light and dark theme tokens (`lib/core/theme.dart`) and the customer, shop and charity screens are implemented and checked via widget-tree inspection, `flutter analyze` and `flutter test`. The Android SDK/emulator toolchain and Firebase project `lastbite-3d900` client configuration are set up, and the debug APK builds and launches on the Android emulator; live device/emulator inspection of 360 dp layout, focus order, larger system text, light/dark themes and reduced motion remains open alongside the manual three-role demo check in `docs/TASKS.md` (task 6).

The revised app uses bag photographs as the primary visual in offer rows and details, keeps the ticket band for price and pickup time, and uses short concept copy such as “Good food deserves a second chance.” The Flutter adaptation of the design-taste-frontend skill uses a single colour and spacing system, plain action labels, and short entry motion. Its HTML layout checker does not apply to this native Android interface; device layout and reduced-motion checks remain manual.
