import SwiftUI
import UIKit

@main struct GeoSprintApp: App {
    @StateObject private var store = GameStore()
    @StateObject private var ads = AdService()
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(ads)
                .environment(\.locale, store.language.locale)
                .environment(\.layoutDirection, store.language == .ar ? .rightToLeft : .leftToRight)
                .preferredColorScheme(.dark)
                .task { if store.adultsEnabled && !ProcessInfo.processInfo.arguments.contains("-screenshotMode") { await ads.configure() } }
        }
    }
}

@MainActor final class GameStore: ObservableObject {
    @Published var language: AppLanguage { didSet { defaults.set(language.rawValue, forKey: "language") } }
    @Published private(set) var progress: Progress
    @Published private(set) var pack: QuizPack?
    @Published var round: QuizRound?
    @Published var screen: Screen = .home
    @Published var adChoice: String { didSet { defaults.set(adChoice, forKey: "adChoice") } }
    @Published var today = QuizPack.day(Date())
    @Published var practicedSinceAd = 0
    enum Screen: Equatable { case home, play, result, stats, settings }
    private let defaults: UserDefaults
    private let clock: QuizClock
    var adultsEnabled: Bool { adChoice == "adult" }
    var screenshotMode: Bool { ProcessInfo.processInfo.arguments.contains("-screenshotMode") }
    init(defaults: UserDefaults = .standard, clock: QuizClock = SystemQuizClock()) {
        self.defaults = defaults; self.clock = clock
        language = AppLanguage(rawValue: defaults.string(forKey: "language") ?? "") ?? AppLanguage.detect()
        progress = defaults.data(forKey: "progress-v1").flatMap { try? JSONDecoder().decode(Progress.self, from: $0) } ?? Progress()
        adChoice = defaults.string(forKey: "adChoice") ?? "unset"
        pack = try? QuizPack.bundled()
        today = QuizPack.day(clock.now)
        if let stored = progress.practiceInProgress, !stored.finished { round = stored }
        else if let stored = progress.dailyInProgress, !stored.finished, stored.day == today { round = stored }
        if screenshotMode { adChoice = "off"; progress = Progress(); round = nil; language = AppLanguage(rawValue: ProcessInfo.processInfo.arguments.drop(while: { $0 != "-language" }).dropFirst().first ?? "en") ?? .en }
        #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("-testEEAConsent") {
            adChoice = "unset"; progress = Progress(); round = nil; language = .en
        }
        #endif
    }
    func refreshDay() { today = QuizPack.day(clock.now) }
    func save() { if let data = try? JSONEncoder().encode(progress) { defaults.set(data, forKey: "progress-v1") } }
    func openDaily() {
        refreshDay()
        if progress.result(day: today) != nil { round = nil; screen = .result; return }
        if let saved = progress.dailyInProgress, saved.mode == .daily, saved.day == today, !saved.finished { round = saved; screen = .play; return }
        round = pack?.daily(day: today)
        if round != nil { screen = .play; storeRound() }
    }
    func openPractice(continent: String? = nil, bonus: Bool = false) {
        if bonus && progress.bonusCredits <= 0 { return }
        if let r = pack?.practice(seed: UInt64.random(in: 1...UInt64.max), continent: continent, excluding: Set(progress.recent), bonus: bonus) {
            if bonus { progress.bonusCredits -= 1 }
            round = r; screen = .play; storeRound()
        }
    }
    func resume() { if let saved = progress.practiceInProgress, !saved.finished { round = saved; screen = .play } }
    func guess(_ code: String) { guard var r = round else { return }; r.guess(code); round = r; advance() }
    func skip() { guard var r = round else { return }; r.skip(); round = r; advance() }
    private func advance() {
        guard let current = round else { return }
        if current.finished {
            progress.complete(current)
            if current.mode == .practice { practicedSinceAd += 1 }
            if current.mode == .daily { progress.dailyInProgress = nil } else { progress.practiceInProgress = nil }
            screen = .result; save()
        } else { storeRound() }
    }
    private func storeRound() { if round?.mode == .daily { progress.dailyInProgress = round } else { progress.practiceInProgress = round }; save() }
    func grantBonus() { progress.bonusCredits = min(99, progress.bonusCredits + 1); save() }
    func abandon() { screen = .home }
    func goHome() { screen = .home }
    func resetProgress() { progress = Progress(); round = nil; practicedSinceAd = 0; save(); screen = .home }
    var result: DayResult? {
        if let r = round, r.finished { return .init(day: r.day ?? today, code: r.answer.code, points: r.points, grid: r.shareGrid) }
        return progress.result(day: today)
    }
}
