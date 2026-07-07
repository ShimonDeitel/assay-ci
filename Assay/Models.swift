import Foundation

enum CoinGrade: String, Codable, CaseIterable, Identifiable {
    case poor = "Poor (P-1)"
    case good = "Good (G-4)"
    case fine = "Fine (F-12)"
    case extremelyFine = "Extremely Fine (EF-40)"
    case aboutUncirculated = "About Uncirculated (AU-50)"
    case uncirculated = "Uncirculated (MS-60)"
    case gemUncirculated = "Gem Uncirculated (MS-65+)"

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .poor: return "P-1"
        case .good: return "G-4"
        case .fine: return "F-12"
        case .extremelyFine: return "EF-40"
        case .aboutUncirculated: return "AU-50"
        case .uncirculated: return "MS-60"
        case .gemUncirculated: return "MS-65+"
        }
    }
}

enum MintMark: String, Codable, CaseIterable, Identifiable {
    case none = "None"
    case p = "P"
    case d = "D"
    case s = "S"
    case cc = "CC"
    case o = "O"
    case w = "W"

    var id: String { rawValue }
}

struct Coin: Identifiable, Codable, Equatable {
    let id: UUID
    var denomination: String
    var year: Int
    var mintMark: MintMark
    var grade: CoinGrade
    var purchasePrice: Double
    var estimatedValue: Double
    var notes: String
    var dateAdded: Date

    init(
        id: UUID = UUID(),
        denomination: String,
        year: Int,
        mintMark: MintMark = .none,
        grade: CoinGrade = .fine,
        purchasePrice: Double = 0,
        estimatedValue: Double = 0,
        notes: String = "",
        dateAdded: Date = Date()
    ) {
        self.id = id
        self.denomination = denomination
        self.year = year
        self.mintMark = mintMark
        self.grade = grade
        self.purchasePrice = purchasePrice
        self.estimatedValue = estimatedValue
        self.notes = notes
        self.dateAdded = dateAdded
    }

    /// Positive = appreciated, negative = depreciated, relative to purchase price.
    var appreciation: Double {
        estimatedValue - purchasePrice
    }

    var appreciationPercent: Double {
        guard purchasePrice > 0 else { return 0 }
        return (appreciation / purchasePrice) * 100
    }

    var hasAppreciated: Bool {
        appreciation > 0
    }

    var displayTitle: String {
        mintMark == .none ? "\(year) \(denomination)" : "\(year) \(denomination) (\(mintMark.rawValue))"
    }
}

enum SortOrder: String, Codable, CaseIterable, Identifiable {
    case byYear = "Year"
    case byValue = "Value"
    case byDateAdded = "Date Added"

    var id: String { rawValue }
}
