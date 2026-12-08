import Combine
import SwiftUI

struct ContentView: View {
    @StateObject private var webStore = WebViewStore()
    @StateObject private var networkMonitor = NetworkMonitor()
    @ObservedObject private var quickActionRouter = QuickActionRouter.shared

    @State private var wasOffline = false

    private var shouldShowSplash: Bool {
        !webStore.hasFinishedInitialLoad && webStore.loadErrorMessage == nil
    }

    var body: some View {
        ZStack {
            Color("LaunchBackground")
                .ignoresSafeArea()

            VStack(spacing: 0) {
                if webStore.isLoading && webStore.hasFinishedInitialLoad && webStore.estimatedProgress < 1.0 {
                    LoadingProgressBar(progress: webStore.estimatedProgress)
                        .transition(.opacity)
                }

                WebViewContainer(webView: webStore.webView)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if let errorMessage = webStore.loadErrorMessage {
                OfflineErrorView(
                    message: errorMessage,
                    isConnected: networkMonitor.isConnected,
                    onRetry: {
                        webStore.reload()
                    }
                )
                .transition(.opacity)
            }

            if shouldShowSplash {
                SplashOverlayView()
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.3), value: shouldShowSplash)
        .animation(.easeInOut(duration: 0.2), value: webStore.loadErrorMessage != nil)
        .onAppear {
            let initialURL = quickActionRouter.consumePendingURL()
            webStore.loadInitialIfNeeded(preferredURL: initialURL)
        }
        .onReceive(quickActionRouter.$pendingURL.compactMap { $0 }) { _ in
            if let nextURL = quickActionRouter.consumePendingURL() {
                webStore.load(url: nextURL)
            }
        }
        .onReceive(networkMonitor.$isConnected) { isConnected in
            if !isConnected {
                wasOffline = true
            } else if wasOffline {
                wasOffline = false
                if webStore.loadErrorMessage != nil {
                    webStore.reload()
                }
            }
        }
        .sheet(item: $webStore.activeSafariItem) { item in
            SafariView(url: item.url)
                .ignoresSafeArea()
        }
        .sheet(item: $webStore.shareFileItem) { item in
            ActivityView(activityItems: [item.fileURL])
        }
    }
}

private struct LoadingProgressBar: View {
    let progress: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Color("AccentColor").opacity(0.15)
                Color("AccentColor")
                    .frame(width: max(0, min(1, progress)) * geometry.size.width)
                    .animation(.easeOut(duration: 0.18), value: progress)
            }
        }
        .frame(height: 2.5)
        .environment(\.layoutDirection, .rightToLeft)
    }
}
