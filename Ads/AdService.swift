import SwiftUI
import UIKit
import StoreKit
import GoogleMobileAds
import UserMessagingPlatform

@MainActor final class AdService: NSObject, ObservableObject, FullScreenContentDelegate {
    @Published private(set) var busy = false
    @Published private(set) var canRequest = false
    @Published private(set) var privacyOptionsRequired = false
    @Published private(set) var bannerID = "ca-app-pub-3940256099942544/2435281174"
    private var allowed = false
    private var starting = false
    private var initialized = false
    private var live = false
    private var rewarded: RewardedAd?
    private var interstitial: InterstitialAd?
    private var interstitialLoadedAt: Date?
    private var displayContinuation: CheckedContinuation<Bool,Never>?
    private var lastInterstitial: Date? = UserDefaults.standard.object(forKey: "lastInterstitial") as? Date
    private var rewardGranted = false
    private let liveRewarded = "ca-app-pub-7744346422044001/5417955852"
    private let liveInterstitial = "ca-app-pub-7744346422044001/8361336479"
    private let liveBanner = "ca-app-pub-7744346422044001/7425648429"
    private let testRewarded = "ca-app-pub-3940256099942544/1712485313"
    private let testInterstitial = "ca-app-pub-3940256099942544/4411468910"
    static func nonPersonalizedRequest() -> Request {
        let request = Request(); let extras = Extras(); extras.additionalParameters = ["npa": "1"]; request.register(extras); return request
    }
    func configure() async {
        guard !starting, !canRequest, !ProcessInfo.processInfo.arguments.contains("-screenshotMode") else { return }
        allowed = true; starting = true
        defer { starting = false }
        #if DEBUG || targetEnvironment(simulator)
        live = false
        #else
        // Release builds do not request live ads until app-specific consent configuration has been verified.
        guard Bundle.main.object(forInfoDictionaryKey: "GeoLiveAdsEnabled") as? Bool == true else { return }
        // TestFlight, development and unverifiable purchases must never request production ads.
        guard let transaction = try? await AppTransaction.shared else { return }
        guard case .verified(let verified) = transaction else { return }
        live = verified.environment == .production
        #endif
        bannerID = live ? liveBanner : "ca-app-pub-3940256099942544/2435281174"
        let parameters = RequestParameters()
        let updated: Bool = await withCheckedContinuation { continuation in
            ConsentInformation.shared.requestConsentInfoUpdate(with: parameters) { error in continuation.resume(returning: error == nil) }
        }
        guard updated, allowed else { return } // Conservative: no ads when the current consent check failed.
        do { try await ConsentForm.loadAndPresentIfRequired(from: nil) } catch { return }
        guard allowed else { return }
        privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        guard ConsentInformation.shared.canRequestAds else { return }
        if !initialized {
            MobileAds.shared.requestConfiguration.setPublisherFirstPartyIDEnabled(false)
            MobileAds.shared.requestConfiguration.maxAdContentRating = .general
            await withCheckedContinuation { (continuation: CheckedContinuation<Void,Never>) in
                MobileAds.shared.start { _ in continuation.resume() }
            }
            initialized = true
        }
        canRequest = allowed && ConsentInformation.shared.canRequestAds
    }
    func disable() { allowed = false; canRequest = false; privacyOptionsRequired = false; rewarded = nil; interstitial = nil; interstitialLoadedAt = nil }
    func showPrivacyChoices() async {
        guard allowed, !busy else { return }
        canRequest = false; rewarded = nil; interstitial = nil; interstitialLoadedAt = nil
        do { try await ConsentForm.presentPrivacyOptionsForm(from: nil); canRequest = initialized && allowed && ConsentInformation.shared.canRequestAds }
        catch { canRequest = false }
    }
    func showRewarded(onReward: @escaping @MainActor () -> Void) async -> Bool {
        guard canRequest, allowed, !busy else { return false }
        busy = true
        defer { busy = false; rewarded = nil }
        do {
            let ad = try await RewardedAd.load(with: live ? liveRewarded : testRewarded, request: Self.nonPersonalizedRequest())
            guard allowed, canRequest else { return false }
            rewarded = ad; ad.fullScreenContentDelegate = self; rewardGranted = false
            return await withCheckedContinuation { continuation in
                displayContinuation = continuation
                ad.present(from: nil) { [weak self] in
                    // Reward exactly once, only on the SDK's earned-reward callback.
                    guard let self, !self.rewardGranted else { return }
                    self.rewardGranted = true; onReward()
                }
            }
        } catch { return false }
    }
    func showInterstitialIfEligible() async -> Bool {
        guard allowed, canRequest, !busy else { return false }
        if let last = lastInterstitial, Date().timeIntervalSince(last) < 600 { return false }
        // Never delay loading the next question to fetch an ad: use only an already-loaded placement.
        guard let ad = interstitial, let loadedAt = interstitialLoadedAt, Date().timeIntervalSince(loadedAt) < 3300 else {
            interstitial = nil; interstitialLoadedAt = nil
            Task { await prefetchInterstitial() }; return false
        }
        busy = true
        defer { busy = false; interstitial = nil; interstitialLoadedAt = nil; Task { await prefetchInterstitial() } }
        ad.fullScreenContentDelegate = self
        return await withCheckedContinuation { continuation in
            displayContinuation = continuation
            ad.present(from: nil)
        }
    }
    private var loadingInterstitial = false
    func prefetchInterstitial() async {
        guard canRequest, allowed, !loadingInterstitial else { return }
        if let loadedAt = interstitialLoadedAt, interstitial != nil, Date().timeIntervalSince(loadedAt) < 3300 { return }
        interstitial = nil; interstitialLoadedAt = nil
        loadingInterstitial = true; defer { loadingInterstitial = false }
        if let ad = try? await InterstitialAd.load(with: live ? liveInterstitial : testInterstitial, request: Self.nonPersonalizedRequest()), allowed, canRequest { interstitial = ad; interstitialLoadedAt = Date() }
    }
    func adDidRecordImpression(_ ad: FullScreenPresentingAd) {
        if interstitial != nil && rewarded == nil { lastInterstitial = Date(); UserDefaults.standard.set(lastInterstitial, forKey: "lastInterstitial") }
    }
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) { let c = displayContinuation; displayContinuation = nil; c?.resume(returning: true) }
    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) { let c = displayContinuation; displayContinuation = nil; c?.resume(returning: false) }
}

/// Statistics only, separated from controls; adaptive height reflects the actual SDK response.
struct AdaptiveBanner: View {
    @EnvironmentObject private var ads: AdService
    let width: CGFloat
    @State private var actualHeight: CGFloat = 0
    var body: some View {
        InlineBannerRepresentable(width: width, adUnitID: ads.bannerID, actualHeight: $actualHeight)
            .frame(width: width, height: max(0, actualHeight)).clipped()
            .opacity(actualHeight > 0 ? 1 : 0)
    }
}
private struct InlineBannerRepresentable: UIViewRepresentable {
    let width: CGFloat
    let adUnitID: String
    @Binding var actualHeight: CGFloat
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: inlineAdaptiveBanner(width: width, maxHeight: 100))
        banner.adUnitID = adUnitID; banner.delegate = context.coordinator
        banner.load(AdService.nonPersonalizedRequest())
        return banner
    }
    func updateUIView(_ uiView: BannerView, context: Context) { context.coordinator.parent = self }
    final class Coordinator: NSObject, BannerViewDelegate {
        var parent: InlineBannerRepresentable
        init(_ parent: InlineBannerRepresentable) { self.parent = parent }
        func bannerViewDidReceiveAd(_ bannerView: BannerView) { parent.actualHeight = bannerView.adSize.size.height }
        func bannerView(_ bannerView: BannerView, didFailToReceiveAdWithError error: Error) { parent.actualHeight = 0 }
    }
}
