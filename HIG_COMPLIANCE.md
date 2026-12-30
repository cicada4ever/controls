# Interface and HIG Review

**App:** Controls  
**Target:** iOS 27.0+ / Swift 6  
**HIG check date:** 2026-12-31  
**Reviewer:** Source-level review  
**✔ verified rule count:** 4  
**◐ unverified rule count:** 5

## Compliance table

| Screen / element | Current HIG page read (and date) | System component used | Custom parts and why | Number origins | Tags | Deviations / verification |
|---|---|---|---|---|---|---|
| Main Controls list | Controls (2026-12-31), Searching (not read) | SwiftUI NavigationStack, List, Section, searchable, Menu | Custom row composition retains separate edit/run/overflow actions in one native List row. | System components | ◐ | Source reviewed; Simulator, Dynamic Type and accessibility checks not run. |
| Searchable action library | Searching (not read) | SwiftUI searchable, List, Picker, Section | Category filter and result rows are app data, not a custom search control. | System components | ◐ | Search and no-results states reviewed in source only. |
| User categories and color tags | Controls (2026-12-31) | SwiftUI Picker, Form, List section headers | User-defined collection names and Apple system-color tags organize saved controls. | User-defined category data | ◐ | Category storage and SwiftData additive schema change need a real migration/device check. |
| Action editor | Controls (2026-12-31) | SwiftUI Form, Picker, TextField, sheet, toolbar | Dynamic parameter fields are generated from action definitions; required inputs block saving. | Action definition metadata | ◐ | No visual or VoiceOver audit run. |
| Control Center button and toggle | Controls (2026-12-31); WidgetKit Creating controls (2026-12-31) | ControlWidgetButton, ControlWidgetToggle, AppIntentControlConfiguration | Configurable app-owned actions and toggles use Apple's control templates. | Native WidgetKit templates | ✔ | Control title, value, hint, symbol, tint, privacy and configuration are represented in the existing extension. No device placement test run. |
| App Intent runtime | App Intent supportedModes (2026-12-31) | AppIntent, SetValueIntent, supportedModes | Intents request background-first execution and reuse the same action engine. | Apple API contract | ✔ | supportedModes is guidance to the system, not a guarantee of background execution in every condition. |
| Persisted control model | SwiftData ModelContainer (2026-12-31) | SwiftData ModelContainer / ModelContext | Additive collectionName field stores the category assignment; App Group UserDefaults stores user category definitions. | SwiftData schema / App Group storage | ✔ | Apple documents automatic migrations; actual migration has not been exercised on an existing user store. |
| Apple Shortcuts bridge | Controls (2026-12-31); App Intents supportedModes (2026-12-31) | UserNotifications and App Intents | A profile's token-triggered personal automation invokes the user's selected Shortcut and reports state through a callback intent. | User profile token and local notification | ✔ | Requires notification authorization and user-created automation; arbitrary personal Shortcut enumeration/invocation is not available to third-party apps. |

## Control placement boundary

Apple's HIG explicitly describes controls as available from Control Center, the Lock Screen, and the Action button. WidgetKit's ControlWidget APIs provide this shared system control surface; there is no app API here to restrict a native ControlWidget to Control Center alone.

Controls remains Control Center-first and does not add Home Screen widget families or a separate Lock Screen widget extension. However, iOS may offer the same native controls in its other supported placements. This is a platform behavior, not an extra widget design in the app.

## Liquid Glass

The app continues to rely on system-managed Liquid Glass for navigation and toolbar chrome. The action library and category content use standard List and Form materials rather than glass cards or decorative glass backgrounds. The existing symbol picker uses GlassEffectContainer and glassEffect for its interactive symbol choices. No new custom glass treatment was introduced in this change.

## Background execution and action labels

The action editor distinguishes Background, Conditional, and Opens App actions. App Intents use supportedModes with the background option. Apple's documentation says supportedModes expresses the modes an intent supports; the system may still consider intent type, code location, permissions, and runtime conditions. The UI therefore does not promise that every action always runs without foregrounding.

Clipboard access, media control, notifications, and the Shortcuts trigger have additional permission, privacy, session, or automation dependencies. Restricted iOS radios and capture actions are not represented as native actions unless a supported system integration exists.

## Widgets / Live Activities / Notifications

- Widget families: no Home Screen widget family or separate Lock Screen widget extension. The extension registers Control Widgets.
- Native Control Widget placements: Control Center, Lock Screen, and Action button availability is determined by iOS.
- Live Activities: none added in this tranche.
- Notifications: local notifications are used for timers and Shortcuts bridge triggers. Shortcuts triggers use the Active interruption level; no Time Sensitive or Critical notification is used.
- Sensitive content: controls with the existing authentication setting use privacy-sensitive presentation.
- No live device check was performed for locked-device redaction or notification delivery.

## Accessibility and appearance matrix

| Configuration | Screens / patterns tested | Result / evidence | Unverified items |
|---|---|---|---|
| Light Mode | Source review | Uses standard system controls and semantic colors | Runtime screenshots |
| Dark Mode | Source review | Uses system colors and List/Form | Runtime screenshots |
| Largest Dynamic Type | Not run | — | All screens |
| VoiceOver | Not run | — | Rotor order, labels, hints |
| Reduce Motion | Not run | — | Symbol transitions |
| Reduce Transparency | Not run | — | Existing symbol picker glass |
| Increase Contrast | Not run | — | Category tints and secondary text |
| Bold Text / Button Shapes | Not run | — | All screens |
| RTL | Not run | — | Layout and localized strings |
| Keyboard / pointer / Switch Control / Voice Control | Not run | — | Input and action-library navigation |

## Verification status

- Apple controls HIG and WidgetKit controls documentation reviewed on 2026-12-31.
- App Intent supportedModes and SwiftData ModelContainer documentation reviewed on 2026-12-31.
- Source-level review performed for changed files and action catalog registration.
- No Xcode build, unit tests, Simulator, device, performance profile, accessibility audit, or live Shortcuts automation test was run.
