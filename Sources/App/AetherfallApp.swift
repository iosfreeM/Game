import SwiftUI

@main
struct AetherfallApp: App {
    @StateObject private var viewModel: GameViewModel
    private let scene: GameScene

    init() {
        let vm = GameViewModel()
        _viewModel = StateObject(wrappedValue: vm)
        self.scene = GameScene(viewModel: vm, size: UIScreen.main.bounds.size)
    }

    var body: some Scene {
        WindowGroup {
            GameView(viewModel: viewModel, scene: scene)
                .preferredColorScheme(.dark)
                .statusBarHidden(true)
        }
    }
}
