import Foundation

struct Country: Codable, Hashable, Identifiable {
    let code: String
    let name: String
    let capital: String
    let continent: String
    let currency: String
    let currencyName: String
    let language: String
    var id: String { code }
    var flag: String {
        String(String.UnicodeScalarView(code.uppercased().unicodeScalars.compactMap { UnicodeScalar(127397 + $0.value) }))
    }
    func localizedName(_ locale: Locale) -> String { locale.localizedString(forRegionCode: code) ?? name }
    func localizedCurrency(_ locale: Locale) -> String { locale.localizedString(forCurrencyCode: currency) ?? currencyName }
    func localizedLanguage(_ locale: Locale) -> String { locale.localizedString(forLanguageCode: language) ?? language }
}

struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    // Stable Fisher–Yates choices independent of Swift standard library releases.
    mutating func index(upperBound: Int) -> Int {
        precondition(upperBound > 0)
        let bound = UInt64(upperBound)
        let threshold = (0 &- bound) % bound
        var draw = next()
        while draw < threshold { draw = next() }
        return Int(draw % bound)
    }
    mutating func shuffled<T>(_ source: [T]) -> [T] {
        var result = source
        guard result.count > 1 else { return result }
        for i in stride(from: result.count - 1, through: 1, by: -1) {
            result.swapAt(i, index(upperBound: i + 1))
        }
        return result
    }
}

protocol QuizClock { var now: Date { get } }
struct SystemQuizClock: QuizClock { var now: Date { Date() } }

struct QuizPack {
    let countries: [Country]
    init(countries: [Country]) { self.countries = countries.sorted { $0.code < $1.code } }
    static func bundled() throws -> QuizPack {
        guard let url = Bundle.main.url(forResource: "countries", withExtension: "json") else { throw CocoaError(.fileNoSuchFile) }
        let countries = try JSONDecoder().decode([Country].self, from: Data(contentsOf: url))
        guard countries.count >= 4, Set(countries.map(\.code)).count == countries.count else { throw CocoaError(.fileReadCorruptFile) }
        return QuizPack(countries: countries)
    }
    static func day(_ date: Date) -> Int { Int(floor(date.timeIntervalSince1970 / 86_400)) }
    static func date(for day: Int) -> Date { Date(timeIntervalSince1970: TimeInterval(day) * 86_400) }
    func daily(day: Int) -> QuizRound? {
        guard countries.count > 3 else { return nil }
        let cycle = Int(floor(Double(day) / Double(countries.count)))
        let index = ((day % countries.count) + countries.count) % countries.count
        var random = SeededRandom(seed: UInt64(bitPattern: Int64(cycle)) ^ 0xD4117)
        let target = random.shuffled(countries)[index]
        return makeRound(target: target, seed: UInt64(bitPattern: Int64(day)) ^ 0xDA110001, mode: .daily, day: day)
    }
    func practice(seed: UInt64, continent: String? = nil, excluding: Set<String> = [], bonus: Bool = false) -> QuizRound? {
        var pool = countries.filter { (continent == nil || $0.continent == continent) && !excluding.contains($0.code) }
        if pool.isEmpty { pool = countries.filter { continent == nil || $0.continent == continent } }
        guard !pool.isEmpty, countries.count >= 4 else { return nil }
        var random = SeededRandom(seed: seed)
        let target = pool[random.index(upperBound: pool.count)]
        return makeRound(target: target, seed: seed, mode: bonus ? .bonus : .practice, day: nil)
    }
    private func makeRound(target: Country, seed: UInt64, mode: QuizRound.Mode, day: Int?) -> QuizRound {
        var random = SeededRandom(seed: seed)
        let others = countries.filter { $0.code != target.code }
        let regional = random.shuffled(others.filter { $0.continent == target.continent })
        let distractors = mode == .bonus ? min(5, others.count) : 3
        var options = Array(regional.prefix(mode == .bonus ? 4 : 2))
        options += random.shuffled(others.filter { !options.contains($0) }).prefix(distractors - options.count)
        options.append(target)
        return QuizRound(mode: mode, day: day, answer: target, options: random.shuffled(options))
    }
}

struct QuizRound: Codable, Equatable {
    enum Mode: String, Codable { case daily, practice, bonus }
    enum Outcome: String, Codable { case correct, wrong, skipped }
    let mode: Mode
    let day: Int?
    let answer: Country
    let options: [Country]
    private(set) var outcomes: [Outcome] = []
    private(set) var rejected: Set<String> = []
    var clue: Int { min(outcomes.count, 4) }
    var finished: Bool { outcomes.last == .correct || outcomes.count >= 5 }
    var points: Int { outcomes.last == .correct ? 6 - outcomes.count : 0 }
    var shareGrid: String { (outcomes + Array(repeating: .skipped, count: max(0, 5-outcomes.count))).enumerated().map { index, value in
        if index >= outcomes.count { return "⬜️" }
        switch value { case .correct: return "🟩"; case .wrong: return "🟥"; case .skipped: return "🟨" }
    }.joined() }
    mutating func guess(_ code: String) {
        guard !finished, options.contains(where: { $0.code == code }), !rejected.contains(code) else { return }
        if code == answer.code { outcomes.append(.correct) }
        else { rejected.insert(code); outcomes.append(.wrong) }
    }
    mutating func skip() {
        guard !finished else { return }
        outcomes.append(.skipped)
    }
}

struct DayResult: Codable, Equatable { let day: Int; let code: String; let points: Int; let grid: String }
struct Progress: Codable {
    var results: [DayResult] = []
    var practiceRounds = 0
    var practicePoints = 0
    var bonusCredits = 0
    var mastered: Set<String> = []
    var recent: [String] = []
    var dailyInProgress: QuizRound?
    var practiceInProgress: QuizRound?
    mutating func complete(_ round: QuizRound) {
        guard round.finished else { return }
        if round.mode == .daily, let day = round.day {
            guard !results.contains(where: { $0.day == day }) else { return }
            results.append(.init(day: day, code: round.answer.code, points: round.points, grid: round.shareGrid))
        } else {
            practiceRounds += 1
            practicePoints += round.points
            recent = Array(([round.answer.code] + recent.filter { $0 != round.answer.code }).prefix(30))
        }
        if round.points > 0 { mastered.insert(round.answer.code) }
    }
    func streak(today: Int) -> Int {
        let days = Set(results.map(\.day))
        var d = days.contains(today) ? today : today - 1
        var count = 0
        while days.contains(d) { count += 1; d -= 1 }
        return count
    }
    func result(day: Int) -> DayResult? { results.first { $0.day == day } }
    var score: Int { results.reduce(practicePoints) { $0 + $1.points } }
}
