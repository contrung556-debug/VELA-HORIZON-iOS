# VELA HORIZON for iOS

Privacy-minded navigation for iPhone, built with SwiftUI, MapLibre Native and Core Location.

## Current milestone
- SwiftUI navigation dashboard with dark VELA styling.
- MapLibre map view.
- Real device location via Core Location (permission prompt, live location updates, recenter).
- Current speed display when speed is available from GPS.
- GitHub Actions build workflow for an unsigned iOS Simulator build.

## Build
1. Install Xcode 16 or later and XcodeGen.
2. Run `xcodegen generate`.
3. Open `VELAHorizon.xcodeproj` in Xcode.
4. Select an iPhone simulator and build.

The first map style uses the public OpenFreeMap Liberty style. Public map services have usage policies and are not a guaranteed offline tile source.

## Roadmap
1. GPS + live map (this milestone)
2. Place search and geocoding
3. Route calculation and turn-by-turn guidance
4. Vietnamese voice guidance
5. Offline map packs
6. CarPlay, subject to Apple's CarPlay navigation entitlement and review.

## Important
This repository is an independent iOS implementation. It does not contain a port of the Android Vela app. Before reusing code from the Android Vela repository, review its GPL-3.0 obligations and preserve required notices/source availability.
