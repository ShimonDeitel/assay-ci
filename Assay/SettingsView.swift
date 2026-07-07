import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: Store
    @EnvironmentObject private var purchases: PurchaseManager
    @AppStorage("assay_haptics_enabled") private var hapticsEnabled: Bool = true
    @AppStorage("assay_default_currency") private var defaultCurrency: String = "USD"
    @AppStorage("assay_sort_order") private var sortOrderRaw: String = SortOrder.byDateAdded.rawValue
    @AppStorage("assay_show_value_column") private var showValueColumn: Bool = true

    @State private var showingDeleteConfirm = false
    @State private var sheetMode: CoinSheetMode?

    private var sortOrder: Binding<SortOrder> {
        Binding(
            get: { SortOrder(rawValue: sortOrderRaw) ?? .byDateAdded },
            set: { sortOrderRaw = $0.rawValue }
        )
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ASTheme.backdrop.ignoresSafeArea()

                Form {
                    Section("Collection Preferences") {
                        Picker("Default Currency", selection: $defaultCurrency) {
                            Text("USD ($)").tag("USD")
                            Text("EUR (€)").tag("EUR")
                            Text("GBP (£)").tag("GBP")
                            Text("CAD ($)").tag("CAD")
                        }
                        .accessibilityIdentifier("currencyPicker")

                        Picker("Sort Coins By", selection: sortOrder) {
                            ForEach(SortOrder.allCases) { order in
                                Text(order.rawValue).tag(order)
                            }
                        }
                        .accessibilityIdentifier("sortOrderPicker")

                        Toggle(isOn: $showValueColumn) {
                            Label("Show Estimated Value", systemImage: "dollarsign.circle.fill")
                                .foregroundStyle(ASTheme.ink)
                        }
                        .tint(ASTheme.gold)
                        .accessibilityIdentifier("showValueToggle")
                    }
                    .listRowBackground(ASTheme.surface)

                    Section {
                        if purchases.isPro {
                            HStack {
                                Image(systemName: "checkmark.seal.fill").foregroundStyle(ASTheme.gold)
                                Text("Assay Pro active")
                                    .foregroundStyle(ASTheme.ink)
                            }
                        } else {
                            Button {
                                sheetMode = .paywall
                            } label: {
                                HStack {
                                    Image(systemName: "star.fill").foregroundStyle(ASTheme.gold)
                                    Text("Unlock Assay Pro")
                                        .foregroundStyle(ASTheme.ink)
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(ASTheme.inkFaded)
                                }
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("unlockProButton")
                        }

                        Button {
                            Task { await purchases.restore() }
                        } label: {
                            Label("Restore Purchases", systemImage: "arrow.clockwise")
                                .foregroundStyle(ASTheme.ink)
                        }
                        .buttonStyle(.plain)
                    }
                    .listRowBackground(ASTheme.surface)

                    Section("Collection") {
                        ForEach(store.coins) { coin in
                            HStack {
                                Text(coin.displayTitle).foregroundStyle(ASTheme.ink)
                                Spacer()
                                Text(coin.grade.shortLabel)
                                    .font(.caption)
                                    .foregroundStyle(ASTheme.inkFaded)
                                Button {
                                    sheetMode = .editCoin(coin)
                                } label: {
                                    Image(systemName: "pencil.circle").foregroundStyle(ASTheme.inkFaded)
                                }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("editCoin_\(coin.displayTitle)")
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    store.deleteCoin(coin.id)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .accessibilityIdentifier("deleteCoinSwipe_\(coin.displayTitle)")
                            }
                        }
                        .onMove { source, destination in
                            store.moveCoins(from: source, to: destination)
                        }

                        Button {
                            if store.canAddCoin(isPro: purchases.isPro) {
                                sheetMode = .addCoin
                            } else {
                                sheetMode = .paywall
                            }
                        } label: {
                            Label("Add Coin", systemImage: "plus.circle")
                                .foregroundStyle(ASTheme.gold)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("settingsAddCoinButton")

                        if !purchases.isPro {
                            Text("\(store.coins.count)/\(Store.freeCoinLimit) free coins used")
                                .font(.caption)
                                .foregroundStyle(ASTheme.inkFaded)
                        }
                    }
                    .listRowBackground(ASTheme.surface)

                    Section("Preferences") {
                        Toggle(isOn: $hapticsEnabled) {
                            Label("Haptics", systemImage: "hand.tap.fill")
                                .foregroundStyle(ASTheme.ink)
                        }
                        .tint(ASTheme.gold)
                        .onChange(of: hapticsEnabled) { _, newValue in
                            Haptics.enabled = newValue
                        }
                    }
                    .listRowBackground(ASTheme.surface)

                    Section("About") {
                        Link(destination: URL(string: "https://shimondeitel.github.io/cool-apps-legal/assay/privacy.html")!) {
                            Label("Privacy Policy", systemImage: "hand.raised.fill")
                                .foregroundStyle(ASTheme.ink)
                        }
                        Link(destination: URL(string: "https://shimondeitel.github.io/cool-apps-legal/assay/support.html")!) {
                            Label("Support", systemImage: "questionmark.circle")
                                .foregroundStyle(ASTheme.ink)
                        }
                        Link(destination: URL(string: "mailto:s0533495227@gmail.com")!) {
                            Label("Contact Support", systemImage: "envelope.fill")
                                .foregroundStyle(ASTheme.ink)
                        }
                        HStack {
                            Text("Version").foregroundStyle(ASTheme.ink)
                            Spacer()
                            Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                                .foregroundStyle(ASTheme.inkFaded)
                        }
                    }
                    .listRowBackground(ASTheme.surface)

                    Section {
                        Button(role: .destructive) {
                            showingDeleteConfirm = true
                        } label: {
                            Label("Delete All Data", systemImage: "trash.fill")
                        }
                        .buttonStyle(.plain)
                    }
                    .listRowBackground(ASTheme.surface)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .toolbarBackground(ASTheme.backdrop, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar { EditButton() }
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
            .alert("Delete All Data?", isPresented: $showingDeleteConfirm) {
                Button("Cancel", role: .cancel) {}
                Button("Delete Everything", role: .destructive) {
                    store.deleteAllData()
                }
            } message: {
                Text("This permanently removes every logged coin. This cannot be undone.")
            }
        }
        .dismissKeyboardOnTap()
    }
}

#Preview {
    SettingsView()
        .environmentObject(Store())
        .environmentObject(PurchaseManager())
}
