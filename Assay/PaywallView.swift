import SwiftUI

struct PaywallView: View {
    @EnvironmentObject private var purchases: PurchaseManager
    @Environment(\.dismiss) private var dismiss
    @State private var purchasing = false

    var body: some View {
        NavigationStack {
            ZStack {
                ASTheme.backdrop.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        Image(systemName: "circle.grid.cross.fill")
                            .font(.system(size: 56))
                            .foregroundStyle(ASTheme.gold)
                            .padding(.top, 32)

                        Text("Assay Pro")
                            .font(ASTheme.titleFont)
                            .foregroundStyle(ASTheme.ink)

                        VStack(alignment: .leading, spacing: 14) {
                            featureRow("infinity", "Unlimited coins logged")
                            featureRow("chart.line.uptrend.xyaxis", "Full value-history charting")
                            featureRow("sparkles", "Support future updates")
                        }
                        .padding(.horizontal, 32)

                        Spacer(minLength: 8)

                        Button {
                            purchasing = true
                            Task {
                                await purchases.purchase()
                                purchasing = false
                                if purchases.isPro { dismiss() }
                            }
                        } label: {
                            HStack {
                                if purchasing {
                                    ProgressView().tint(ASTheme.backdrop)
                                } else {
                                    Text(purchases.product.map { "Subscribe for \($0.displayPrice)/month" } ?? "Unlock Pro")
                                        .font(.headline)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(ASTheme.gold)
                            .foregroundStyle(ASTheme.backdrop)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .disabled(purchasing || purchases.product == nil)
                        .padding(.horizontal, 24)
                        .accessibilityIdentifier("paywallPurchaseButton")

                        Button("Restore Purchases") {
                            Task { await purchases.restore() }
                        }
                        .font(.footnote)
                        .foregroundStyle(ASTheme.inkFaded)

                        // Guideline 3.1.2 disclosure: price, period, auto-renewal terms, and links.
                        VStack(spacing: 6) {
                            Text("Assay Pro is \(purchases.product?.displayPrice ?? "$0.99") per month. Subscription automatically renews unless cancelled at least 24 hours before the end of the current period. Manage or cancel anytime in Settings > Apple ID > Subscriptions.")
                                .font(.caption2)
                                .foregroundStyle(ASTheme.inkFaded)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)

                            HStack(spacing: 16) {
                                Link("Terms of Use", destination: URL(string: "https://shimondeitel.github.io/cool-apps-legal/assay/terms.html")!)
                                Link("Privacy Policy", destination: URL(string: "https://shimondeitel.github.io/cool-apps-legal/assay/privacy.html")!)
                            }
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(ASTheme.gold)
                        }
                        .padding(.bottom, 24)
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .foregroundStyle(ASTheme.ink)
                }
            }
        }
    }

    private func featureRow(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(ASTheme.gold)
                .frame(width: 24)
            Text(text)
                .foregroundStyle(ASTheme.ink)
        }
    }
}

#Preview {
    PaywallView().environmentObject(PurchaseManager())
}
