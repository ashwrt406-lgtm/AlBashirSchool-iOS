import Combine
import Foundation
import UIKit
import WebKit

struct DownloadShareItem: Identifiable {
    let id = UUID()
    let fileURL: URL
}

struct ExternalSafariItem: Identifiable {
    let id = UUID()
    let url: URL
}

@MainActor
final class WebViewStore: ObservableObject {
    @Published var isLoading: Bool = true
    @Published var estimatedProgress: Double = 0.0
    @Published var hasFinishedInitialLoad: Bool = false
    @Published var loadErrorMessage: String?
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var activeSafariItem: ExternalSafariItem?
    @Published var shareFileItem: DownloadShareItem?

    let webView: WKWebView

    private var coordinator: WebViewCoordinator?
    private var observations: [NSKeyValueObservation] = []
    private let refreshControl = UIRefreshControl()
    private var lastRequestedURL: URL = AppConfig.baseURL
    private var hasStartedInitialLoad: Bool = false

    init() {
        let configuration = Self.makeWebViewConfiguration()
        let createdWebView = WKWebView(frame: .zero, configuration: configuration)
        self.webView = createdWebView

        let createdCoordinator = WebViewCoordinator(store: self)
        self.coordinator = createdCoordinator
        let weakHandler = WeakScriptMessageHandler(delegate: createdCoordinator)
        configuration.userContentController.add(weakHandler, name: WebBridgeMessage.print)
        configuration.userContentController.add(weakHandler, name: WebBridgeMessage.download)

        configureWebView()
        setupObservations()
    }

    func loadInitialIfNeeded(preferredURL: URL?) {
        guard !hasStartedInitialLoad else {
            if let preferredURL {
                load(url: preferredURL)
            }
            return
        }
        hasStartedInitialLoad = true
        load(url: preferredURL ?? AppConfig.baseURL)
    }

    func load(url: URL) {
        lastRequestedURL = url
        loadErrorMessage = nil
        let request = URLRequest(
            url: url,
            cachePolicy: .useProtocolCachePolicy,
            timeoutInterval: 30
        )
        webView.load(request)
    }

    func reload() {
        loadErrorMessage = nil
        if webView.url != nil {
            webView.reload()
        } else {
            load(url: lastRequestedURL)
        }
    }

    func goBack() {
        if webView.canGoBack {
            webView.goBack()
        }
    }

    func goForward() {
        if webView.canGoForward {
            webView.goForward()
        }
    }

    func didFinishNavigation() {
        loadErrorMessage = nil
        hasFinishedInitialLoad = true
        endRefreshingIfNeeded()
    }

    func didFailNavigation(error: Error) {
        let nsError = error as NSError

        // Ignore benign cancellations and frame load interruptions
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
            endRefreshingIfNeeded()
            return
        }
        if nsError.domain == "WebKitErrorDomain" && nsError.code == 102 {
            endRefreshingIfNeeded()
            return
        }

        endRefreshingIfNeeded()

        switch nsError.code {
        case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost, NSURLErrorDataNotAllowed:
            loadErrorMessage = "لا يوجد اتصال بالإنترنت حالياً. يرجى التحقق من الشبكة والمحاولة مرة أخرى."
        case NSURLErrorTimedOut:
            loadErrorMessage = "استغرق الاتصال بالخادم وقتاً أطول من المعتاد. يرجى المحاولة مجدداً."
        case NSURLErrorCannotFindHost, NSURLErrorCannotConnectToHost, NSURLErrorDNSLookupFailed:
            loadErrorMessage = "تعذر الوصول إلى خادم مدرسة البشير الابتدائية حالياً."
        default:
            loadErrorMessage = "حدث خطأ غير متوقع أثناء تحميل التطبيق. يرجى المحاولة مرة أخرى."
        }
    }

    func openExternalURL(_ url: URL) {
        activeSafariItem = ExternalSafariItem(url: url)
    }

    func presentShareSheet(for fileURL: URL) {
        shareFileItem = DownloadShareItem(fileURL: fileURL)
    }

    @objc private func handlePullToRefresh() {
        reload()
    }

    private func endRefreshingIfNeeded() {
        if refreshControl.isRefreshing {
            refreshControl.endRefreshing()
        }
    }

    private func configureWebView() {
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.allowsLinkPreview = false
        webView.isOpaque = false
        webView.backgroundColor = UIColor(named: "LaunchBackground") ?? .systemBackground
        webView.scrollView.backgroundColor = UIColor(named: "LaunchBackground") ?? .systemBackground
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = true

        refreshControl.tintColor = UIColor(named: "AccentColor") ?? UIColor(red: 13/255, green: 110/255, blue: 86/255, alpha: 1)
        refreshControl.addTarget(self, action: #selector(handlePullToRefresh), for: .valueChanged)
        webView.scrollView.refreshControl = refreshControl

        #if DEBUG
        if #available(iOS 16.4, *) {
            webView.isInspectable = true
        }
        #endif
    }

    private func setupObservations() {
        observations = [
            webView.observe(\.isLoading, options: [.new]) { [weak self] _, change in
                guard let loading = change.newValue else { return }
                Task { @MainActor [weak self] in
                    self?.isLoading = loading
                    if !loading {
                        self?.endRefreshingIfNeeded()
                    }
                }
            },
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] _, change in
                guard let progress = change.newValue else { return }
                Task { @MainActor [weak self] in
                    self?.estimatedProgress = progress
                }
            },
            webView.observe(\.canGoBack, options: [.new]) { [weak self] _, change in
                guard let value = change.newValue else { return }
                Task { @MainActor [weak self] in
                    self?.canGoBack = value
                }
            },
            webView.observe(\.canGoForward, options: [.new]) { [weak self] _, change in
                guard let value = change.newValue else { return }
                Task { @MainActor [weak self] in
                    self?.canGoForward = value
                }
            }
        ]
    }

    private static func makeWebViewConfiguration() -> WKWebViewConfiguration {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.limitsNavigationsToAppBoundDomains = true
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.allowsAirPlayForMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.applicationNameForUserAgent = AppConfig.customUserAgentSuffix
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true

        let webpagePreferences = WKWebpagePreferences()
        webpagePreferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = webpagePreferences

        let userContentController = WKUserContentController()
        let bridgeScript = WKUserScript(
            source: WebBridgeMessage.injectedJavaScript,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        userContentController.addUserScript(bridgeScript)
        configuration.userContentController = userContentController

        return configuration
    }
}

enum WebBridgeMessage {
    static let print = "albashirPrint"
    static let download = "albashirDownload"

    static let injectedJavaScript = """
    (function() {
      // Bridge window.print() to native iOS AirPrint
      window.print = function() {
        if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.\(print)) {
          window.webkit.messageHandlers.\(print).postMessage({});
        }
      };

      // Bridge data: and blob: downloads (such as student QR login cards) to iOS Share Sheet
      function forwardDownload(href, filename) {
        if (!window.webkit || !window.webkit.messageHandlers || !window.webkit.messageHandlers.\(download)) {
          return false;
        }
        if (typeof href === 'string' && href.indexOf('data:') === 0) {
          window.webkit.messageHandlers.\(download).postMessage({
            dataUrl: href,
            filename: filename || 'albashir-file.png'
          });
          return true;
        }
        if (typeof href === 'string' && href.indexOf('blob:') === 0) {
          fetch(href)
            .then(function(response) { return response.blob(); })
            .then(function(blob) {
              var reader = new FileReader();
              reader.onloadend = function() {
                if (typeof reader.result === 'string') {
                  window.webkit.messageHandlers.\(download).postMessage({
                    dataUrl: reader.result,
                    filename: filename || 'albashir-file'
                  });
                }
              };
              reader.readAsDataURL(blob);
            })
            .catch(function() {});
          return true;
        }
        return false;
      }

      var originalAnchorClick = HTMLAnchorElement.prototype.click;
      HTMLAnchorElement.prototype.click = function() {
        var href = this.getAttribute('href') || this.href || '';
        var downloadAttr = this.getAttribute('download');
        if (downloadAttr !== null && (href.indexOf('data:') === 0 || href.indexOf('blob:') === 0)) {
          if (forwardDownload(href, downloadAttr || 'albashir-file')) {
            return;
          }
        }
        return originalAnchorClick.apply(this, arguments);
      };

      document.addEventListener('click', function(event) {
        var element = event.target;
        while (element && element !== document) {
          if (element.tagName === 'A') {
            var href = element.getAttribute('href') || element.href || '';
            var downloadAttr = element.getAttribute('download');
            if (downloadAttr !== null && (href.indexOf('data:') === 0 || href.indexOf('blob:') === 0)) {
              if (forwardDownload(href, downloadAttr || 'albashir-file')) {
                event.preventDefault();
                return;
              }
            }
            break;
          }
          element = element.parentNode;
        }
      }, true);
    })();
    """
}

@MainActor
private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var delegate: WKScriptMessageHandler?

    init(delegate: WKScriptMessageHandler) {
        self.delegate = delegate
    }

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        delegate?.userContentController(userContentController, didReceive: message)
    }
}
