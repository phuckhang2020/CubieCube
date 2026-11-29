import SwiftUI

@main
struct CubeSolverApp: App {
    @StateObject private var store = SolverStore()

    var body: some Scene {
        WindowGroup {
            NavigationView {
                InputView()
            }
            .navigationViewStyle(.stack)
            .environmentObject(store)
        }
    }
}
