import SwiftUI

@main
struct SinFiltroApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            ScanHomeView()
                .environment(model)
                .tint(Palette.accent)
        }
    }
}
