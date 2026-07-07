import SwiftUI

/// One unified sheet enum per screen — stacking multiple `.sheet(item:)` or
/// `.alert(...)` modifiers on the same view is a known SwiftUI bug (only the
/// last-declared one reliably fires). Route every sheet through this enum.
enum CoinSheetMode: Identifiable {
    case addCoin
    case editCoin(Coin)
    case paywall

    var id: String {
        switch self {
        case .addCoin: return "add"
        case .editCoin(let coin): return coin.id.uuidString
        case .paywall: return "paywall"
        }
    }
}

struct CoinEditSheet: View {
    let mode: CoinSheetMode
    let onSave: (String, Int, MintMark, CoinGrade, Double, Double, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var denomination: String
    @State private var year: Int
    @State private var mintMark: MintMark
    @State private var grade: CoinGrade
    @State private var purchasePriceText: String
    @State private var estimatedValueText: String
    @State private var notes: String

    init(mode: CoinSheetMode, onSave: @escaping (String, Int, MintMark, CoinGrade, Double, Double, String) -> Void) {
        self.mode = mode
        self.onSave = onSave
        switch mode {
        case .editCoin(let coin):
            _denomination = State(initialValue: coin.denomination)
            _year = State(initialValue: coin.year)
            _mintMark = State(initialValue: coin.mintMark)
            _grade = State(initialValue: coin.grade)
            _purchasePriceText = State(initialValue: String(format: "%.2f", coin.purchasePrice))
            _estimatedValueText = State(initialValue: String(format: "%.2f", coin.estimatedValue))
            _notes = State(initialValue: coin.notes)
        default:
            _denomination = State(initialValue: "")
            _year = State(initialValue: Calendar.current.component(.year, from: Date()))
            _mintMark = State(initialValue: .none)
            _grade = State(initialValue: .fine)
            _purchasePriceText = State(initialValue: "")
            _estimatedValueText = State(initialValue: "")
            _notes = State(initialValue: "")
        }
    }

    private var title: String {
        if case .editCoin = mode { return "Edit Coin" }
        return "New Coin"
    }

    private var isValid: Bool {
        !denomination.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Coin") {
                    TextField("Denomination (e.g. Morgan Dollar)", text: $denomination)
                        .accessibilityIdentifier("coinDenominationField")

                    Stepper("Year: \(String(year))", value: $year, in: 1700...2100)
                        .accessibilityIdentifier("coinYearStepper")

                    Picker("Mint Mark", selection: $mintMark) {
                        ForEach(MintMark.allCases) { mark in
                            Text(mark.rawValue).tag(mark)
                        }
                    }
                    .accessibilityIdentifier("coinMintMarkPicker")

                    Picker("Grade", selection: $grade) {
                        ForEach(CoinGrade.allCases) { g in
                            Text(g.rawValue).tag(g)
                        }
                    }
                    .accessibilityIdentifier("coinGradePicker")
                }

                Section("Value") {
                    HStack {
                        Text("Purchase Price")
                        Spacer()
                        TextField("0.00", text: $purchasePriceText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("coinPurchasePriceField")
                    }
                    HStack {
                        Text("Estimated Value")
                        Spacer()
                        TextField("0.00", text: $estimatedValueText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("coinEstimatedValueField")
                    }
                }

                Section("Notes") {
                    TextField("Condition details, provenance, etc.", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                        .accessibilityIdentifier("coinNotesField")
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let purchase = Double(purchasePriceText) ?? 0
                        let estimated = Double(estimatedValueText) ?? 0
                        onSave(denomination, year, mintMark, grade, purchase, estimated, notes)
                        dismiss()
                    }
                    .accessibilityIdentifier("coinSaveButton")
                    .disabled(!isValid)
                }
            }
        }
        .dismissKeyboardOnTap()
    }
}
