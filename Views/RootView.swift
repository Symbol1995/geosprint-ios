import SwiftUI
import UIKit
import StoreKit

struct RootView: View {
    @EnvironmentObject private var store: GameStore
    @EnvironmentObject private var ads: AdService
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview
    @AppStorage("reviewPromptedV1") private var reviewPrompted = false
    @State private var showReset = false
    @State private var showAdChoice = false
    @State private var showAdUnavailable = false
    @State private var region: String? = nil
    private var l: AppLanguage { store.language }
    private var linkBase: String { "https://symbol1995.github.io/geosprint/" }
    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 0) {
                header
                ScrollView { VStack(alignment: .leading, spacing: 18) {
                    switch store.screen {
                    case .home: home
                    case .play: if let r = store.round { play(r) }
                    case .result: result
                    case .stats: stats(width: max(0, min(geo.size.width, 600) - 48))
                    case .settings: settings
                    }
                }.padding(.horizontal, 22).padding(.top, 12).padding(.bottom, 30).frame(maxWidth: 600)
                }.scrollIndicators(.hidden).frame(maxWidth: .infinity)
                if store.screen != .play && store.screen != .result { tabs }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.background.ignoresSafeArea())
        }.onAppear { if store.adChoice == "unset" && !store.screenshotMode { showAdChoice = true } }
        .onChange(of: store.screen) { _, screen in
            if screen == .result && store.round?.mode == .practice && store.adultsEnabled { Task { await ads.prefetchInterstitial() } }
            if screen == .home && !reviewPrompted && !store.screenshotMode && store.progress.results.filter({$0.points > 0}).count >= 5 && !ads.busy { reviewPrompted = true; requestReview() }
        }.onChange(of: scenePhase) { _, phase in if phase == .active { store.refreshDay(); ads.refreshTrackingChoice() } }
            .alert(l.text("reset"), isPresented: $showReset) {
                Button(l.text("cancel"), role: .cancel) { }
                Button(l.text("reset"), role: .destructive) { store.resetProgress() }
            } message: { Text(l.text("resetMessage")) }
            .alert(l.text("adUnavailable"), isPresented: $showAdUnavailable) { Button(l.text("close"), role: .cancel) { } }
            .sheet(isPresented: $showAdChoice, onDismiss: { if store.adultsEnabled { Task { await ads.configure() } } }) { adChoiceSheet }
    }
    private var header: some View {
        HStack(spacing: 10) {
            if store.screen == .play || store.screen == .result {
                Button { store.goHome() } label: { Image(systemName: "chevron.backward").font(.headline.weight(.semibold)).frame(width: 44, height: 44).background(Theme.card, in: Circle()) }.accessibilityLabel(l.text("back")).accessibilityIdentifier("backButton")
            } else { Image(systemName: "globe.europe.africa.fill").font(.title2).foregroundStyle(Theme.teal).accessibilityHidden(true) }
            Text("GeoSprint").font(.system(.title2, design: .rounded).weight(.heavy)).foregroundStyle(.white)
            Spacer()
            HStack(spacing: 5) { Image(systemName: "flame.fill").foregroundStyle(Theme.gold); Text("\(store.progress.streak(today: store.today))").fontWeight(.bold) }.padding(11).background(Theme.card, in: Capsule()).accessibilityLabel(l.text("streak") + " \(store.progress.streak(today: store.today))")
        }.padding(.horizontal, 22).padding(.vertical, 8).frame(maxWidth: 600)
    }
    private var home: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack { VStack(alignment: .leading, spacing: 10) {
                Text(l.text("headline")).font(.system(.largeTitle, design: .rounded).weight(.heavy)).foregroundStyle(.white).minimumScaleFactor(0.75)
                Text(l.text("subtitle")).font(.subheadline).foregroundStyle(Theme.muted)
            }; Spacer(minLength: 4); GlobeMark().frame(width: 114, height: 132).scaleEffect(0.72) }
            if store.pack == nil { Text(l.text("errorPack")).foregroundStyle(Theme.coral).card() }
            else {
                VStack(alignment: .leading, spacing: 14) {
                    HStack { Label(l.text("daily"), systemImage: "calendar").font(.headline).foregroundStyle(Theme.teal); Spacer(); Text(dayText(store.today)).font(.caption).foregroundStyle(Theme.muted) }
                    Text(store.progress.result(day: store.today) == nil ? l.text("dailyDesc") : l.text("dailyDone")).font(.title3.weight(.bold))
                    HStack(spacing: 8) { ForEach(0..<5) { n in RoundedRectangle(cornerRadius: 8).fill(Theme.teal.opacity(0.13)).overlay(Text("\(n+1)").font(.caption.bold()).foregroundStyle(Theme.teal)).frame(height: 34) } }.accessibilityHidden(true)
                    Button(store.progress.result(day: store.today) == nil ? l.text("playDaily") : l.text("viewResult")) { store.openDaily() }.buttonStyle(PrimaryButton()).accessibilityIdentifier("dailyButton")
                }.card()
                HStack(spacing: 12) { StatTile(title: l.text("streak"), value: "\(store.progress.streak(today: store.today))", icon: "flame.fill", color: Theme.gold); StatTile(title: l.text("solved"), value: "\(store.progress.mastered.count)/\(store.pack?.countries.count ?? 0)", icon: "globe") }
                VStack(alignment: .leading, spacing: 13) {
                    Label(l.text("practice"), systemImage: "map").font(.title3.bold())
                    Text(l.text("practiceDesc")).foregroundStyle(Theme.muted).font(.subheadline)
                    Picker(l.text("allWorld"), selection: $region) { Text(l.text("allWorld")).tag(String?.none); ForEach(["AF","AS","EU","NA","SA","OC"],id: \.self) { Text(l.text($0)).tag(Optional($0)) } }.tint(Theme.teal)
                    Button(l.text("playPractice")) { store.openPractice(continent: region) }.buttonStyle(SecondaryButton()).accessibilityIdentifier("practiceButton")
                    if store.progress.practiceInProgress != nil { Button(l.text("resume")) { store.resume() }.buttonStyle(SecondaryButton()) }
                }.card()
                VStack(alignment: .leading, spacing: 12) {
                    Label(l.text("bonus"), systemImage: "sparkles").font(.title3.bold()).foregroundStyle(Theme.gold)
                    Text(l.text("bonusDesc")).font(.subheadline).foregroundStyle(Theme.muted)
                    if store.progress.bonusCredits > 0 { Button(l.text("playBonus")) { store.openPractice(bonus: true) }.buttonStyle(PrimaryButton(accent: Theme.gold)) }
                    else if store.adultsEnabled && ads.canRequest { Button(l.text("watchBonus")) { Task { if !(await ads.showRewarded { store.grantBonus() }) { showAdUnavailable = true } } }.buttonStyle(SecondaryButton()).disabled(ads.busy).opacity(ads.busy ? 0.6 : 1) }
                    // Same bonus gameplay is available without granting ATT,
                    // allowing ads, or encountering ad inventory/no-fill.
                    if store.progress.bonusCredits == 0 { Button(l.text("playBonus")) { store.grantBonus(); store.openPractice(bonus: true) }.buttonStyle(SecondaryButton()).accessibilityIdentifier("freeBonus") }
                    if store.adChoice == "unset" { Button(l.text("ads")) { showAdChoice = true }.buttonStyle(SecondaryButton()) }
                }.card()
            }
        }
    }
    private func clueValue(_ r: QuizRound, _ index: Int) -> String {
        switch index { case 0: return l.text(r.answer.continent); case 1: return r.answer.localizedLanguage(l.locale); case 2: return r.answer.localizedCurrency(l.locale) + " (" + r.answer.currency + ")"; case 3: return r.answer.capital; default: return r.answer.flag }
    }
    private let clueTitles = ["continent","language","currency","capital","flag"]
    private let clueIcons = ["globe","quote.bubble","creditcard","building.2.fill","flag.fill"]
    private func play(_ r: QuizRound) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack { Text(l.text(r.mode == .daily ? "daily" : r.mode == .bonus ? "bonus" : "practice")).font(.title3.bold()); Spacer(); Text(l.format("clue", r.clue + 1)).font(.caption.weight(.semibold)).foregroundStyle(Theme.teal) }
            HStack(spacing: 6) { ForEach(0..<5) { i in Capsule().fill(i <= r.clue ? Theme.teal : Theme.card).frame(height: 6) } }.accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 18) {
                Label(l.text(clueTitles[r.clue]), systemImage: clueIcons[r.clue]).font(.caption.bold()).tracking(1).foregroundStyle(Theme.teal)
                Text(clueValue(r, r.clue)).font(r.clue == 4 ? .system(size: 92) : .system(.largeTitle, design: .rounded).weight(.heavy)).minimumScaleFactor(0.65).foregroundStyle(.white)
                    .accessibilityLabel(r.clue == 4 ? l.text("flag") : clueValue(r, r.clue))
                if r.clue > 0 { ForEach(0..<r.clue, id: \.self) { i in HStack { Image(systemName: clueIcons[i]).foregroundStyle(Theme.muted); Text(clueValue(r,i)).foregroundStyle(Theme.muted).font(.subheadline) }.accessibilityElement(children: .combine) } }
            }.frame(minHeight: 165, alignment: .leading).card()
            if let outcome = r.outcomes.last { Text(l.text(outcome == .wrong ? "wrong" : "skipped")).font(.subheadline.weight(.medium)).foregroundStyle(outcome == .wrong ? Theme.coral : Theme.gold).accessibilityAddTraits(.updatesFrequently) }
            Text(l.text("question")).font(.title2.bold())
            ForEach(r.options) { country in
                Button { store.guess(country.code) } label: { HStack { Text(country.localizedName(l.locale)).font(.headline).multilineTextAlignment(.leading); Spacer(); Image(systemName: r.rejected.contains(country.code) ? "xmark.circle.fill" : "chevron.forward").foregroundStyle(r.rejected.contains(country.code) ? Theme.coral : Theme.teal) }.foregroundStyle(r.rejected.contains(country.code) ? Theme.muted : .white).padding(16).frame(minHeight: 56).frame(maxWidth: .infinity).background(Theme.card, in: RoundedRectangle(cornerRadius: 16)).overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(r.rejected.contains(country.code) ? Theme.coral.opacity(0.35) : .white.opacity(0.08), lineWidth: 1)) }
                    .buttonStyle(.plain).disabled(r.rejected.contains(country.code)).accessibilityIdentifier("guess-" + country.code)
            }
            Button(l.text(r.clue == 4 ? "revealAnswer" : "nextClue")) { store.skip() }.buttonStyle(SecondaryButton()).accessibilityIdentifier("nextClue")
        }
    }
    private var result: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let res = store.result, let c = store.pack?.countries.first(where: { $0.code == res.code }) {
                VStack(alignment: .center, spacing: 12) {
                    Text(res.points > 0 ? l.text("answerTitle") : l.text("answerMissed")).font(.system(.largeTitle, design: .rounded).weight(.heavy)).multilineTextAlignment(.center)
                    Text(c.flag).font(.system(size: 100)).accessibilityHidden(true)
                    Text(c.localizedName(l.locale)).font(.system(.title, design: .rounded).bold()).foregroundStyle(Theme.teal).multilineTextAlignment(.center)
                    Text("\(res.points)/5").font(.system(size: 52, weight: .black, design: .rounded)).foregroundStyle(res.points > 0 ? Theme.gold : Theme.muted)
                    Text(res.grid).font(.title2).accessibilityLabel(l.format("points", res.points))
                }.frame(maxWidth: .infinity).card()
                VStack(alignment: .leading, spacing: 12) {
                    Text(l.text("learn")).font(.title3.bold())
                    fact("continent", l.text(c.continent));fact("language",c.localizedLanguage(l.locale));fact("currency",c.localizedCurrency(l.locale));fact("capital",c.capital)
                }.card()
                let dayLabel = dayText(res.day)
                ShareLink(item: "GeoSprint · \(dayLabel)\n\(res.grid) \(res.points)/5\n\(l.text("shareInvite"))\n\(linkBase)") { Label(l.text("share"),systemImage:"square.and.arrow.up").frame(maxWidth:.infinity) }.buttonStyle(PrimaryButton()).accessibilityIdentifier("shareScore")
                Button(l.text("nextPractice")) {
                    Task {
                        if store.round?.mode == .practice && store.practicedSinceAd >= 3 && store.adultsEnabled && !store.screenshotMode {
                            if await ads.showInterstitialIfEligible() { store.practicedSinceAd = 0 }
                        }
                        store.openPractice(continent: region)
                    }
                }.buttonStyle(SecondaryButton()).disabled(ads.busy)
                Button(l.text("home")) { store.goHome() }.buttonStyle(SecondaryButton())
            } else { Text(l.text("noResult")).card(); Button(l.text("home")) { store.goHome() }.buttonStyle(SecondaryButton()) }
        }
    }
    private func dayText(_ day: Int) -> String {
        let formatter = DateFormatter(); formatter.locale = l.locale; formatter.timeZone = TimeZone(secondsFromGMT: 0); formatter.dateStyle = .medium; return formatter.string(from: QuizPack.date(for: day))
    }
    private func fact(_ key: String, _ value: String) -> some View { HStack { Text(l.text(key)).font(.caption.weight(.bold)).foregroundStyle(Theme.muted); Spacer(); Text(value).font(.subheadline.weight(.semibold)).multilineTextAlignment(.trailing) }.accessibilityElement(children: .combine) }
    private func stats(width: CGFloat) -> some View {
        VStack(alignment:.leading,spacing:18) {
            Text(l.text("stats")).font(.system(.largeTitle,design:.rounded).weight(.heavy))
            Text(l.text("roundLearn")).foregroundStyle(Theme.muted)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatTile(title:l.text("streak"),value:"\(store.progress.streak(today:store.today))",icon:"flame.fill",color:Theme.gold)
                StatTile(title:l.text("total"),value:"\(store.progress.score)",icon:"star.fill")
                StatTile(title:l.text("solved"),value:"\(store.progress.mastered.count)",icon:"globe")
                StatTile(title:l.text("rounds"),value:"\(store.progress.practiceRounds)",icon:"map.fill")
            }
            VStack(alignment: .leading, spacing: 14) {
                Text(l.text("history")).font(.headline)
                if store.progress.results.isEmpty { Text(l.text("historyEmpty")).foregroundStyle(Theme.muted).font(.subheadline) }
                ForEach(store.progress.results.sorted { $0.day > $1.day }.prefix(14),id:\.day) { r in HStack { Text(dayText(r.day)).font(.subheadline); Spacer(); Text(r.grid).font(.caption); Text("\(r.points)/5").font(.caption.bold()).foregroundStyle(Theme.gold) }.accessibilityElement(children:.combine) }
            }.card()
            if store.adultsEnabled && ads.canRequest && width >= 300 && !store.screenshotMode {
                VStack(spacing: 10) { Text(l.text("adLabel")).font(.caption2).foregroundStyle(Theme.muted); AdaptiveBanner(width: width).id(ads.privacyRevision) }.frame(maxWidth:.infinity).padding(.vertical,26)
            }
        }
    }
    private var settings: some View {
        VStack(alignment:.leading,spacing:16) {
            Text(l.text("settings")).font(.system(.largeTitle,design:.rounded).weight(.heavy))
            VStack(alignment:.leading,spacing:10) { Text(l.text("uiLanguage")).font(.headline)
                Picker(l.text("uiLanguage"),selection:$store.language) { ForEach(AppLanguage.allCases) { Text($0.displayName).tag($0) } }.tint(Theme.teal)
            }.card()
            VStack(alignment:.leading,spacing:12) { Text(l.text("ads")).font(.headline); Text(l.text("adsInfo")).font(.subheadline).foregroundStyle(Theme.muted)
                Button(l.text("ads")) { showAdChoice = true }.buttonStyle(SecondaryButton())
                if store.adultsEnabled && ads.privacyOptionsRequired { Button(l.text("privacyOptions")) { Task { await ads.showPrivacyChoices() } }.buttonStyle(SecondaryButton()).accessibilityIdentifier("privacyOptions") }
                #if DEBUG && targetEnvironment(simulator)
                if ProcessInfo.processInfo.arguments.contains("-testEEAConsent") {
                    Text("Test ad mode: " + ads.privacyMode.rawValue).accessibilityIdentifier("testAdMode")
                    Text("Limited cookie setting: " + String(UserDefaults.standard.integer(forKey: "gad_has_consent_for_cookies"))).accessibilityIdentifier("testCookieSetting")
                    Text("Test banner: " + ads.bannerID).accessibilityIdentifier("testBannerUnit")
                }
                #endif
            }.card()
            VStack(alignment:.leading,spacing:18) {
                if let url=URL(string:linkBase+"privacy/") { Link(l.text("privacy"),destination:url) }
                if let url=URL(string:linkBase+"support/") { Link(l.text("support"),destination:url) }
                Link(l.text("credits"),destination:URL(string:"https://www.geonames.org/export/")!)
                Button(l.text("reset"),role:.destructive) { showReset = true }
            }.font(.subheadline.weight(.semibold)).tint(Theme.teal).card()
        }
    }
    private var adChoiceSheet: some View {
        VStack(alignment:.leading,spacing:18) {
            Text(l.text("ads")).font(.title.bold()); Text(l.text("adsInfo")).foregroundStyle(Theme.muted)
            Button(l.text("adultAds")) { store.adChoice = "adult"; showAdChoice=false }.buttonStyle(SecondaryButton()).accessibilityIdentifier("adultAds")
            Button(l.text("adsOff")) { store.adChoice = "off"; ads.disable(); showAdChoice=false }.buttonStyle(PrimaryButton()).accessibilityIdentifier("adsOff")
            Button(l.text("cancel")) { showAdChoice=false }.frame(maxWidth:.infinity).padding(.top,8)
        }.padding(24).presentationDetents([.large]).preferredColorScheme(.dark)
    }
    private var tabs: some View {
        HStack(spacing:0) { tab("home","house.fill",.home); tab("stats","chart.bar.xaxis",.stats); tab("settings","gearshape.fill",.settings) }
            .padding(.horizontal,12).padding(.top,10).padding(.bottom,5).background(Theme.card.opacity(0.98))
    }
    private func tab(_ key:String,_ icon:String,_ target:GameStore.Screen) -> some View {
        Button { store.screen=target } label: { VStack(spacing:5) { Image(systemName:icon).font(.system(size:20,weight:.semibold));Text(l.text(key)).font(.caption2.weight(.semibold)) }.frame(maxWidth:.infinity,minHeight:44).foregroundStyle(store.screen == target ? Theme.teal : Theme.muted) }.buttonStyle(.plain).accessibilityIdentifier("tab-"+key).accessibilityAddTraits(store.screen == target ? [.isSelected] : [])
    }
}
