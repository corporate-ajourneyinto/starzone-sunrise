import Observation
import SwiftUI

// MARK: - Models

struct FestivalArticleBlock: Codable, Hashable, Identifiable {
    let kind: String // "heading" | "paragraph"
    let text: String

    var id: String { "\(kind)-\(text.prefix(40))" }
}

struct FestivalArticle: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let category: String
    let topic: String
    let lead: String
    let author: String
    let publishedDate: String
    let imageURL: String
    let thumbnailURL: String
    let articleURL: String
    let readingMinutes: Int
    let blocks: [FestivalArticleBlock]

    var webURL: URL? { URL(string: articleURL) }
    var heroImageURL: URL? { URL(string: imageURL) }
    var cardImageURL: URL? { URL(string: thumbnailURL.isEmpty ? imageURL : thumbnailURL) }
}

private struct FestivalFeedPayload: Codable {
    let source: String
    let fetchedAt: String
    let articles: [FestivalArticle]
}

private enum FestivalTopicFilter: String, CaseIterable, Identifiable {
    case alle = "Alle"
    case festivals = "Festivals"
    case konzerte = "Konzerte"
    case hitzone = "Hitzone"
    case gemerkt = "Gemerkt"

    var id: String { rawValue }
}

// MARK: - Content Loader

@Observable
final class FestivalEditorialStore {
    var articles: [FestivalArticle] = []
    var savedIds: Set<String> = []
    var fetchedAtLabel: String = "starzone.ch"
    var isRefreshing: Bool = false

    private let savedKey = "starzone_saved_festival_articles_v1"

    init() {
        loadSavedIds()
        loadBundledContent()
    }

    func toggleSaved(_ articleId: String) {
        if savedIds.contains(articleId) {
            savedIds.remove(articleId)
        } else {
            savedIds.insert(articleId)
        }
        UserDefaults.standard.set(Array(savedIds), forKey: savedKey)
    }

    func isSaved(_ articleId: String) -> Bool {
        savedIds.contains(articleId)
    }

    private func loadSavedIds() {
        if let arr = UserDefaults.standard.stringArray(forKey: savedKey) {
            savedIds = Set(arr)
        }
    }

    private func loadBundledContent() {
        guard let url = Bundle.main.url(forResource: "festivals_content", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let payload = try? JSONDecoder().decode(FestivalFeedPayload.self, from: data) else {
            return
        }
        articles = payload.articles
        fetchedAtLabel = "Stand: \(Self.formatISODate(payload.fetchedAt))"
    }

    @MainActor
    func refreshLive() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        guard let url = URL(string: "https://starzone.ch/de/page/themen?archive_tags=konzerte-festivals") else { return }
        var req = URLRequest(url: url, timeoutInterval: 15)
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")

        guard let (data, response) = try? await URLSession.shared.data(for: req),
              let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode),
              let html = String(data: data, encoding: .utf8) else {
            return
        }

        let liveCards = Self.parseLiveCards(from: html)
        guard !liveCards.isEmpty else { return }

        let existingById = Dictionary(uniqueKeysWithValues: articles.map { ($0.id, $0) })
        var merged: [FestivalArticle] = []
        var seen: Set<String> = []

        for card in liveCards {
            if let existing = existingById[card.id] {
                merged.append(existing)
            } else {
                merged.append(card)
            }
            seen.insert(card.id)
        }
        for existing in articles where !seen.contains(existing.id) {
            merged.append(existing)
        }
        articles = merged
        fetchedAtLabel = "Live aktualisiert"
    }

    private static func formatISODate(_ iso: String) -> String {
        let formatter = ISO8601DateFormatter()
        if let date = formatter.date(from: iso) {
            let df = DateFormatter()
            df.locale = Locale(identifier: "de_CH")
            df.dateFormat = "dd.MM.yyyy"
            return df.string(from: date)
        }
        return "Aktuell"
    }

    private static func parseLiveCards(from html: String) -> [FestivalArticle] {
        let marker = "starzone-card"
        let parts = html.components(separatedBy: marker)
        guard parts.count > 1 else { return [] }

        var results: [FestivalArticle] = []
        var seen: Set<String> = []

        for rawBlock in parts.dropFirst() {
            let block = rawBlock.components(separatedBy: "<div class=\"col-lg-4\">").first ?? rawBlock

            guard let urlString = firstCapture(#"data-url="(https?://[^"]+)""#, in: block),
                  !urlString.contains("/themen"),
                  let titleRaw = firstCapture(#"<h5[^>]*class="[^"]*card-title[^"]*"[^>]*>(.*?)</h5>"#, in: block) else {
                continue
            }

            let slug = URL(string: urlString)?.lastPathComponent ?? UUID().uuidString
            guard !seen.contains(slug) else { continue }
            seen.insert(slug)

            let title = cleanHTML(titleRaw)
            let imageURL = firstCapture(#"<img[^>]+src="([^"]+)""#, in: block) ?? ""
            let lead = cleanHTML(firstCapture(#"<div[^>]*class="[^"]*text-dark-neutral-125[^"]*"[^>]*>(.*?)</div>"#, in: block) ?? "")
            let topic = classifyTopic(title: title, lead: lead)

            results.append(
                FestivalArticle(
                    id: slug,
                    title: title,
                    category: "Konzerte & Festivals",
                    topic: topic,
                    lead: lead,
                    author: "starzone Redaktion",
                    publishedDate: "Aktuell",
                    imageURL: imageURL,
                    thumbnailURL: imageURL,
                    articleURL: urlString,
                    readingMinutes: 2,
                    blocks: lead.isEmpty ? [] : [FestivalArticleBlock(kind: "paragraph", text: lead)]
                )
            )
        }
        return results
    }

    private static func firstCapture(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else {
            return nil
        }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range),
              match.numberOfRanges > 1,
              let swiftRange = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return String(text[swiftRange])
    }

    private static func cleanHTML(_ raw: String) -> String {
        let stripped = raw.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        let decoded = stripped
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#039;", with: "'")
            .replacingOccurrences(of: "&nbsp;", with: " ")
        return decoded
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func classifyTopic(title: String, lead: String) -> String {
        let lower = "\(title) \(lead)".lowercased()
        if lower.contains("hitzone") { return "Hitzone" }
        let keywords = ["festival", "openair", "open air", "caribana", "gurten", "paléo", "montreux", "frauenfeld", "heiteren", "greenfield", "gampel", "st. gallen", "summerdays"]
        if keywords.contains(where: { lower.contains($0) }) { return "Festivals" }
        return "Konzerte"
    }
}

// MARK: - Main Festivals View

struct FestivalsView: View {
    @State private var editorialStore = FestivalEditorialStore()
    @State private var selectedFilter: FestivalTopicFilter = .alle
    @State private var searchText = ""
    @State private var selectedArticle: FestivalArticle?

    private var filteredArticles: [FestivalArticle] {
        editorialStore.articles.filter { article in
            switch selectedFilter {
            case .alle:
                break
            case .festivals:
                if article.topic != "Festivals" { return false }
            case .konzerte:
                if article.topic != "Konzerte" { return false }
            case .hitzone:
                if article.topic != "Hitzone" { return false }
            case .gemerkt:
                if !editorialStore.isSaved(article.id) { return false }
            }

            if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                let q = searchText.lowercased()
                return article.title.lowercased().contains(q)
                    || article.lead.lowercased().contains(q)
                    || article.author.lowercased().contains(q)
            }
            return true
        }
    }

    private var featuredArticle: FestivalArticle? {
        guard searchText.trimmingCharacters(in: .whitespaces).isEmpty, selectedFilter != .gemerkt else {
            return nil
        }
        if selectedFilter == .alle {
            return filteredArticles.first(where: { $0.topic == "Festivals" }) ?? filteredArticles.first
        }
        return filteredArticles.first
    }

    private var listArticles: [FestivalArticle] {
        guard let featured = featuredArticle else { return filteredArticles }
        return filteredArticles.filter { $0.id != featured.id }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    searchAndFilterSection

                    if let featured = featuredArticle {
                        featuredHeroCard(featured)
                    }

                    if filteredArticles.isEmpty {
                        emptyStateCard
                    } else {
                        LazyVStack(spacing: 14) {
                            ForEach(listArticles) { article in
                                articleFeedCard(article)
                            }
                        }
                    }

                    sourceFooterNote
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SunriseTheme.background)
            .refreshable {
                await editorialStore.refreshLive()
            }
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                StarzoneBrandHeader(sectionTitle: "Festivals") {
                    StarzoneHeaderIconButton(
                        systemImage: editorialStore.isRefreshing ? "arrow.triangle.2.circlepath" : "arrow.clockwise",
                        tint: SunriseTheme.ink,
                        accessibilityLabel: "Festival-News aktualisieren"
                    ) {
                        Task { await editorialStore.refreshLive() }
                    }
                }
            }
            .sheet(item: $selectedArticle) { article in
                FestivalArticleDetailView(
                    article: article,
                    isSaved: editorialStore.isSaved(article.id),
                    onToggleSave: { editorialStore.toggleSaved(article.id) }
                )
            }
        }
    }

    // MARK: - Search & Topic Filters

    private var searchAndFilterSection: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(SunriseTheme.subtle)
                TextField("Festivals, Acts oder Städte suchen…", text: $searchText)
                    .font(.subheadline)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(SunriseTheme.subtle)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(SunriseTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(SunriseTheme.border, lineWidth: 1)
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(FestivalTopicFilter.allCases) { filter in
                        let active = selectedFilter == filter
                        let count = countForFilter(filter)
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                selectedFilter = filter
                            }
                        } label: {
                            HStack(spacing: 5) {
                                if filter == .gemerkt {
                                    Image(systemName: active ? "bookmark.fill" : "bookmark")
                                        .font(.caption2)
                                }
                                Text(filter.rawValue)
                                    .font(.caption.weight(.bold))
                                Text("\(count)")
                                    .font(.caption2.weight(.semibold))
                                    .opacity(0.8)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .foregroundStyle(active ? .white : SunriseTheme.ink)
                            .background(active ? SunriseTheme.red : SunriseTheme.surface)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .stroke(active ? Color.clear : SunriseTheme.border, lineWidth: 1)
                            )
                        }
                    }
                }
            }
        }
    }

    private func countForFilter(_ filter: FestivalTopicFilter) -> Int {
        switch filter {
        case .alle: return editorialStore.articles.count
        case .festivals: return editorialStore.articles.filter { $0.topic == "Festivals" }.count
        case .konzerte: return editorialStore.articles.filter { $0.topic == "Konzerte" }.count
        case .hitzone: return editorialStore.articles.filter { $0.topic == "Hitzone" }.count
        case .gemerkt: return editorialStore.savedIds.count
        }
    }

    // MARK: - Featured Hero Card

    private func featuredHeroCard(_ article: FestivalArticle) -> some View {
        Button {
            selectedArticle = article
        } label: {
            ZStack(alignment: .bottomLeading) {
                articleAsyncImage(url: article.heroImageURL, height: 225)
                    .overlay(
                        LinearGradient(
                            colors: [.black.opacity(0.08), .black.opacity(0.35), .black.opacity(0.84)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        SunrisePillBadge(
                            text: "HIGHLIGHT · \(article.topic.uppercased())",
                            background: SunriseTheme.red,
                            foreground: .white
                        )
                        SunrisePillBadge(
                            text: "\(article.readingMinutes) Min.",
                            background: .white.opacity(0.92),
                            foreground: SunriseTheme.ink
                        )
                        Spacer()
                        Button {
                            editorialStore.toggleSaved(article.id)
                        } label: {
                            Image(systemName: editorialStore.isSaved(article.id) ? "bookmark.fill" : "bookmark")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(width: 34, height: 34)
                                .background(.black.opacity(0.42))
                                .clipShape(Circle())
                        }
                    }

                    Text(article.title)
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)

                    Text(article.lead)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)

                    HStack(spacing: 6) {
                        Text(article.publishedDate)
                        Text("·")
                        Text(article.author)
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.78))
                }
                .padding(16)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(color: SunriseTheme.ink.opacity(0.16), radius: 10, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Feed Card

    private func articleFeedCard(_ article: FestivalArticle) -> some View {
        Button {
            selectedArticle = article
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    articleAsyncImage(url: article.cardImageURL, height: 165)

                    Button {
                        editorialStore.toggleSaved(article.id)
                    } label: {
                        Image(systemName: editorialStore.isSaved(article.id) ? "bookmark.fill" : "bookmark")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(editorialStore.isSaved(article.id) ? SunriseTheme.red : SunriseTheme.ink)
                            .frame(width: 32, height: 32)
                            .background(.white.opacity(0.92))
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
                    }
                    .padding(10)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        SunrisePillBadge(
                            text: article.topic,
                            background: topicColor(article.topic).opacity(0.13),
                            foreground: topicColor(article.topic)
                        )
                        Text(article.publishedDate)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(SunriseTheme.subtle)
                        Spacer()
                        Label("\(article.readingMinutes) Min.", systemImage: "clock")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(SunriseTheme.subtle)
                    }

                    Text(article.title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(SunriseTheme.ink)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)

                    if !article.lead.isEmpty {
                        Text(article.lead)
                            .font(.caption)
                            .foregroundStyle(SunriseTheme.muted)
                            .multilineTextAlignment(.leading)
                            .lineLimit(3)
                    }

                    HStack {
                        Text(article.author)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(SunriseTheme.subtle)
                        Spacer()
                        HStack(spacing: 3) {
                            Text("Artikel lesen")
                            Image(systemName: "chevron.right")
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(SunriseTheme.red)
                    }
                    .padding(.top, 2)
                }
                .padding(14)
            }
            .background(SunriseTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(SunriseTheme.border, lineWidth: 1)
            )
            .shadow(color: SunriseTheme.ink.opacity(0.08), radius: 8, x: 0, y: 3)
        }
        .buttonStyle(.plain)
    }

    private var emptyStateCard: some View {
        VStack(spacing: 10) {
            Image(systemName: selectedFilter == .gemerkt ? "bookmark.slash" : "music.mic")
                .font(.largeTitle)
                .foregroundStyle(SunriseTheme.subtle)
            Text(selectedFilter == .gemerkt ? "Noch keine Artikel gemerkt" : "Keine Treffer gefunden")
                .font(.headline.weight(.bold))
                .foregroundStyle(SunriseTheme.ink)
            Text(
                selectedFilter == .gemerkt
                    ? "Tippe auf das Lesezeichen-Symbol, um Festival-News für später zu speichern."
                    : "Passe deinen Suchbegriff oder den Themen-Filter an."
            )
            .font(.caption)
            .foregroundStyle(SunriseTheme.muted)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .sunriseCard()
    }

    private var sourceFooterNote: some View {
        HStack {
            Text("Inhalte: starzone.ch · Konzerte & Festivals")
            Spacer()
            Text(editorialStore.fetchedAtLabel)
        }
        .font(.caption2)
        .foregroundStyle(SunriseTheme.subtle)
        .padding(.horizontal, 4)
        .padding(.bottom, 8)
    }

    private func articleAsyncImage(url: URL?, height: CGFloat) -> some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
            case .failure:
                Image("festival_mainstage")
                    .resizable()
                    .scaledToFill()
            case .empty:
                ZStack {
                    SunriseTheme.border.opacity(0.5)
                    ProgressView()
                        .tint(SunriseTheme.red)
                }
            @unknown default:
                Image("festival_mainstage")
                    .resizable()
                    .scaledToFill()
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
    }

    private func topicColor(_ topic: String) -> Color {
        switch topic {
        case "Festivals": return SunriseTheme.red
        case "Hitzone": return SunriseTheme.orange
        default: return SunriseTheme.teal
        }
    }
}

// MARK: - Native Article Detail Sheet

private struct FestivalArticleDetailView: View {
    @Environment(\.dismiss) private var dismiss

    let article: FestivalArticle
    let isSaved: Bool
    let onToggleSave: () -> Void

    @State private var showSafari = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    AsyncImage(url: article.heroImageURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        case .failure:
                            Image("festival_mainstage")
                                .resizable()
                                .scaledToFill()
                        default:
                            ZStack {
                                SunriseTheme.border.opacity(0.5)
                                ProgressView()
                                    .tint(SunriseTheme.red)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 230)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            SunrisePillBadge(text: article.topic)
                            SunrisePillBadge(
                                text: "\(article.readingMinutes) Min. Lesezeit",
                                background: SunriseTheme.background,
                                foreground: SunriseTheme.muted
                            )
                            Spacer()
                            Text(article.publishedDate)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(SunriseTheme.subtle)
                        }

                        Text(article.title)
                            .font(.title2.weight(.heavy))
                            .foregroundStyle(SunriseTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 6) {
                            Image(systemName: "person.circle.fill")
                                .foregroundStyle(SunriseTheme.red)
                            Text("Von \(article.author)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(SunriseTheme.muted)
                        }

                        if !article.lead.isEmpty {
                            HStack(alignment: .top, spacing: 12) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(SunriseTheme.red)
                                    .frame(width: 4)
                                Text(article.lead)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(SunriseTheme.ink)
                                    .lineSpacing(3)
                            }
                            .padding(14)
                            .background(SunriseTheme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(SunriseTheme.border, lineWidth: 1)
                            )
                        }

                        VStack(alignment: .leading, spacing: 14) {
                            ForEach(Array(article.blocks.enumerated()), id: \.offset) { _, block in
                                if block.kind == "heading" {
                                    Text(block.text)
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(SunriseTheme.ink)
                                        .padding(.top, 6)
                                } else {
                                    Text(block.text)
                                        .font(.body)
                                        .foregroundStyle(SunriseTheme.ink.opacity(0.92))
                                        .lineSpacing(4)
                                }
                            }
                        }
                        .padding(.top, 4)

                        if let url = article.webURL {
                            VStack(spacing: 10) {
                                Button {
                                    showSafari = true
                                } label: {
                                    Label("Originalartikel auf starzone.ch öffnen", systemImage: "safari.fill")
                                        .font(.subheadline.weight(.bold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .foregroundStyle(.white)
                                        .background(SunriseTheme.red)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }

                                ShareLink(item: url, subject: Text(article.title)) {
                                    Label("Artikel teilen", systemImage: "square.and.arrow.up")
                                        .font(.subheadline.weight(.semibold))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .foregroundStyle(SunriseTheme.ink)
                                        .background(SunriseTheme.surface)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                                .stroke(SunriseTheme.borderStrong, lineWidth: 1)
                                        )
                                }
                            }
                            .padding(.top, 12)
                        }
                    }
                }
                .padding(16)
            }
            .background(SunriseTheme.background)
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                StarzoneBrandHeader {
                    StarzoneHeaderIconButton(
                        systemImage: isSaved ? "bookmark.fill" : "bookmark",
                        tint: isSaved ? SunriseTheme.red : SunriseTheme.ink,
                        accessibilityLabel: isSaved ? "Aus Merkliste entfernen" : "Artikel merken"
                    ) {
                        onToggleSave()
                    }
                    StarzoneHeaderIconButton(
                        systemImage: "xmark",
                        tint: SunriseTheme.ink,
                        accessibilityLabel: "Schließen"
                    ) {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showSafari) {
                if let url = article.webURL {
                    SafariSheetView(url: url)
                        .ignoresSafeArea()
                }
            }
        }
    }
}
