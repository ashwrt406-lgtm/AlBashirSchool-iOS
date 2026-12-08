import Combine
import UIKit

@MainActor
final class QuickActionRouter: ObservableObject {
    static let shared = QuickActionRouter()

    @Published var pendingURL: URL?

    private init() {}

    func handle(shortcutType: String) {
        guard let action = AppConfig.QuickAction(rawValue: shortcutType) else { return }
        pendingURL = action.targetURL
    }

    func handle(incomingURL: URL) {
        if let scheme = incomingURL.scheme?.lowercased(),
           (scheme == "https" || scheme == "http"),
           let host = incomingURL.host?.lowercased(),
           AppConfig.allowedHosts.contains(host) {
            pendingURL = incomingURL
            return
        }

        // Custom URL scheme support: albashirschool://screen?name=homework
        if incomingURL.scheme?.lowercased() == "albashirschool" {
            let components = URLComponents(url: incomingURL, resolvingAgainstBaseURL: false)
            if let screen = components?.queryItems?.first(where: { $0.name == "screen" })?.value,
               !screen.isEmpty {
                var target = URLComponents(url: AppConfig.baseURL, resolvingAgainstBaseURL: false)
                target?.queryItems = [URLQueryItem(name: "screen", value: screen)]
                pendingURL = target?.url ?? AppConfig.baseURL
            } else {
                pendingURL = AppConfig.baseURL
            }
        }
    }

    func consumePendingURL() -> URL? {
        defer { pendingURL = nil }
        return pendingURL
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        true
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        if let shortcutItem = options.shortcutItem {
            let shortcutType = shortcutItem.type
            Task { @MainActor in
                QuickActionRouter.shared.handle(shortcutType: shortcutType)
            }
        }

        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }

    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        if UIDevice.current.userInterfaceIdiom == .pad {
            return .all
        }
        return .portrait
    }
}

final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(
        _ windowScene: UIWindowScene,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let shortcutType = shortcutItem.type
        Task { @MainActor in
            QuickActionRouter.shared.handle(shortcutType: shortcutType)
            completionHandler(true)
        }
    }
}
