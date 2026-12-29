import Foundation

/// Ad selection is deliberately fail-closed. Legal consent must be refreshed
/// through UMP; ATT is a separate permission, never overridden by that consent.
enum AdPrivacyMode: String, Equatable {
    case off, limited, nonPersonalized
}

struct AdPrivacyPolicy {
    static func mode(adultAdsEnabled: Bool, consentReady: Bool,
                     regionalConsentNotRequired: Bool,
                     trackingAuthorized: Bool) -> AdPrivacyMode {
        guard adultAdsEnabled, consentReady else { return .off }
        // Do not infer consent to tracking from UMP's canRequestAds. When a
        // regional consent form applies, keep this launch limited regardless of
        // the user's choices; ATT is never requested after a local refusal.
        return regionalConsentNotRequired && trackingAuthorized ? .nonPersonalized : .limited
    }

    static func mayRequestTracking(adultAdsEnabled: Bool, consentReady: Bool,
                                   regionalConsentNotRequired: Bool) -> Bool {
        adultAdsEnabled && consentReady && regionalConsentNotRequired
    }
}
