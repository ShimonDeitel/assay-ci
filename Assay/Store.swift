import Foundation

@MainActor
final class Store: ObservableObject {
    @Published private(set) var coins: [Coin] = []

    static let freeCoinLimit = 18

    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("assay_coins.json")
        if ProcessInfo.processInfo.arguments.contains("-uiTestReset") {
            try? FileManager.default.removeItem(at: fileURL)
        }
        load()
        if coins.isEmpty {
            seedDefaults()
        }
    }

    private func seedDefaults() {
        coins = [
            Coin(denomination: "Morgan Dollar", year: 1889, mintMark: .cc, grade: .extremelyFine,
                 purchasePrice: 180, estimatedValue: 245, notes: "Carson City mint, light toning"),
            Coin(denomination: "Lincoln Wheat Cent", year: 1943, mintMark: .d, grade: .uncirculated,
                 purchasePrice: 4, estimatedValue: 6.5, notes: "Steel wartime cent")
        ]
        save()
    }

    // MARK: - Derived totals

    var totalPurchaseValue: Double {
        coins.reduce(0) { $0 + $1.purchasePrice }
    }

    var totalEstimatedValue: Double {
        coins.reduce(0) { $0 + $1.estimatedValue }
    }

    var totalAppreciation: Double {
        totalEstimatedValue - totalPurchaseValue
    }

    var totalAppreciationPercent: Double {
        guard totalPurchaseValue > 0 else { return 0 }
        return (totalAppreciation / totalPurchaseValue) * 100
    }

    func sorted(_ order: SortOrder) -> [Coin] {
        switch order {
        case .byYear:
            return coins.sorted { $0.year > $1.year }
        case .byValue:
            return coins.sorted { $0.estimatedValue > $1.estimatedValue }
        case .byDateAdded:
            return coins.sorted { $0.dateAdded > $1.dateAdded }
        }
    }

    func canAddCoin(isPro: Bool) -> Bool {
        isPro || coins.count < Self.freeCoinLimit
    }

    @discardableResult
    func addCoin(
        denomination: String, year: Int, mintMark: MintMark, grade: CoinGrade,
        purchasePrice: Double, estimatedValue: Double, notes: String, isPro: Bool
    ) -> Bool {
        let trimmed = denomination.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, canAddCoin(isPro: isPro) else { return false }
        let coin = Coin(
            denomination: trimmed, year: year, mintMark: mintMark, grade: grade,
            purchasePrice: max(0, purchasePrice), estimatedValue: max(0, estimatedValue), notes: notes
        )
        coins.append(coin)
        save()
        return true
    }

    func updateCoin(
        _ id: UUID, denomination: String, year: Int, mintMark: MintMark, grade: CoinGrade,
        purchasePrice: Double, estimatedValue: Double, notes: String
    ) {
        let trimmed = denomination.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = coins.firstIndex(where: { $0.id == id }) else { return }
        coins[idx].denomination = trimmed
        coins[idx].year = year
        coins[idx].mintMark = mintMark
        coins[idx].grade = grade
        coins[idx].purchasePrice = max(0, purchasePrice)
        coins[idx].estimatedValue = max(0, estimatedValue)
        coins[idx].notes = notes
        save()
    }

    func deleteCoin(_ id: UUID) {
        coins.removeAll { $0.id == id }
        save()
    }

    func moveCoins(from source: IndexSet, to destination: Int) {
        coins.move(fromOffsets: source, toOffset: destination)
        save()
    }

    func deleteAllData() {
        coins = []
        seedDefaults()
    }

    // MARK: - Persistence

    private struct Snapshot: Codable {
        var coins: [Coin]
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        if let decoded = try? JSONDecoder().decode(Snapshot.self, from: data) {
            coins = decoded.coins
        }
    }

    private func save() {
        let snapshot = Snapshot(coins: coins)
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
