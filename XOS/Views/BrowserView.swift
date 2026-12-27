import SwiftUI
import WebKit

/// Application Navigateur web intégré de XOS
/// - Vrai WKWebView avec barre d'adresse / recherche, progression, retour/avant, rechargement
/// - Favoris enregistrés localement dans UserDefaults
/// - Style 1 (verre fumé asymétrique)
struct BrowserView: View {
    @EnvironmentObject var s: XOSState
    @StateObject private var model = XOSBrowserModel()

    @State private var addressText = ""
    @State private var showBookmarks = false
    @FocusState private var isEditingAddress: Bool

    var body: some View {
        browserContent
            .overlay(alignment: .top) { networkStatusPill }
    }

    /// Indicateur simulé : VPN et partage de connexion actifs (sans vrai effet réseau)
    @ViewBuilder
    private var networkStatusPill: some View {
        if s.vpnOn || s.hotspotOn {
            HStack(spacing: 6) {
                if s.vpnOn {
                    Label(s.t("VPN actif", "VPN on"), systemImage: "network.badge.shield.half.filled")
                }
                if s.vpnOn && s.hotspotOn {
                    Text("·")
                }
                if s.hotspotOn {
                    Label(s.t("Partage actif", "Hotspot on"), systemImage: "personalhotspot")
                }
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(s.accentColor.opacity(0.9), in: Capsule())
            .padding(.top, 8)
            .allowsHitTesting(false)
            .transition(.opacity)
        }
    }

    private var browserContent: some View {
        VStack(spacing: 0) {
            topBar

            if model.isLoading && model.hasLoadedPage {
                GeometryReader { geo in
                    Rectangle()
                        .fill(s.accentColor)
                        .frame(width: max(8, geo.size.width * model.progress), height: 2.5)
                        .animation(.easeOut(duration: 0.2), value: model.progress)
                }
                .frame(height: 2.5)
            }

            ZStack {
                if !s.hasInternetConnection {
                    offlineView
                } else if model.hasLoadedPage {
                    XOSWebView(model: model)
                        .ignoresSafeArea(edges: [])
                } else {
                    startPage
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            bottomToolbar
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: model.currentURLString) { newURL in
            if !isEditingAddress && !newURL.isEmpty {
                addressText = newURL
            }
        }
        .xosModal(isPresented: $showBookmarks, title: s.t("Favoris", "Bookmarks")) {
            bookmarksSheet
        }
    }

    private var offlineView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "wifi.slash")
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(s.accentColor)
            Text(s.t("Aucune connexion Internet", "No Internet Connection"))
                .font(.title3.weight(.semibold))
            Text(s.t(
                "Connecte-toi à un réseau Wi-Fi ou active les données cellulaires dans Réglages pour accéder au navigateur.",
                "Connect to a Wi-Fi network or turn on cellular data in Settings to use the browser."
            ))
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 28)

            Button {
                s.openApp("settings")
            } label: {
                Text(s.t("Ouvrir les Réglages Wi-Fi", "Open Wi-Fi Settings"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22)
                    .frame(height: 44)
                    .background(s.accentColor, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 6)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: model.currentURLString.hasPrefix("https://") ? "lock.fill" : "magnifyingglass")
                    .font(.caption2)
                    .foregroundStyle(model.currentURLString.hasPrefix("https://") ? s.accentColor : .secondary)

                XOSTextField(id: "browser_url", placeholder: s.t("Rechercher ou saisir une adresse", "Search or enter URL"), text: $addressText)
                    .focused($isEditingAddress)
                    .onSubmit {
                        submitAddress(addressText)
                    }

                if !addressText.isEmpty && isEditingAddress {
                    Button {
                        addressText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                            .opacity(0.5)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 14, sharp: 4, glowIntensity: 0.55)

            Button {
                if model.isLoading {
                    model.stop()
                } else if model.hasLoadedPage {
                    model.reload()
                } else {
                    submitAddress(addressText)
                }
            } label: {
                Image(systemName: model.isLoading ? "xmark" : "arrow.clockwise")
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 34, height: 36)
            }
            .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 12, sharp: 4))
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }

    private var startPage: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 10) {
                    Image(systemName: "safari.fill")
                        .font(.system(size: 46, weight: .ultraLight))
                        .foregroundStyle(s.accentColor)
                    Text(s.t("Navigateur XOS", "XOS Browser"))
                        .font(.title3.weight(.semibold))
                    Text(s.t("Tape une adresse web ou une recherche en haut.", "Enter a website URL or search above."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 26)
                .padding(.bottom, 8)

                // Raccourcis rapides
                VStack(alignment: .leading, spacing: 12) {
                    Text(s.t("Accès rapide", "Quick access"))
                        .font(.caption.weight(.semibold))
                        .textCase(.uppercase)
                        .tracking(1)
                        .opacity(0.6)

                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        quickLink(title: "Wikipedia", url: "https://fr.wikipedia.org", icon: "book.fill")
                        quickLink(title: "DuckDuckGo", url: "https://duckduckgo.com", icon: "magnifyingglass")
                        quickLink(title: "Google", url: "https://www.google.com", icon: "globe")
                        quickLink(title: "GitHub", url: "https://github.com", icon: "chevron.left.forwardslash.chevron.right")
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 26, sharp: 6, glowIntensity: 0.85)

                // Favoris enregistrés
                if !s.browserBookmarks.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(s.t("Favoris", "Bookmarks"))
                            .font(.caption.weight(.semibold))
                            .textCase(.uppercase)
                            .tracking(1)
                            .opacity(0.6)

                        ForEach(s.browserBookmarks) { bm in
                            Button {
                                openURLString(bm.urlString)
                            } label: {
                                HStack {
                                    Image(systemName: "bookmark.fill")
                                        .font(.caption)
                                        .foregroundStyle(s.accentColor)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(bm.title)
                                            .font(.subheadline.weight(.medium))
                                            .lineLimit(1)
                                        Text(bm.urlString)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 6)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 26, sharp: 6, glowIntensity: 0.75)
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
    }

    private func quickLink(title: String, url: String, icon: String) -> some View {
        Button {
            openURLString(url)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(s.accentColor)
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
        }
        .buttonStyle(XOSSmokedButtonStyle(isDark: s.isDark, accent: s.accentColor, corner: 16, sharp: 4))
    }

    private var bottomToolbar: some View {
        HStack(spacing: 0) {
            toolbarIcon("chevron.left", disabled: !model.canGoBack) {
                model.goBack()
            }
            Spacer()
            toolbarIcon("chevron.right", disabled: !model.canGoForward) {
                model.goForward()
            }
            Spacer()
            toolbarIcon(
                s.isBookmarked(model.currentURLString) ? "star.fill" : "star",
                disabled: !model.hasLoadedPage || model.currentURLString.isEmpty,
                tint: s.isBookmarked(model.currentURLString) ? s.accentColor : nil
            ) {
                s.toggleBookmark(title: model.pageTitle, urlString: model.currentURLString)
            }
            Spacer()
            toolbarIcon("book", disabled: false) {
                showBookmarks = true
            }
            Spacer()
            toolbarIcon("house", disabled: !model.hasLoadedPage) {
                model.resetToHome()
                addressText = ""
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 10)
        .padding(.trailing, 34) // Laisse de l'espace au Coin X
        .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 24, sharp: 4, glowIntensity: 0.65)
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private func toolbarIcon(_ symbol: String, disabled: Bool, tint: Color? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(disabled ? Color.secondary.opacity(0.35) : (tint ?? .primary))
                .frame(width: 40, height: 34)
        }
        .buttonStyle(.plain)
        .disabled(disabled)
    }

    private var bookmarksSheet: some View {
        Group {
                if s.browserBookmarks.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "star")
                            .font(.system(size: 38, weight: .ultraLight))
                            .opacity(0.45)
                        Text(s.t("Aucun favori enregistré", "No saved bookmarks"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(s.browserBookmarks) { bm in
                                HStack(spacing: 10) {
                                    Button {
                                        showBookmarks = false
                                        openURLString(bm.urlString)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(bm.title)
                                                .font(.subheadline.weight(.semibold))
                                                .lineLimit(1)
                                            Text(bm.urlString)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .buttonStyle(.plain)

                                    Button {
                                        s.removeBookmark(bm.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                            .foregroundStyle(.red)
                                            .frame(width: 34, height: 34)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(14)
                                .xosCard(isDark: s.isDark, accent: s.accentColor, corner: 18, sharp: 4, glowIntensity: 0.6)
                            }
                        }
                        .padding(18)
                    }
                }
            }
        .frame(minHeight: 180)
    }

    private func submitAddress(_ input: String) {
        isEditingAddress = false
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let finalURL: String
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            finalURL = trimmed
        } else if !trimmed.contains(" ") && trimmed.contains(".") {
            finalURL = "https://" + trimmed
        } else {
            let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? trimmed
            finalURL = "https://duckduckgo.com/?q=\(encoded)"
        }
        openURLString(finalURL)
    }

    private func openURLString(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        addressText = urlString
        model.load(url)
    }
}

// MARK: - Contrôleur WKWebView
final class XOSBrowserModel: ObservableObject {
    @Published var hasLoadedPage = false
    @Published var isLoading = false
    @Published var progress: Double = 0
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var currentURLString = ""
    @Published var pageTitle = ""

    fileprivate weak var webView: WKWebView?
    private var pendingURL: URL?

    func load(_ url: URL) {
        hasLoadedPage = true
        currentURLString = url.absoluteString
        if let wv = webView {
            wv.load(URLRequest(url: url))
        } else {
            pendingURL = url
        }
    }

    func consumePendingURL(into wv: WKWebView) {
        webView = wv
        if let url = pendingURL {
            pendingURL = nil
            wv.load(URLRequest(url: url))
        }
    }

    func reload() { webView?.reload() }
    func stop() { webView?.stopLoading() }
    func goBack() { webView?.goBack() }
    func goForward() { webView?.goForward() }

    func resetToHome() {
        webView?.stopLoading()
        hasLoadedPage = false
        isLoading = false
        progress = 0
        canGoBack = false
        canGoForward = false
        currentURLString = ""
        pageTitle = ""
    }
}

private struct XOSWebView: UIViewRepresentable {
    @ObservedObject var model: XOSBrowserModel

    func makeCoordinator() -> Coordinator {
        Coordinator(model: model)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        let wv = WKWebView(frame: .zero, configuration: config)
        wv.navigationDelegate = context.coordinator
        wv.allowsBackForwardNavigationGestures = true
        context.coordinator.observe(wv)
        model.consumePendingURL(into: wv)
        return wv
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        model.webView = uiView
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        let model: XOSBrowserModel
        private var progressObs: NSKeyValueObservation?
        private var titleObs: NSKeyValueObservation?
        private var urlObs: NSKeyValueObservation?

        init(model: XOSBrowserModel) {
            self.model = model
        }

        func observe(_ wv: WKWebView) {
            progressObs = wv.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
                DispatchQueue.main.async {
                    self?.model.progress = webView.estimatedProgress
                }
            }
            titleObs = wv.observe(\.title, options: [.new]) { [weak self] webView, _ in
                DispatchQueue.main.async {
                    self?.model.pageTitle = webView.title ?? ""
                }
            }
            urlObs = wv.observe(\.url, options: [.new]) { [weak self] webView, _ in
                DispatchQueue.main.async {
                    if let abs = webView.url?.absoluteString {
                        self?.model.currentURLString = abs
                    }
                    self?.model.canGoBack = webView.canGoBack
                    self?.model.canGoForward = webView.canGoForward
                }
            }
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.model.isLoading = true
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            DispatchQueue.main.async {
                self.model.isLoading = false
                self.model.canGoBack = webView.canGoBack
                self.model.canGoForward = webView.canGoForward
                if let abs = webView.url?.absoluteString {
                    self.model.currentURLString = abs
                }
                self.model.pageTitle = webView.title ?? ""
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.model.isLoading = false
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            DispatchQueue.main.async {
                self.model.isLoading = false
            }
        }
    }
}
