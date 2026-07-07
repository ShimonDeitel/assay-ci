import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            CollectionListView()
                .tabItem {
                    Label("Home", systemImage: "circle.grid.cross.fill")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .tint(ASTheme.gold)
        .onAppear {
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = UIColor(ASTheme.surface)
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }
}

#Preview {
    RootTabView()
        .environmentObject(Store())
        .environmentObject(PurchaseManager())
}
