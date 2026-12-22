import SwiftUI

@main
struct NofilterApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            ScanHomeView()
                .environment(model)
                .tint(Palette.accent)
                .environment(\.locale, model.appLanguage.locale ?? .current)
        }
    }
}
