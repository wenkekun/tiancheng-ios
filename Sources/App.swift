import SwiftUI

@main
struct TianchengApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            MergeFormView()
                .environmentObject(model)
                .preferredColorScheme(.light)
        }
    }
}
