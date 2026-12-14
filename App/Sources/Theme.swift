import SwiftUI

enum StallTheme {
    static let background = Color(red: 0.99, green: 0.96, blue: 0.90)       // Warm cream paper
    static let surface = Color(red: 1.00, green: 0.99, blue: 0.96)
    static let surfaceMuted = Color(red: 0.95, green: 0.90, blue: 0.82)
    static let ironDark = Color(red: 0.21, green: 0.18, blue: 0.17)         // Cast iron grill
    static let ironMid = Color(red: 0.32, green: 0.28, blue: 0.26)
    static let batterCream = Color(red: 0.98, green: 0.89, blue: 0.67)
    static let goldenCrust = Color(red: 0.89, green: 0.56, blue: 0.15)
    static let crispyAmber = Color(red: 0.78, green: 0.41, blue: 0.08)
    static let burntChar = Color(red: 0.20, green: 0.15, blue: 0.13)
    static let accentOrange = Color(red: 0.90, green: 0.42, blue: 0.10)
    static let accentRed = Color(red: 0.80, green: 0.20, blue: 0.18)
    static let accentGreen = Color(red: 0.20, green: 0.58, blue: 0.34)
    static let ink = Color(red: 0.18, green: 0.14, blue: 0.12)
    static let inkSecondary = Color(red: 0.45, green: 0.38, blue: 0.33)
}

extension Int {
    var wonString: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        let formatted = formatter.string(from: NSNumber(value: self)) ?? "\(self)"
        return "\(formatted)원"
    }
}
