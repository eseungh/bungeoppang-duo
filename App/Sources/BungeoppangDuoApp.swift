import SwiftUI

@main
struct BungeoppangDuoApp: App {
    @State private var viewModel = GameViewModel()

    var body: some Scene {
        WindowGroup {
            RootGameView(viewModel: viewModel)
                .preferredColorScheme(.light)
        }
    }
}
