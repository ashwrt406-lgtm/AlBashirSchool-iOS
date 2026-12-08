import SwiftUI

@main
struct AlBashirSchoolApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
                .onOpenURL { url in
                    QuickActionRouter.shared.handle(incomingURL: url)
                }
        }
    }
}
