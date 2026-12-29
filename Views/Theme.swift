import SwiftUI

enum Theme {
    static let background = Color(red: 0.035, green: 0.085, blue: 0.13)
    static let card = Color(red: 0.085, green: 0.155, blue: 0.22)
    static let teal = Color(red: 0.39, green: 0.91, blue: 0.79)
    static let mint = Color(red: 0.69, green: 1, blue: 0.9)
    static let coral = Color(red: 1, green: 0.51, blue: 0.39)
    static let gold = Color(red: 1, green: 0.78, blue: 0.37)
    static let muted = Color(red: 0.66, green: 0.75, blue: 0.81)
}
struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content.padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.08), lineWidth: 1))
    }
}
extension View { func card() -> some View { modifier(CardModifier()) } }
struct PrimaryButton: ButtonStyle {
    var accent: Color = Theme.teal
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline.weight(.bold)).multilineTextAlignment(.center)
            .foregroundStyle(Theme.background).padding(.vertical, 16).padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 52).background(accent, in: RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}
struct SecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
            .foregroundStyle(Theme.teal).padding(14).frame(maxWidth: .infinity, minHeight: 48)
            .background(Theme.background.opacity(0.46), in: RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Theme.teal.opacity(0.25), lineWidth: 1))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
struct GlobeMark: View {
    var body: some View {
        ZStack {
            Circle().fill(Theme.teal.opacity(0.10)).frame(width: 142)
            Circle().strokeBorder(Theme.teal.opacity(0.24), lineWidth: 1).frame(width: 142)
            Circle().strokeBorder(Theme.teal.opacity(0.08), lineWidth: 1).frame(width: 182)
            Image(systemName: "globe.americas.fill").font(.system(size: 100, weight: .light)).foregroundStyle(Theme.teal)
            Image(systemName: "location.north.line.fill").font(.system(size: 24, weight: .bold)).foregroundStyle(Theme.gold).rotationEffect(.degrees(34)).offset(x: 53, y: -47)
        }.accessibilityHidden(true)
    }
}
struct StatTile: View {
    let title: String; let value: String; let icon: String; var color: Color = Theme.teal
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: icon).foregroundStyle(color).font(.system(size: 17, weight: .semibold)).accessibilityHidden(true)
            Text(value).font(.system(.title2, design: .rounded).bold()).foregroundStyle(.white).contentTransition(.numericText())
            Text(title).font(.caption.weight(.medium)).foregroundStyle(Theme.muted).fixedSize(horizontal: false, vertical: true)
        }.padding(15).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18)).accessibilityElement(children: .combine)
    }
}
