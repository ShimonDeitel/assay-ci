import SwiftUI

struct CollectionListView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var purchases: PurchaseManager
    @AppStorage("assay_sort_order") private var sortOrderRaw: String = SortOrder.byDateAdded.rawValue
    @AppStorage("assay_show_value_column") private var showValueColumn: Bool = true

    @State private var sheetMode: CoinSheetMode?
    @State private var deletingCoin: Coin?

    private var sortOrder: SortOrder {
        SortOrder(rawValue: sortOrderRaw) ?? .byDateAdded
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ASTheme.backdrop.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        header

                        ValueTickerCard(
                            totalValue: store.totalEstimatedValue,
                            appreciation: store.totalAppreciation,
                            appreciationPercent: store.totalAppreciationPercent
                        )
                        .padding(.horizontal, 18)

                        if store.coins.isEmpty {
                            emptyState
                        } else {
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                                ForEach(store.sorted(sortOrder)) { coin in
                                    CoinCard(coin: coin, showValue: showValueColumn) {
                                        sheetMode = .editCoin(coin)
                                    } onDelete: {
                                        Haptics.warning()
                                        deletingCoin = coin
                                    }
                                }
                            }
                            .padding(.horizontal, 18)

                            if !purchases.isPro {
                                Text("Free plan: \(store.coins.count)/\(Store.freeCoinLimit) coins logged")
                                    .font(.caption)
                                    .foregroundStyle(ASTheme.inkFaded)
                                    .padding(.horizontal, 18)
                            }
                        }
                    }
                    .padding(.bottom, 24)
                }
            }
            .navigationBarHidden(true)
            .sheet(item: $sheetMode) { mode in
                switch mode {
                case .paywall:
                    PaywallView().environmentObject(purchases)
                case .addCoin, .editCoin:
                    CoinEditSheet(mode: mode) { denomination, year, mintMark, grade, purchase, estimated, notes in
                        switch mode {
                        case .addCoin:
                            store.addCoin(denomination: denomination, year: year, mintMark: mintMark, grade: grade,
                                          purchasePrice: purchase, estimatedValue: estimated, notes: notes, isPro: purchases.isPro)
                        case .editCoin(let coin):
                            store.updateCoin(coin.id, denomination: denomination, year: year, mintMark: mintMark, grade: grade,
                                             purchasePrice: purchase, estimatedValue: estimated, notes: notes)
                        case .paywall:
                            break
                        }
                    }
                }
            }
            .confirmationDialog(
                "Remove \(deletingCoin?.displayTitle ?? "Coin")?",
                isPresented: Binding(
                    get: { deletingCoin != nil },
                    set: { if !$0 { deletingCoin = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Remove", role: .destructive) {
                    if let deletingCoin {
                        store.deleteCoin(deletingCoin.id)
                    }
                    deletingCoin = nil
                }
                Button("Cancel", role: .cancel) { deletingCoin = nil }
            }
        }
    }

    private var header: some View {
        HStack {
            Text("Assay")
                .font(ASTheme.titleFont)
                .foregroundStyle(ASTheme.ink)
            Spacer()
            Button {
                if store.canAddCoin(isPro: purchases.isPro) {
                    sheetMode = .addCoin
                } else {
                    sheetMode = .paywall
                }
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(ASTheme.gold)
            }
            .accessibilityIdentifier("addCoinButton")
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "circle.dashed")
                .font(.system(size: 34))
                .foregroundStyle(ASTheme.inkFaded)
            Text("Nothing logged yet. Tap + to add your first coin.")
                .font(.subheadline)
                .foregroundStyle(ASTheme.inkFaded)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

/// Quirky signature feature: total collection value that visually counts up
/// like an odometer whenever the view appears or the total changes, rather
/// than snapping instantly to the new figure.
struct ValueTickerCard: View {
    let totalValue: Double
    let appreciation: Double
    let appreciationPercent: Double

    @State private var displayedValue: Double = 0

    private var appreciationColor: Color {
        appreciation >= 0 ? ASTheme.gain : ASTheme.loss
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Collection Value")
                .font(.caption.weight(.semibold))
                .foregroundStyle(ASTheme.inkFaded)
                .textCase(.uppercase)

            Text(displayedValue, format: .currency(code: "USD"))
                .font(ASTheme.displayFont)
                .foregroundStyle(ASTheme.ink)
                .contentTransition(.numericText(value: displayedValue))
                .accessibilityIdentifier("totalValueTicker")

            HStack(spacing: 6) {
                Image(systemName: appreciation >= 0 ? "arrow.up.right" : "arrow.down.right")
                Text("\(appreciation >= 0 ? "+" : "")\(appreciation, format: .currency(code: "USD")) (\(String(format: "%.1f", appreciationPercent))%)")
                    .font(.subheadline.weight(.medium))
            }
            .foregroundStyle(appreciationColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(ASTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(ASTheme.gold.opacity(0.35), lineWidth: 1.5)
        )
        .onAppear { animateTicker(to: totalValue) }
        .onChange(of: totalValue) { _, newValue in animateTicker(to: newValue) }
    }

    private func animateTicker(to target: Double) {
        withAnimation(.easeOut(duration: 0.9)) {
            displayedValue = target
        }
    }
}

/// The quirky signature interaction: a round embossed coin card that flips on
/// tap between an obverse face (denomination/year/mint mark) and a reverse
/// face (grade, value, appreciation, notes) — a physical coin-album feel
/// instead of a plain list row.
struct CoinCard: View {
    let coin: Coin
    let showValue: Bool
    let onEdit: () -> Void
    let onDelete: () -> Void

    @State private var isFlipped = false

    private var metal: Color { ASTheme.metalTone(for: coin.denomination) }

    var body: some View {
        ZStack {
            if isFlipped {
                reverseFace
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            } else {
                obverseFace
            }
        }
        .frame(height: 190)
        .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
        .animation(.spring(response: 0.5, dampingFraction: 0.75), value: isFlipped)
        .onTapGesture {
            Haptics.light()
            isFlipped.toggle()
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("coinCard_\(coin.displayTitle)")
        .contextMenu {
            Button(action: onEdit) {
                Label("Edit Coin", systemImage: "pencil")
            }
            Button(role: .destructive, action: onDelete) {
                Label("Remove Coin", systemImage: "trash")
            }
        }
    }

    private var obverseFace: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [metal.opacity(0.9), metal.opacity(0.5)],
                            center: .topLeading, startRadius: 4, endRadius: 60
                        )
                    )
                    .overlay(Circle().strokeBorder(ASTheme.ink.opacity(0.25), lineWidth: 2))
                Text(String(coin.year))
                    .font(.system(size: 20, weight: .bold, design: .serif))
                    .foregroundStyle(ASTheme.backdrop)
            }
            .frame(width: 84, height: 84)

            Text(coin.denomination)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(ASTheme.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)

            Text(coin.mintMark == .none ? "No mint mark" : "Mint: \(coin.mintMark.rawValue)")
                .font(.caption)
                .foregroundStyle(ASTheme.inkFaded)
        }
        .frame(maxWidth: .infinity)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18).fill(ASTheme.surface))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(metal.opacity(0.4), lineWidth: 1.5))
    }

    private var reverseFace: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(coin.grade.shortLabel)
                .font(.caption.weight(.bold))
                .foregroundStyle(ASTheme.backdrop)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Capsule().fill(metal))

            if showValue {
                Text(coin.estimatedValue, format: .currency(code: "USD"))
                    .font(.headline)
                    .foregroundStyle(ASTheme.ink)

                HStack(spacing: 4) {
                    Image(systemName: coin.hasAppreciated ? "arrow.up.right" : "arrow.down.right")
                        .font(.caption2)
                    Text(coin.appreciation, format: .currency(code: "USD"))
                        .font(.caption.weight(.medium))
                }
                .foregroundStyle(coin.hasAppreciated ? ASTheme.gain : ASTheme.loss)
            }

            if !coin.notes.isEmpty {
                Text(coin.notes)
                    .font(.caption2)
                    .foregroundStyle(ASTheme.inkFaded)
                    .lineLimit(3)
            }

            Spacer(minLength: 0)

            Text("Tap to flip back")
                .font(.caption2)
                .foregroundStyle(ASTheme.inkFaded)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18).fill(ASTheme.surfaceRaised))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(metal.opacity(0.4), lineWidth: 1.5))
    }
}

#Preview {
    CollectionListView()
        .environmentObject(Store())
        .environmentObject(PurchaseManager())
}
