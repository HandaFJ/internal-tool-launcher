import SwiftUI
import WebKit
import UniformTypeIdentifiers

// MARK: - モデル定義
struct WebTool: Identifiable, Codable, Hashable, Transferable {
    let id: UUID
    var title: String
    var urlString: String
    var iconName: String

    init(id: UUID = UUID(), title: String, urlString: String, iconName: String = "globe") {
        self.id = id
        self.title = title
        self.urlString = urlString
        self.iconName = iconName
    }

    var validURL: URL? {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            return URL(string: trimmed)
        }
        return URL(string: "https://\(trimmed)")
    }

    static var transferRepresentation: some TransferRepresentation {
        CodableRepresentation(contentType: .data)
    }
}

struct WebToolJSONItem: Codable {
    let title: String
    let urlString: String
    let iconName: String?
}

// MARK: - ランチャー画面
struct ContentView: View {
    @AppStorage("saved_web_tools") private var savedToolsData: Data = Data()
    @State private var tools: [WebTool] = []
    @State private var selectedTool: WebTool?
    @State private var draggingTool: WebTool?
    @State private var showingAddSheet = false
    @State private var showingImportSheet = false

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                if tools.isEmpty {
                    ContentUnavailableView(
                        "ツールが未登録です",
                        systemImage: "square.grid.2x2",
                        description: Text("右上の「＋」から追加するか、JSONから読み込んでください。")
                    )
                    .padding(.top, 60)
                } else {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(tools) { tool in
                            toolCard(for: tool)
                                .opacity(draggingTool?.id == tool.id ? 0.35 : 1.0)
                                .draggable(tool) {
                                    draggingTool = tool
                                    return toolCardPreview(for: tool)
                                }
                                .dropDestination(for: WebTool.self) { droppedItems, _ in
                                    guard let dropped = droppedItems.first else { return false }
                                    moveTool(from: dropped, to: tool)
                                    draggingTool = nil
                                    return true
                                } isTargeted: { isTargeted in
                                    if isTargeted, let currentDragging = draggingTool, currentDragging.id != tool.id {
                                        withAnimation(.snappy(duration: 0.2)) {
                                            moveTool(from: currentDragging, to: tool)
                                        }
                                    }
                                }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("社内ツールランチャー")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingImportSheet = true
                    } label: {
                        Label("JSON読込", systemImage: "doc.text.fill")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddToolSheet { newTool in
                    tools.append(newTool)
                    saveTools()
                }
            }
            .sheet(isPresented: $showingImportSheet) {
                ImportJSONSheet(currentTools: tools) { importedTools, replaceExisting in
                    if replaceExisting {
                        tools = importedTools
                    } else {
                        tools.append(contentsOf: importedTools)
                    }
                    saveTools()
                }
            }
            .sheet(item: $selectedTool) { tool in
                if let url = tool.validURL {
                    WebToolBrowserView(title: tool.title, url: url)
                } else {
                    InvalidURLView(urlString: tool.urlString)
                }
            }
            .onAppear {
                loadInitialToolsIfNeeded()
            }
        }
    }

    @ViewBuilder
    private func toolCard(for tool: WebTool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: tool.iconName)
                    .font(.title2)
                    .foregroundStyle(.tint)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(tool.title)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Text(tool.urlString)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .topLeading)
        .background(Color(uiColor: .secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .contentShape(RoundedRectangle(cornerRadius: 14))
        .onTapGesture {
            selectedTool = tool
        }
        .contextMenu {
            Button(role: .destructive) {
                removeTool(tool)
            } label: {
                Label("削除", systemImage: "trash")
            }
        }
    }

    @ViewBuilder
    private func toolCardPreview(for tool: WebTool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: tool.iconName)
                .font(.title2)
                .foregroundStyle(.tint)
            Text(tool.title)
                .font(.headline)
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .padding(14)
        .frame(width: 160, height: 96, alignment: .topLeading)
        .background(Color(uiColor: .secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func moveTool(from source: WebTool, to target: WebTool) {
        guard source.id != target.id,
              let sourceIndex = tools.firstIndex(where: { $0.id == source.id }),
              let targetIndex = tools.firstIndex(where: { $0.id == target.id }) else {
            return
        }
        let destinationIndex = targetIndex > sourceIndex ? targetIndex + 1 : targetIndex
        tools.move(fromOffsets: IndexSet(integer: sourceIndex), toOffset: destinationIndex)
        saveTools()
    }

    private func loadInitialToolsIfNeeded() {
        if let decoded = try? JSONDecoder().decode([WebTool].self, from: savedToolsData), !decoded.isEmpty {
            tools = decoded
        } else if tools.isEmpty {
            tools = [
                WebTool(title: "経費精算ツール", urlString: "https://example.com/expense", iconName: "yensign.circle"),
                WebTool(title: "勤怠・申請ポータル", urlString: "https://example.com/attendance", iconName: "clock.badge.checkmark"),
                WebTool(title: "社内Wiki / 手順書", urlString: "https://example.com/wiki", iconName: "book.closed"),
                WebTool(title: "問い合わせ管理", urlString: "https://example.com/tickets", iconName: "tray.full")
            ]
            saveTools()
        }
    }

    private func removeTool(_ tool: WebTool) {
        tools.removeAll { $0.id == tool.id }
        saveTools()
    }

    private func saveTools() {
        if let encoded = try? JSONEncoder().encode(tools) {
            savedToolsData = encoded
        }
    }
}

// MARK: - JSON読み込みシート
struct ImportJSONSheet: View {
    @Environment(\.dismiss) private var dismiss
    let currentTools: [WebTool]
    let onImport: ([WebTool], Bool) -> Void

    @State private var remoteJSONURL = ""
    @State private var rawJSONText = """
    [
      {
        "title": "社内ポータル",
        "urlString": "https://example.com/portal",
        "iconName": "globe"
      },
      {
        "title": "日報フォーム",
        "urlString": "https://example.com/report",
        "iconName": "doc.text"
      }
    ]
    """
    @State private var replaceExisting = false
    @State private var isFetching = false
    @State private var statusMessage: String?
    @State private var isError = false

    var body: some View {
        NavigationStack {
            Form {
                Section("JSON URL から取得") {
                    TextField("https://.../tools.json", text: $remoteJSONURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    Button {
                        Task {
                            await fetchJSONFromURL()
                        }
                    } label: {
                        HStack {
                            if isFetching {
                                ProgressView()
                            }
                            Text(isFetching ? "取得中..." : "URLからJSONを読み込む")
                        }
                    }
                    .disabled(isFetching || remoteJSONURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                Section("JSON テキストを直接貼り付け") {
                    TextEditor(text: $rawJSONText)
                        .font(.system(.caption, design: .monospaced))
                        .frame(minHeight: 180)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("取り込み方法") {
                    Toggle("既存の一覧を置き換える", isOn: $replaceExisting)
                }

                if let statusMessage {
                    Section("結果") {
                        Text(statusMessage)
                            .font(.footnote)
                            .foregroundStyle(isError ? .red : .green)
                    }
                }
            }
            .navigationTitle("JSONから読み込み")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("反映") {
                        applyJSONText(rawJSONText)
                    }
                }
            }
        }
    }

    private func fetchJSONFromURL() async {
        let trimmed = remoteJSONURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed) else {
            statusMessage = "JSON URLの形式が正しくありません。"
            isError = true
            return
        }

        isFetching = true
        statusMessage = nil
        isError = false

        defer { isFetching = false }

        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                statusMessage = "HTTPエラーが発生しました（ステータス: \(http.statusCode)）。"
                isError = true
                return
            }
            guard let text = String(data: data, encoding: .utf8) else {
                statusMessage = "UTF-8テキストとして読み込めませんでした。"
                isError = true
                return
            }
            rawJSONText = text
            statusMessage = "JSONを取得しました。「反映」を押すと一覧に追加されます。"
            isError = false
        } catch {
            statusMessage = "取得に失敗しました: \(error.localizedDescription)"
            isError = true
        }
    }

    private func applyJSONText(_ text: String) {
        guard let data = text.data(using: .utf8) else {
            statusMessage = "文字列をUTF-8に変換できませんでした。"
            isError = true
            return
        }

        do {
            let rawItems: [WebToolJSONItem]
            if let arrayItems = try? JSONDecoder().decode([WebToolJSONItem].self, from: data) {
                rawItems = arrayItems
            } else {
                struct Wrapper: Codable { let tools: [WebToolJSONItem] }
                let wrapped = try JSONDecoder().decode(Wrapper.self, from: data)
                rawItems = wrapped.tools
            }

            let parsedTools = rawItems.compactMap { item -> WebTool? in
                let cleanTitle = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
                let cleanURL = item.urlString.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !cleanURL.isEmpty else { return nil }
                let icon = (item.iconName?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? "globe"
                return WebTool(
                    title: cleanTitle.isEmpty ? cleanURL : cleanTitle,
                    urlString: cleanURL,
                    iconName: icon
                )
            }

            guard !parsedTools.isEmpty else {
                statusMessage = "有効なツール項目（urlString）が見つかりませんでした。"
                isError = true
                return
            }

            onImport(parsedTools, replaceExisting)
            dismiss()
        } catch {
            statusMessage = "JSONの解析に失敗しました: \(error.localizedDescription)"
            isError = true
        }
    }
}

// MARK: - ツール追加シート
struct AddToolSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var urlString = ""
    @State private var iconName = "globe"

    private let iconCandidates = ["globe", "wrench.and.screwdriver", "doc.text", "chart.bar", "terminal", "link"]

    let onAdd: (WebTool) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("ツール情報") {
                    TextField("表示名（例: 備品申請フォーム）", text: $title)
                    TextField("URL（例: https://...）", text: $urlString)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("アイコン") {
                    Picker("アイコン", selection: $iconName) {
                        ForEach(iconCandidates, id: \.self) { icon in
                            Label(icon, systemImage: icon).tag(icon)
                        }
                    }
                }
            }
            .navigationTitle("ツールを追加")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("追加") {
                        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        let finalTitle = trimmedTitle.isEmpty ? urlString : trimmedTitle
                        onAdd(WebTool(title: finalTitle, urlString: urlString, iconName: iconName))
                        dismiss()
                    }
                    .disabled(urlString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

// MARK: - WebView画面
struct WebToolBrowserView: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let url: URL

    @State private var webView = WKWebView()
    @State private var canGoBack = false
    @State private var canGoForward = false
    @State private var isLoading = false
    @State private var estimatedProgress: Double = 0
    @State private var pageTitle: String = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if isLoading {
                    ProgressView(value: estimatedProgress)
                        .progressViewStyle(.linear)
                }

                WebViewContainer(
                    webView: webView,
                    url: url,
                    canGoBack: $canGoBack,
                    canGoForward: $canGoForward,
                    isLoading: $isLoading,
                    estimatedProgress: $estimatedProgress,
                    pageTitle: $pageTitle
                )
            }
            .navigationTitle(pageTitle.isEmpty ? title : pageTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("閉じる") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Button {
                            webView.reload()
                        } label: {
                            Image(systemName: "arrow.clockwise")
                        }

                        ShareLink(item: url) {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button {
                        webView.goBack()
                    } label: {
                        Image(systemName: "chevron.left")
                    }
                    .disabled(!canGoBack)

                    Button {
                        webView.goForward()
                    } label: {
                        Image(systemName: "chevron.right")
                    }
                    .disabled(!canGoForward)

                    Spacer()

                    Text(url.host() ?? url.absoluteString)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
    }
}

struct InvalidURLView: View {
    @Environment(\.dismiss) private var dismiss
    let urlString: String

    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "URLが不正です",
                systemImage: "exclamationmark.triangle",
                description: Text("「\(urlString)」を開けませんでした。URLを確認してください。")
            )
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }
}

// MARK: - WKWebView ラッパー（iOS）
struct WebViewContainer: UIViewRepresentable {
    let webView: WKWebView
    let url: URL
    @Binding var canGoBack: Bool
    @Binding var canGoForward: Bool
    @Binding var isLoading: Bool
    @Binding var estimatedProgress: Double
    @Binding var pageTitle: String

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeUIView(context: Context) -> WKWebView {
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        context.coordinator.observe(webView: webView)
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    class Coordinator: NSObject, WKNavigationDelegate {
        var parent: WebViewContainer
        private var observations: [NSKeyValueObservation] = []

        init(_ parent: WebViewContainer) {
            self.parent = parent
        }

        func observe(webView: WKWebView) {
            observations = [
                webView.observe(\.canGoBack, options: [.initial, .new]) { [weak self] wv, _ in
                    DispatchQueue.main.async { self?.parent.canGoBack = wv.canGoBack }
                },
                webView.observe(\.canGoForward, options: [.initial, .new]) { [weak self] wv, _ in
                    DispatchQueue.main.async { self?.parent.canGoForward = wv.canGoForward }
                },
                webView.observe(\.isLoading, options: [.initial, .new]) { [weak self] wv, _ in
                    DispatchQueue.main.async { self?.parent.isLoading = wv.isLoading }
                },
                webView.observe(\.estimatedProgress, options: [.initial, .new]) { [weak self] wv, _ in
                    DispatchQueue.main.async { self?.parent.estimatedProgress = wv.estimatedProgress }
                },
                webView.observe(\.title, options: [.initial, .new]) { [weak self] wv, _ in
                    DispatchQueue.main.async { self?.parent.pageTitle = wv.title ?? "" }
                }
            ]
        }
    }
}
