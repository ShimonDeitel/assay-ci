import XCTest
@testable import Assay

@MainActor
final class AssayTests: XCTestCase {
    func testAppreciationPositive() {
        let coin = Coin(denomination: "Morgan Dollar", year: 1889, purchasePrice: 100, estimatedValue: 150)
        XCTAssertEqual(coin.appreciation, 50, accuracy: 0.01)
        XCTAssertTrue(coin.hasAppreciated)
        XCTAssertEqual(coin.appreciationPercent, 50, accuracy: 0.01)
    }

    func testAppreciationNegative() {
        let coin = Coin(denomination: "Wheat Cent", year: 1943, purchasePrice: 10, estimatedValue: 4)
        XCTAssertEqual(coin.appreciation, -6, accuracy: 0.01)
        XCTAssertFalse(coin.hasAppreciated)
    }

    func testAppreciationPercentZeroWhenNoPurchasePrice() {
        let coin = Coin(denomination: "Gift Coin", year: 2000, purchasePrice: 0, estimatedValue: 20)
        XCTAssertEqual(coin.appreciationPercent, 0, accuracy: 0.01)
    }

    func testDisplayTitleIncludesMintMark() {
        let coin = Coin(denomination: "Morgan Dollar", year: 1889, mintMark: .cc)
        XCTAssertEqual(coin.displayTitle, "1889 Morgan Dollar (CC)")
    }

    func testDisplayTitleOmitsNoneMintMark() {
        let coin = Coin(denomination: "Lincoln Cent", year: 1950, mintMark: .none)
        XCTAssertEqual(coin.displayTitle, "1950 Lincoln Cent")
    }

    func testStoreTotalValuesSumAcrossCoins() {
        let store = Store()
        for coin in store.coins { store.deleteCoin(coin.id) }
        store.addCoin(denomination: "A", year: 2000, mintMark: .none, grade: .fine, purchasePrice: 10, estimatedValue: 15, notes: "", isPro: true)
        store.addCoin(denomination: "B", year: 2001, mintMark: .none, grade: .fine, purchasePrice: 20, estimatedValue: 25, notes: "", isPro: true)
        XCTAssertEqual(store.totalPurchaseValue, 30, accuracy: 0.01)
        XCTAssertEqual(store.totalEstimatedValue, 40, accuracy: 0.01)
        XCTAssertEqual(store.totalAppreciation, 10, accuracy: 0.01)
    }

    func testStoreAddCoinRespectsFreeLimit() {
        let store = Store()
        for coin in store.coins { store.deleteCoin(coin.id) }
        for i in 0..<Store.freeCoinLimit {
            XCTAssertTrue(store.addCoin(denomination: "Coin \(i)", year: 2000, mintMark: .none, grade: .fine, purchasePrice: 1, estimatedValue: 1, notes: "", isPro: false))
        }
        XCTAssertFalse(store.addCoin(denomination: "Over limit", year: 2000, mintMark: .none, grade: .fine, purchasePrice: 1, estimatedValue: 1, notes: "", isPro: false))
        XCTAssertTrue(store.addCoin(denomination: "Over limit", year: 2000, mintMark: .none, grade: .fine, purchasePrice: 1, estimatedValue: 1, notes: "", isPro: true))
    }

    func testSortedByYearDescending() {
        let store = Store()
        for coin in store.coins { store.deleteCoin(coin.id) }
        store.addCoin(denomination: "Old", year: 1900, mintMark: .none, grade: .fine, purchasePrice: 1, estimatedValue: 1, notes: "", isPro: true)
        store.addCoin(denomination: "New", year: 2020, mintMark: .none, grade: .fine, purchasePrice: 1, estimatedValue: 1, notes: "", isPro: true)
        let sorted = store.sorted(.byYear)
        XCTAssertEqual(sorted.first?.denomination, "New")
    }

    func testSortedByValueDescending() {
        let store = Store()
        for coin in store.coins { store.deleteCoin(coin.id) }
        store.addCoin(denomination: "Cheap", year: 2000, mintMark: .none, grade: .fine, purchasePrice: 1, estimatedValue: 5, notes: "", isPro: true)
        store.addCoin(denomination: "Pricey", year: 2000, mintMark: .none, grade: .fine, purchasePrice: 1, estimatedValue: 500, notes: "", isPro: true)
        let sorted = store.sorted(.byValue)
        XCTAssertEqual(sorted.first?.denomination, "Pricey")
    }

    func testUpdateCoinAppliesChanges() {
        let store = Store()
        for coin in store.coins { store.deleteCoin(coin.id) }
        store.addCoin(denomination: "Draft", year: 2000, mintMark: .none, grade: .fine, purchasePrice: 5, estimatedValue: 5, notes: "", isPro: true)
        guard let coin = store.coins.first else { return XCTFail("coin missing") }
        store.updateCoin(coin.id, denomination: "Final", year: 1999, mintMark: .s, grade: .uncirculated, purchasePrice: 12, estimatedValue: 30, notes: "updated")
        let updated = store.coins.first { $0.id == coin.id }
        XCTAssertEqual(updated?.denomination, "Final")
        XCTAssertEqual(updated?.year, 1999)
        XCTAssertEqual(updated?.mintMark, .s)
        XCTAssertEqual(updated?.estimatedValue, 30, accuracy: 0.01)
    }
}
