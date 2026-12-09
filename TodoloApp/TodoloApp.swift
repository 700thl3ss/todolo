import SwiftUI

@main
struct TodoloApp: App {
    @StateObject private var viewModel = TodoloViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ListsHomeView()
                .environmentObject(viewModel)
                .onOpenURL { url in
                    viewModel.handleDeepLink(url)
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        viewModel.reloadFromDisk()
                    }
                }
        }
    }
}
