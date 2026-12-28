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
                .statusBarHidden(true)
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ZStack {
            switch model.screen {
            case .home:
                HomeView()
                    .transition(.opacity)
            case .test:
                TestView()
                    .transition(.opacity)
            case .range:
                RangeView()
                    .transition(.opacity)
            case .result:
                ResultView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: model.screen)
    }
}
