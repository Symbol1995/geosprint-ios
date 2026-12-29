# App Privacy release worksheet — GeoSprint 1.0

Checked 2026-12-29 against the exact Google Mobile Ads SwiftPM 13.13.0 archive (SHA256 matched the published Package.swift checksum) and Google UMP 3.1.0 archive (resolved by successful CI run 52546215639; SHA256 matched the published package). Owner published the seven labels on December 29, 2026; the summary screenshot confirmed the categories, purposes, linkage and Device ID tracking flag.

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

The app's own manifest lists local UserDefaults access reason CA92.1, no collected data, no app-level tracking SDK beyond the separately manifested Google SDK. The app does not intentionally collect user account, health, contact, precise location, or payment data. Local-only game progress does not need to be labeled as collected. SDK manifest purposes are the SDK's declared possibilities, not proof that the app exercises all purposes.

The user published Device ID tracking = Yes, matching the Google SDK manifest. The revised implementation requests Apple ATT only from adults who enabled ads and only after UMP reports that regional consent and a privacy options form are not required. All ads remain non-personalized (npa=1); publisher first-party ID remains disabled. When ATT is unavailable, denied, restricted or not determined (and in UMP-regulated regions regardless of ATT), Google's documented limited ads preference gad_has_consent_for_cookies=0 is applied prior to initialization and ad loading. Limited Ads disables local-identifier-dependent targeting and measurement, while Google may process fraud-prevention-only local storage and IP addresses; no region-specific consent is bypassed. UMP consent must be freshly verified; failed or unavailable permission/consent checks fail closed. Changing advertising choice invalidates pending ads. All gameplay including bonus rounds remains accessible without tracking, ad availability or consent. TestFlight and development use sample test ad unit IDs only; production flag remains disabled until CI and the published UMP refusal path are verified.


## Verified sources
- Apple: https://developer.apple.com/app-store/app-privacy-details/
- Apple: https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy/
- Apple API specification: https://developer.apple.com/sample-code/app-store-connect/app-store-connect-openapi-specification.zip
- Google: https://developers.google.com/admob/ios/privacy/data-disclosure
- Google: https://developers.google.com/admob/ios/privacy/ad-serving-modes
- Google: https://developers.google.com/admob/ios/privacy/strategies
- Google Limited Ads configuration: https://developers.google.com/admob/ios/global-settings
- Google Limited Ads and identifier restrictions: https://support.google.com/admob/answer/10105530
- Apple ATT guidance: https://developer.apple.com/support/user-privacy-and-data-use/
- Google Ads package: https://github.com/googleads/swift-package-manager-google-mobile-ads
- Google UMP package: https://github.com/googleads/swift-package-manager-google-user-messaging-platform/blob/3.1.0/Package.swift

GeoSprint EU/UK/Swiss consent notice and U.S. state opt-out notice both published and verified in AdMob, only GeoSprint app selected. Refusal enabled across regions. App Store Connect draft is not submitted. Release candidate workflow is owner-only and manual, gated on verified privacy and consent.
