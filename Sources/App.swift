import SwiftUI

@main
struct AimlockPedinhiosApp: App {
    @StateObject private var engine = AimEngine()

    var body: some Scene {
        WindowGroup {
            DashboardView()
                .environmentObject(engine)
                .preferredColorScheme(.dark)
                .tint(Neon.cyan)
        }
    }
}
