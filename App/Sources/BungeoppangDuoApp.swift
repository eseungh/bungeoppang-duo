import SwiftUI

@main
@MainActor
struct BungeoppangDuoApp: App {
    @State private var viewModel = GameViewModel()

    var body: some Scene {
        WindowGroup {
            RootGameView(viewModel: viewModel)
                .preferredColorScheme(.light)
        }
    }
}
