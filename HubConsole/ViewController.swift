import UIKit
import WebKit

class ViewController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private var webView: WKWebView!
    private let urlKey = "hubURL"

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default() // keep admin login session
        webView = WKWebView(frame: view.bounds, configuration: config)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        view.addSubview(webView)
        if let saved = UserDefaults.standard.string(forKey: urlKey), let url = URL(string: saved) {
            webView.load(URLRequest(url: url))
        }
        // Prompt in viewDidAppear: presenting in viewDidLoad fails (view not in window yet) -> white screen.
        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(showMenu))
        longPress.numberOfTouchesRequired = 2
        view.addGestureRecognizer(longPress)
    }

    private var prompted = false
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !prompted && UserDefaults.standard.string(forKey: urlKey) == nil {
            prompted = true
            promptForURL()
        }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        let alert = UIAlertController(title: "加载失败", message: error.localizedDescription, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "重试", style: .default) { _ in webView.reload() })
        alert.addAction(UIAlertAction(title: "更换链接", style: .default) { _ in self.promptForURL() })
        present(alert, animated: true)
    }

    private func promptForURL() {
        let alert = UIAlertController(title: "多 Muse 群聊", message: "粘贴群聊完整链接（只保存在本机）", preferredStyle: .alert)
        alert.addTextField { tf in
            tf.placeholder = "https://.../hub"
            tf.keyboardType = .URL
            tf.autocapitalizationType = .none
            tf.autocorrectionType = .no
        }
        alert.addAction(UIAlertAction(title: "打开", style: .default) { _ in
            let text = (alert.textFields?.first?.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard let url = URL(string: text), url.scheme == "https" else { self.promptForURL(); return }
            UserDefaults.standard.set(text, forKey: self.urlKey)
            self.webView.load(URLRequest(url: url))
        })
        present(alert, animated: true)
    }

    @objc private func showMenu() {
        let sheet = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "刷新", style: .default) { _ in self.webView.reload() })
        sheet.addAction(UIAlertAction(title: "更换群聊链接", style: .default) { _ in self.promptForURL() })
        sheet.addAction(UIAlertAction(title: "清除登录状态", style: .destructive) { _ in
            WKWebsiteDataStore.default().removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), modifiedSince: .distantPast) {
                self.webView.reload()
            }
        })
        sheet.addAction(UIAlertAction(title: "取消", style: .cancel))
        if let pop = sheet.popoverPresentationController { pop.sourceView = view; pop.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1) }
        present(sheet, animated: true)
    }

    // File/photo picker and JS alerts work through WKUIDelegate defaults on iOS 14+.
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default) { _ in completionHandler() })
        present(alert, animated: true)
    }
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "确定", style: .default) { _ in completionHandler(true) })
        present(alert, animated: true)
    }
}
