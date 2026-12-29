# App Privacy release worksheet — GeoSprint 1.0

Checked 2026-12-29 against the exact Google Mobile Ads SwiftPM 13.13.0 archive (SHA256 matched the published Package.swift checksum) and Google UMP 3.1.0 archive (resolved by successful CI run 52546215639; SHA256 matched the published package). This is an evidence worksheet, not a declaration already published in App Store Connect.

## Apple API limitation
Apple's official App Store Connect OpenAPI specification v4.6.1 (1,032 paths) has no endpoint for the App Privacy data collection questionnaire / nutrition labels. Those answers must be saved and published through the App Privacy web UI. The policy URL is already saved in five locales. Do not select 'No data collected': optional advertising and consent SDKs can collect data, even though quiz progress stays locally.

## Data category map
The exact mobile ads binary lists the following data types and purposes. The UMP SDK also declares coarse location, performance data and product interaction for app functionality, without linkage or tracking. The combined worksheet therefore includes:

| Apple data type | Google Mobile Ads manifest linked? | Google Mobile Ads manifest tracking? | Declared purposes (combined SDKs) |
|---|---|---|---|
| Coarse Location | Yes | No | Third-party advertising, analytics, developer advertising, app functionality (UMP) |
| Device ID | Yes | Yes — SDK capability | Third-party advertising, analytics, developer advertising |
| Advertising Data | Yes | No | Third-party advertising, analytics, developer advertising |
| Product Interaction | Yes | No | Third-party advertising, analytics, developer advertising, app functionality (UMP) |
| Crash Data | No | No | Analytics |
| Performance Data | No | No | Third-party advertising, analytics, developer advertising, app functionality (UMP) |
| Other Diagnostic Data | No | No | Third-party advertising, analytics, developer advertising |

The app's own manifest lists local UserDefaults access reason CA92.1, no collected data, no tracking. The app does not intentionally collect user account, health, contact, precise location, or payment data. Local-only game progress does not need to be labeled as collected. SDK manifest purposes are the SDK's declared possibilities, not proof that the app exercises all purposes. The release intentionally requests `npa=1`, disables publisher first-party ID, and does not request ATT or IDFA. Google states non-personalized ads still may involve identifiers for frequency capping and reporting. The SDK's Device ID tracking flag must be reconciled with the actual nonpersonalized configuration and Apple ATT definition before submitting a final tracking declaration; do not mechanically mark 'no tracking' or indicate ATT consent was obtained. If tracking actually occurs, ATT permission is required and the implementation must change before enabling it. Maintain the production ads flag off until the app-specific consent notices plus honest Apple labels and test-ad consent behavior are verified.

## Verified sources
- Apple: https://developer.apple.com/app-store/app-privacy-details/
- Apple: https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/
- Apple API specification: https://developer.apple.com/sample-code/app-store-connect/app-store-connect-openapi-specification.zip
- Google: https://developers.google.com/admob/ios/privacy/data-disclosure
- Google: https://developers.google.com/admob/ios/privacy/ad-serving-modes
- Google: https://developers.google.com/admob/ios/privacy/strategies
- Google Ads package: https://github.com/googleads/swift-package-manager-google-mobile-ads
- Google UMP package: https://github.com/googleads/swift-package-manager-google-user-messaging-platform/blob/3.1.0/Package.swift

GeoSprint EU/UK/Swiss consent notice and U.S. state opt-out notice both published and verified in AdMob, only GeoSprint app selected. Refusal enabled across regions. App Store Connect draft is not submitted. Release candidate workflow is owner-only and manual, gated on verified privacy and consent.
