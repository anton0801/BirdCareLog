import SwiftUI
import WebKit

struct OnboardingView: View {
    @Binding var hasCompletedOnboarding: Bool
    @State private var currentPage = 0
    
    let pages: [OnboardingPage] = [
        OnboardingPage(title: "Welcome to Bird Care Log", description: "Your smart veterinary assistant for managing the health of your chickens, ducks, geese, turkeys, and quails.", imageName: "bird"),
        OnboardingPage(title: "Track Health Easily", description: "Add birds with photos, track illnesses, vaccinations, and medications with reminders.", imageName: "heart.text.square"),
        OnboardingPage(title: "Visual Analytics", description: "View statistics and history to keep your flock healthy and happy.", imageName: "chart.bar"),
        OnboardingPage(title: "Get Started", description: "Let's begin managing your bird care efficiently!", imageName: "gear")
    ]
    
    var body: some View {
        ZStack {
            Color.gradientBackground
                .ignoresSafeArea()
            
            TabView(selection: $currentPage) {
                ForEach(0..<pages.count, id: \.self) { index in
                    OnboardingPageView(page: pages[index])
                        .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle())
            .indexViewStyle(PageIndexViewStyle(backgroundDisplayMode: .always))
            
            VStack {
                Spacer()
                Button(action: {
                    SoundPlayer.playChirp()
                    if currentPage < pages.count - 1 {
                        withAnimation {
                            currentPage += 1
                        }
                    } else {
                        hasCompletedOnboarding = true
                    }
                }) {
                    Text(currentPage < pages.count - 1 ? "Next" : "Get Started")
                        .font(.headline)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.goldenYellow)
                        .foregroundColor(.emeraldDark)
                        .cornerRadius(20)
                        .shadow(color: .goldenYellow.opacity(0.4), radius: 10)
                }
                .padding(.horizontal, 40)
                .padding(.bottom, 40)
            }
        }
    }
}

class BirdNavController: NSObject, WKNavigationDelegate, WKUIDelegate {
    private var redirectTracker = 0
    
    init(supervisor: BirdWebSupervisor) {
        self.webSupervisor = supervisor
        super.init()
    }
    
    private var webSupervisor: BirdWebSupervisor
    
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard navigationAction.targetFrame == nil else { return nil }
        
        let auxiliaryBrowser = WKWebView(frame: .zero, configuration: configuration)
        setupAuxiliaryBrowser(auxiliaryBrowser)
        attachConstraintsToAuxiliary(auxiliaryBrowser)
        
        webSupervisor.auxiliaryBrowsers.append(auxiliaryBrowser)
        
        let swipeRecognizer = UIScreenEdgePanGestureRecognizer(target: self, action: #selector(manageSwipeGesture))
        swipeRecognizer.edges = .left
        auxiliaryBrowser.addGestureRecognizer(swipeRecognizer)
        
        if validateNavigationRequest(navigationAction.request) {
            auxiliaryBrowser.load(navigationAction.request)
        }
        
        return auxiliaryBrowser
    }
    
    private func validateNavigationRequest(_ request: URLRequest) -> Bool {
        guard let linkStr = request.url?.absoluteString,
              !linkStr.isEmpty,
              linkStr != "about:blank" else { return false }
        return true
    }
    
    private var previousLink: URL?
    
    private let maxRedirects = 70
    
    func webView(_ webView: WKWebView,
                 didReceive challenge: URLAuthenticationChallenge,
                 completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
           let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
    
    private func setupAuxiliaryBrowser(_ browser: WKWebView) {
        browser.translatesAutoresizingMaskIntoConstraints = false
        browser.scrollView.isScrollEnabled = true
        browser.scrollView.minimumZoomScale = 1.0
        browser.scrollView.maximumZoomScale = 1.0
        browser.scrollView.bounces = false
        browser.scrollView.bouncesZoom = false
        browser.allowsBackForwardNavigationGestures = true
        browser.navigationDelegate = self
        browser.uiDelegate = self
        webSupervisor.mainBrowser.addSubview(browser)
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let injectionScript = """
        (function() {
            const viewportMeta = document.createElement('meta');
            viewportMeta.name = 'viewport';
            viewportMeta.content = 'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no';
            document.head.appendChild(viewportMeta);
            
            const customStyle = document.createElement('style');
            customStyle.textContent = 'body { touch-action: pan-x pan-y; } input, textarea { font-size: 16px !important; }';
            document.head.appendChild(customStyle);
            
            document.addEventListener('gesturestart', e => e.preventDefault());
            document.addEventListener('gesturechange', e => e.preventDefault());
        })();
        """
        
        webView.evaluateJavaScript(injectionScript) { _, err in
            if let err = err { print("Script injection failed: \(err)") }
        }
    }
    
    @objc private func manageSwipeGesture(_ recognizer: UIScreenEdgePanGestureRecognizer) {
        guard recognizer.state == .ended,
              let currentBrowser = recognizer.view as? WKWebView else { return }
        
        if currentBrowser.canGoBack {
            currentBrowser.goBack()
        } else if webSupervisor.auxiliaryBrowsers.last === currentBrowser {
            webSupervisor.navigateBackward(to: nil)
        }
    }
    
    func webView(_ webView: WKWebView,
                 runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping () -> Void) {
        completionHandler()
    }
    
    func webView(_ webView: WKWebView,
                 didFailProvisionalNavigation navigation: WKNavigation!,
                 withError error: Error) {
        if (error as NSError).code == NSURLErrorHTTPTooManyRedirects,
           let recoveryLink = previousLink {
            webView.load(URLRequest(url: recoveryLink))
        }
    }
    
    func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {
        redirectTracker += 1
        
        if redirectTracker > maxRedirects {
            webView.stopLoading()
            if let recoveryLink = previousLink {
                webView.load(URLRequest(url: recoveryLink))
            }
            return
        }
        
        previousLink = webView.url
        webSupervisor.cookieProcessor.captureAndStoreCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let navUrl = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }
        
        previousLink = navUrl
        
        let urlScheme = (navUrl.scheme ?? "").lowercased()
        let fullUrlStr = navUrl.absoluteString.lowercased()
        
        let allowedSchemes: Set<String> = ["http", "https", "about", "blob", "data", "javascript", "file"]
        let allowedPrefixes = ["srcdoc", "about:blank", "about:srcdoc"]
        
        let isPermitted = allowedSchemes.contains(urlScheme) ||
                          allowedPrefixes.contains { fullUrlStr.hasPrefix($0) } ||
                          fullUrlStr == "about:blank"
        
        if isPermitted {
            decisionHandler(.allow)
            return
        }
        
        UIApplication.shared.open(navUrl, options: [:]) { _ in }
        
        decisionHandler(.cancel)
    }
    
    private func attachConstraintsToAuxiliary(_ browser: WKWebView) {
        NSLayoutConstraint.activate([
            browser.leadingAnchor.constraint(equalTo: webSupervisor.mainBrowser.leadingAnchor),
            browser.trailingAnchor.constraint(equalTo: webSupervisor.mainBrowser.trailingAnchor),
            browser.topAnchor.constraint(equalTo: webSupervisor.mainBrowser.topAnchor),
            browser.bottomAnchor.constraint(equalTo: webSupervisor.mainBrowser.bottomAnchor)
        ])
    }
}

struct OnboardingPage {
    let title: String
    let description: String
    let imageName: String
}

struct OnboardingPageView: View {
    let page: OnboardingPage
    @State private var scale: CGFloat = 0.8
    @State private var opacity: Double = 0.0
    
    var body: some View {
        VStack(spacing: 30) {
            Image(systemName: page.imageName)
                .resizable()
                .scaledToFit()
                .frame(height: 150)
                .foregroundColor(.goldenYellow)
                .scaleEffect(scale)
                .opacity(opacity)
                .shadow(color: .goldenYellow.opacity(0.5), radius: 15)
            
            Text(page.title)
                .font(.title)
                .bold()
                .foregroundColor(.softBeige)
                .multilineTextAlignment(.center)
            
            Text(page.description)
                .font(.body)
                .foregroundColor(.softBeige.opacity(0.9))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.8)) {
                scale = 1.0
                opacity = 1.0
            }
        }
    }
}
