import Foundation
import UIKit
import WebKit

@MainActor
final class WebViewCoordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate, WKScriptMessageHandler {
    private weak var store: WebViewStore?
    private var downloadDestinations: [ObjectIdentifier: URL] = [:]

    init(store: WebViewStore) {
        self.store = store
    }

    // MARK: - WKNavigationDelegate

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        // Allow embedded iframes (e.g. YouTube educational videos)
        if let targetFrame = navigationAction.targetFrame, !targetFrame.isMainFrame {
            decisionHandler(.allow)
            return
        }

        if navigationAction.shouldPerformDownload {
            decisionHandler(.download)
            return
        }

        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        let scheme = url.scheme?.lowercased() ?? ""

        if scheme == "about" || scheme == "blob" {
            decisionHandler(.allow)
            return
        }

        if AppConfig.externalAppSchemes.contains(scheme) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            decisionHandler(.cancel)
            return
        }

        let host = url.host?.lowercased() ?? ""

        if AppConfig.externalAppHosts.contains(host) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            decisionHandler(.cancel)
            return
        }

        if AppConfig.allowedHosts.contains(host) {
            if navigationAction.targetFrame == nil {
                webView.load(navigationAction.request)
                decisionHandler(.cancel)
            } else {
                decisionHandler(.allow)
            }
            return
        }

        if scheme == "http" || scheme == "https" {
            store?.openExternalURL(url)
            decisionHandler(.cancel)
            return
        }

        UIApplication.shared.open(url, options: [:], completionHandler: nil)
        decisionHandler(.cancel)
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse,
        decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
    ) {
        if !navigationResponse.canShowMIMEType {
            decisionHandler(.download)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        store?.didFinishNavigation()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        store?.didFailNavigation(error: error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        store?.didFailNavigation(error: error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = self
    }

    // MARK: - WKUIDelegate

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard let url = navigationAction.request.url else { return nil }
        let scheme = url.scheme?.lowercased() ?? ""
        let host = url.host?.lowercased() ?? ""

        if AppConfig.allowedHosts.contains(host) {
            webView.load(navigationAction.request)
        } else if AppConfig.externalAppSchemes.contains(scheme) || AppConfig.externalAppHosts.contains(host) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        } else if scheme == "http" || scheme == "https" {
            store?.openExternalURL(url)
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        requestMediaCapturePermissionFor origin: WKSecurityOrigin,
        initiatedByFrame frame: WKFrameInfo,
        type: WKMediaCaptureType,
        decisionHandler: @escaping (WKPermissionDecision) -> Void
    ) {
        if AppConfig.allowedHosts.contains(origin.host.lowercased()) {
            decisionHandler(.grant)
        } else {
            decisionHandler(.prompt)
        }
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        guard let presenter = topViewController() else {
            completionHandler()
            return
        }

        let alert = UIAlertController(title: AppConfig.appName, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "حسناً", style: .default) { _ in
            completionHandler()
        })
        presenter.present(alert, animated: true)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        guard let presenter = topViewController() else {
            completionHandler(false)
            return
        }

        let alert = UIAlertController(title: AppConfig.appName, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "إلغاء", style: .cancel) { _ in
            completionHandler(false)
        })
        alert.addAction(UIAlertAction(title: "تأكيد", style: .default) { _ in
            completionHandler(true)
        })
        presenter.present(alert, animated: true)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (String?) -> Void
    ) {
        guard let presenter = topViewController() else {
            completionHandler(nil)
            return
        }

        let alert = UIAlertController(title: AppConfig.appName, message: prompt, preferredStyle: .alert)
        alert.addTextField { textField in
            textField.text = defaultText
            textField.textAlignment = .right
        }
        alert.addAction(UIAlertAction(title: "إلغاء", style: .cancel) { _ in
            completionHandler(nil)
        })
        alert.addAction(UIAlertAction(title: "حسناً", style: .default) { _ in
            completionHandler(alert.textFields?.first?.text)
        })
        presenter.present(alert, animated: true)
    }

    // MARK: - WKDownloadDelegate

    func download(
        _ download: WKDownload,
        decideDestinationUsing response: URLResponse,
        suggestedFilename: String,
        completionHandler: @escaping (URL?) -> Void
    ) {
        let filename = sanitizedFilename(suggestedFilename, mimeType: response.mimeType)
        guard let destinationURL = makeUniqueDownloadURL(filename: filename) else {
            completionHandler(nil)
            return
        }
        downloadDestinations[ObjectIdentifier(download)] = destinationURL
        completionHandler(destinationURL)
    }

    func downloadDidFinish(_ download: WKDownload) {
        let key = ObjectIdentifier(download)
        if let destinationURL = downloadDestinations.removeValue(forKey: key) {
            store?.presentShareSheet(for: destinationURL)
        }
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        downloadDestinations.removeValue(forKey: ObjectIdentifier(download))
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        switch message.name {
        case WebBridgeMessage.print:
            if let webView = message.webView {
                presentPrintDialog(for: webView)
            }
        case WebBridgeMessage.download:
            handleDataURLDownload(body: message.body)
        default:
            break
        }
    }

    // MARK: - Native Bridges & Helpers

    private func presentPrintDialog(for webView: WKWebView) {
        guard UIPrintInteractionController.isPrintingAvailable else { return }

        let printController = UIPrintInteractionController.shared
        let printInfo = UIPrintInfo(dictionary: nil)
        printInfo.outputType = .general
        let pageTitle = webView.title?.trimmingCharacters(in: .whitespacesAndNewlines)
        printInfo.jobName = (pageTitle?.isEmpty == false ? pageTitle : nil) ?? AppConfig.appName
        printController.printInfo = printInfo
        printController.printFormatter = webView.viewPrintFormatter()

        if UIDevice.current.userInterfaceIdiom == .pad, let view = topViewController()?.view {
            let rect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
            printController.present(from: rect, in: view, animated: true, completionHandler: nil)
        } else {
            printController.present(animated: true, completionHandler: nil)
        }
    }

    private func handleDataURLDownload(body: Any) {
        guard let payload = body as? [String: Any],
              let dataUrl = payload["dataUrl"] as? String,
              let commaRange = dataUrl.range(of: ",") else {
            return
        }

        let header = String(dataUrl[..<commaRange.lowerBound])
        let base64Part = String(dataUrl[commaRange.upperBound...])
        guard let data = Data(base64Encoded: base64Part, options: .ignoreUnknownCharacters) else {
            return
        }

        let mimeType = extractMimeType(from: header)
        let rawFilename = (payload["filename"] as? String) ?? "albashir-file"
        let filename = sanitizedFilename(rawFilename, mimeType: mimeType)

        guard let destinationURL = makeUniqueDownloadURL(filename: filename) else { return }

        do {
            try data.write(to: destinationURL, options: .atomic)
            store?.presentShareSheet(for: destinationURL)
        } catch {
            // Silently ignore write failures
        }
    }

    private func extractMimeType(from dataUrlHeader: String) -> String? {
        // Format: data:image/png;base64
        guard dataUrlHeader.hasPrefix("data:") else { return nil }
        let stripped = dataUrlHeader.dropFirst("data:".count)
        return stripped.split(separator: ";").first.map(String.init)
    }

    private func sanitizedFilename(_ raw: String, mimeType: String?) -> String {
        let cleaned = raw
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: "\\", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        var name = cleaned.isEmpty ? "albashir-file" : cleaned

        if !name.contains("."), let mimeType {
            switch mimeType.lowercased() {
            case "image/png":
                name += ".png"
            case "image/jpeg", "image/jpg":
                name += ".jpg"
            case "application/pdf":
                name += ".pdf"
            case "text/plain":
                name += ".txt"
            case "audio/mp4", "audio/m4a":
                name += ".m4a"
            default:
                break
            }
        }
        return name
    }

    private func makeUniqueDownloadURL(filename: String) -> URL? {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("AlBashirDownloads", isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            return directory.appendingPathComponent(filename)
        } catch {
            return nil
        }
    }

    private func topViewController() -> UIViewController? {
        let activeScene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
            ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first

        let root = activeScene?.keyWindow?.rootViewController
        return Self.findTopController(from: root)
    }

    private static func findTopController(from root: UIViewController?) -> UIViewController? {
        if let navigationController = root as? UINavigationController {
            return findTopController(from: navigationController.visibleViewController)
        }
        if let tabBarController = root as? UITabBarController,
           let selected = tabBarController.selectedViewController {
            return findTopController(from: selected)
        }
        if let presented = root?.presentedViewController {
            return findTopController(from: presented)
        }
        return root
    }
}
