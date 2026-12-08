import SwiftUI

@main
struct CallPrefixBlockerApp: App {
    @StateObject private var viewModel = RuleListViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(viewModel)
        }
    }
}
