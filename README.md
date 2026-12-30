# Controls

A native iOS app for building reusable action sequences and assigning them to configurable Control Center buttons and toggles. Controls is designed around the Control Center workflow; it does not add Home Screen widget families or a separate Lock Screen widget target.

## Action library

The action editor contains **57 registered action definitions** across 11 built-in categories. The library is searchable, can be filtered by category, and shows each action's execution mode and platform caveat before it is added to a sequence.

Current native actions include:

- **Device:** Haptic Feedback.
- **Productivity:** Start Timer, Stop Timer, Append to Scratchpad, Read Scratchpad, Clear Scratchpad.
- **Clipboard:** Read Clipboard, Copy Text.
- **Text:** Uppercase, Lowercase, Title Case, Trim Extra Spaces, Remove Line Breaks, Sort Lines, Remove Duplicate Lines, Reverse Lines, Word Count, Character Count, Find & Replace, Extract Email Addresses, Extract URLs, Clean Tracking Parameters, Add Line Numbers, Markdown Bullets/Quote, URL Encode/Decode, Base64 Encode/Decode, Format JSON, Minify JSON, Slugify Text.
- **Files:** Save Text File, Read Text File.
- **Media:** Play / Pause Media.
- **Network:** HTTPS Request (GET, POST, PUT, PATCH, DELETE).
- **Time:** Copy Current Date, Copy Current Time, Copy Date & Time Stamp, Days Until Date.
- **Utilities:** Random Number, Calculate, Generate UUID, Percentage Of, Round Number, Convert km ↔ mi, Convert °C ↔ °F, Flip a Coin, Roll Dice, SHA-256 Hash.
- **Logic:** Set Variable, Get Variable, Increment Counter, Toggle Boolean Flag.
- **Automation:** Send Notification, Validate URL, Run Shortcut Profile.

This is the first implementation tranche from the supplied 450-action catalog. Email/URL extraction uses local text processing, tracking cleanup only edits URL query items, and SHA-256 hashing uses CryptoKit. It does **not** claim that all 450 ideas are implemented yet. Restricted system controls, screenshot capture, screen recording, settings radios, HealthKit, EventKit, HomeKit, Live Activities, general If/Else block UI, repeat/loop blocks, nested saved flows, and other device-specific actions still need their own supported implementation or Apple Shortcuts bridge.

## Building sequences

A Control can contain multiple ordered actions. The editor supports:

- Reordering and removing steps.
- Searching the action library and filtering by category.
- Parameterized actions with required-field validation.
- Passing the previous step's result with `{{output}}`.
- Conditional steps for a toggle's Turning On and Turning Off states, plus exact-match conditions against the previous step's output.
- Shared variables, counters, and a persistent scratchpad.
- A configurable Control Center button or toggle, symbol, labels, tint, and confirmation options.

Text transforms default to the previous step's output, making sequences such as Read Clipboard → Clean Text → Copy Text possible.

## User categories and storage

Create user-defined categories, assign a system color tag, and organize saved controls into those collections. The main Controls list is searchable across control names, types, and category names.

- Saved controls and their action sequences are persisted with SwiftData in the shared App Group store. If an existing action payload cannot be decoded, Controls preserves the original bytes and blocks editing saves for that control instead of replacing the sequence with an empty list.
- Category definitions, variables, counters, scratchpad content, and timer state use the App Group UserDefaults store. Malformed category data is preserved rather than silently reset. Shortcut profile read-modify-write transactions are serialized between the app and Control Center extension with a shared App Group lock file. Each step can also be gated by an exact match against the previous step's output.
- Text files created by actions live in the app's shared `ActionFiles` directory.

## Control Center and execution

The WidgetKit extension exposes configurable `ControlWidgetButton` and `ControlWidgetToggle` controls using `AppIntentControlConfiguration`. Both call the same action engine used by the app's manual Run action.

App Intents declare `supportedModes = [.background]` for background-first execution. Apple's runtime documentation describes this as a supported/preferred mode, not a guarantee: execution can still depend on the intent type, code location, permissions, and current system conditions.

Execution labels:

| Label | Meaning |
|---|---|
| Background | Implemented to work in the background when the system permits. |
| Conditional | Depends on iOS privacy behavior, authorization, device state, or another system condition. |
| Opens App | Requires a foreground handoff; these should not be described as silent actions. |

### Apple Shortcuts bridge

iOS does not provide a public API for an app to enumerate or directly execute arbitrary personal shortcuts. Controls uses its existing notification-triggered personal automation bridge:

1. Create a Shortcut Profile in Controls.
2. Create a personal automation in Shortcuts that runs when it receives a Controls notification.
3. Filter on the profile's unique token.
4. Run the chosen personal shortcut.
5. Call Controls' state callback App Intent to update the Control Center value.

The new **Run Shortcut Profile** action can trigger an existing profile from a larger sequence. It requires notification authorization and a configured personal automation.

### Native system surface limitation

Apple documents controls as available from Control Center, the Lock Screen, and the Action button. Controls does not create separate Home Screen or Lock Screen widget families, but Apple determines where its native controls can be placed; the app cannot force a ControlWidget to exist only in Control Center.

## Platform restrictions

Third-party apps cannot silently toggle every protected iOS setting or invoke every system UI. Screenshot capture, screen recording, Wi-Fi/Bluetooth/airplane-mode changes, and similar features must use a supported Apple system action or a Shortcuts bridge where one exists. An action is only labeled Background when this code implements it; a catalog idea is not treated as an API.

## Project setup

- Deployment target: iOS 27.0.
- Swift: 6.0, complete strict concurrency.
- App UI: SwiftUI, NavigationStack, List, searchable, native Form and sheets.
- Control surface: WidgetKit Control Widgets and App Intents.
- Persistence: SwiftData plus App Group UserDefaults and shared files.
- No Home Screen widget target.

## Verification status

- Repository source inspected and changes reviewed.
- Apple documentation checked for Control Center controls, App Intent execution modes, and SwiftData model-container migration behavior.
- New regression tests added for action catalog registration and composable action execution.
- **No Xcode build, test run, Simulator/device session, or GitHub Actions workflow was run.**
