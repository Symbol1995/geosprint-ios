# GeoSprint — Daily Country Quiz
A SwiftUI iPhone geography game: one synchronized UTC daily mystery (five clues, score out of five), region practice with offline data, optional harder bonus expeditions, history and streaks, shareable spoiler-free score, EN/DE/AR/FR/ES localizations. No sign-in or backend for gameplay.

## Build
Use an Apple Xcode 26.2+ environment with XcodeGen, e.g. GitHub Actions macOS. Run `xcodegen generate` and select GeoSprint scheme. The single manual CI workflow runs unit and UI tests and unsigned device compile. Google Mobile Ads SDK 13.13.0 pinned with SwiftPM. The app does not submit anything to App Store Connect. See `Docs/RELEASE-GATE.md`.

Data: GeoNames `countryInfo.txt`, CC BY 4.0, downloaded 2026-12-29 and transformed to `Resources/countries.json`; selected countries with reasonably stable listed capitals/currencies/languages. https://www.geonames.org/export/ — https://creativecommons.org/licenses/by/4.0/. Country pack can be rebuilt with `python3 scripts/generate_data.py`. Source fields are displayed conservatively; regional groupings follow the source, not a sovereignty claim.
