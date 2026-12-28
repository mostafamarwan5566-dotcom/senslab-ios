import SwiftUI

@main
struct SensLabApp: App {
    @StateObject private var model = AppModel.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
                .environment(\.layoutDirection, .rightToLeft)
                .tint(Palette.red)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        TabView(selection: $model.selectedTab) {
            HomeView()
                .tabItem { Label("الرئيسية", systemImage: "house.fill") }
                .tag(0)
            TestView()
                .tabItem { Label("الاختبار", systemImage: "scope") }
                .tag(1)
            RecoilView()
                .tabItem { Label("الارتداد", systemImage: "flame.fill") }
                .tag(2)
            ResultView()
                .tabItem { Label("النتيجة", systemImage: "chart.bar.fill") }
                .tag(3)
        }
        .toolbarBackground(Palette.ink2, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}
