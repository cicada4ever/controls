# Control Center Builder (iOS 18+)

Native SwiftUI + WidgetKit + App Intents + SwiftData iOS project for building configurable Apple-native Control Center controls (`ControlWidgetButton` and `ControlWidgetToggle`).

## Opening & Building an IPA in Xcode

1. Open `ControlCenterBuilder.xcodeproj` directly in Xcode 16+ (or run `xcodegen generate` using `project.yml`).
2. Select your Apple Developer **Team** in **Signing & Capabilities** for both:
   - `ControlCenterBuilder`
   - `ControlsExtension`
3. Update the **Bundle Identifier** prefix and **App Group** (`group.com.cicada.Controls.T3DV5MD4YZ.shared` in `Shared/AppConstants.swift` and both `.entitlements` files) if deploying to your own developer account.
4. Select an iOS 18+ iPhone (or *Any iOS Device*) and run **Product → Archive** → **Distribute App** to export an `.ipa`.

## CLI Archive & IPA Export

```bash
xcodebuild -project ControlCenterBuilder.xcodeproj \
  -scheme ControlCenterBuilder \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath build/ControlCenterBuilder.xcarchive archive
```

## Architecture Notes

- **Finite compiled controls:** Two generic `ControlWidget` types (`CustomButtonControl`, `CustomToggleControl`) backed by `AppIntentControlConfiguration` and `AppIntentControlValueProvider`. Users bind unlimited saved configurations from Apple's Control Gallery.
- **Safe action chaining:** Pure Swift `ArithmeticParser`, `{{output}}` substitution across sequential actions, toggle state filtering, App Group SwiftData storage, and honest per-action background limitation notes.
- **Not yet compiled in this Linux sandbox:** Verify `[unverified]` runtime behaviors (locked-state clipboard writes, inactive Apple Music playback) on a real iPhone.
