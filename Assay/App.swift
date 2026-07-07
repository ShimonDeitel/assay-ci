import SwiftUI

@main
struct AssayApp: App {
    @StateObject private var store = Store()
    @StateObject private var purchases = PurchaseManager()
    @AppStorage("assay_haptics_enabled") private var hapticsEnabled: Bool = true

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(store)
                .environmentObject(purchases)
                .preferredColorScheme(.dark)
                .onAppear {
                    Haptics.enabled = hapticsEnabled
                }
        }
    }
}
