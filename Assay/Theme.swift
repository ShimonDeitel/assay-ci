import SwiftUI

/// Assay's identity: a graphite/slate coin-tray backdrop with a warm bronze/gold
/// metallic accent — distinct from every sibling app's palette (Beacon's
/// slate/amber-glow, cream/ink-navy "luxury editorial" apps, brown/sage apps).
/// The signature visual is a round embossed "coin" card per collection entry
/// that flips on tap to reveal obverse (front, denomination/year) and reverse
/// (back, grade/value/notes) — a physical coin-album feel, not a plain list row.
enum ASTheme {
    static let backdrop = Color(red: 0.110, green: 0.114, blue: 0.122)     // graphite
    static let surface = Color(red: 0.153, green: 0.159, blue: 0.169)
    static let surfaceRaised = Color(red: 0.196, green: 0.204, blue: 0.216)
    static let ink = Color(red: 0.949, green: 0.945, blue: 0.933)
    static let inkFaded = Color(red: 0.949, green: 0.945, blue: 0.933).opacity(0.56)
    static let rule = Color.white.opacity(0.10)

    // Warm bronze/gold metallic accent family — the "coin" identity.
    static let bronze = Color(red: 0.780, green: 0.541, blue: 0.267)
    static let gold = Color(red: 0.867, green: 0.702, blue: 0.365)
    static let copper = Color(red: 0.702, green: 0.427, blue: 0.298)
    static let silver = Color(red: 0.706, green: 0.714, blue: 0.729)

    static let gain = Color(red: 0.396, green: 0.663, blue: 0.435)
    static let loss = Color(red: 0.851, green: 0.353, blue: 0.322)
    static let warning = Color(red: 0.910, green: 0.510, blue: 0.290)

    static let displayFont = Font.system(size: 44, weight: .bold, design: .serif)
    static let titleFont = Font.system(.title2, design: .serif).weight(.bold)
    static let headlineFont = Font.system(.headline, design: .serif).weight(.semibold)

    /// Metal tone for a coin face by denomination family — purely cosmetic
    /// variety so the collection grid doesn't look monotone.
    static func metalTone(for denomination: String) -> Color {
        let d = denomination.lowercased()
        if d.contains("cent") || d.contains("penny") { return copper }
        if d.contains("nickel") { return silver }
        if d.contains("dime") || d.contains("quarter") || d.contains("half") { return silver }
        return gold
    }
}

struct DismissKeyboardOnTap: ViewModifier {
    func body(content: Content) -> some View {
        content.simultaneousGesture(
            TapGesture().onEnded {
                UIApplication.shared.sendAction(
                    #selector(UIResponder.resignFirstResponder),
                    to: nil, from: nil, for: nil
                )
            }
        )
    }
}

extension View {
    func dismissKeyboardOnTap() -> some View {
        modifier(DismissKeyboardOnTap())
    }
}

enum Haptics {
    static var enabled: Bool = true

    static func light() {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func medium() {
        guard enabled else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func success() {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        guard enabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }
}
