import Observation
import SwiftUI

// MARK: - Models

struct StarzoneEventItem: Codable, Identifiable, Hashable {
    let id: String
    let source: String
    let isHighlight: Bool
    let title: String
    let artist: String
    let venue: String
    let city: String
    let address: String
    let dateLabel: String
    let timeLabel: String
    let startIso: String
    let category: String
    let genre: String
    let badges: [String]
    let imageURL: String
    let ticketURL: String
    let minPrice: Double?
    let maxPrice: Double?
    let priceCategories: [String]
    let rating: Double?
    let ratingCount: Int
    let promoter: String
    let paragraphs: [String]

    var imageEndpoint: URL? { URL(string: imageURL) }
    var ticketEndpoint: URL? { URL(string: ticketURL) }

    var locationLine: String {
        [venue, city].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    var priceLabel: String {
        if let minPrice {
            return String(format: "ab CHF %.2f", minPrice)
        }
        return "starzone Vorteile"
    }

    var countdownText: String? {
        guard !startIso.isEmpty, let target = Self.parseISO(startIso) else { return nil }
        let diff = target.timeIntervalSinceNow
        if diff <= 0 { return "Läuft aktuell / Heute" }
        let totalMin = Int(diff / 60)
        let days = totalMin / 1440
        let hours = (totalMin % 1440) / 60
        let mins = totalMin % 60
        return String(format: "%dT : %02dStd : %02dMin", days, hours, mins)
    }

    private static func parseISO(_ iso: String) -> Date? {
        let f1 = ISO8601DateFormatter()
        f1.formatOptions = [.withInternetDateTime]
        if let d = f1.date(from: iso) { return d }
        let f2 = DateFormatter()
        f2.locale = Locale(identifier: "en_US_POSIX")
        f2.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return f2.date(from: iso)
    }
}

private struct EventsFeedPayload: Codable {
    let fabricFeedURL: String
    let starzoneEventsURL: String
    let fetchedAt: String
    let fabricCount: Int
    let totalCount: Int
    let events: [StarzoneEventItem]
}

private enum EventBenefitFilter: String, CaseIterable, Identifiable {
    case alle = "Alle Tickets"
    case fabric = "MS Fabric Feed"
    case discounted = "Discounted Tickets"
    case hospitality = "Hospitality Tickets"
    case priority = "Priority Tickets"
    case gemerkt = "Gemerkt"

    var id: String { rawValue }
}

// MARK: - Store (Bundled + Live MS Fabric EventData-Feed.json)

@Observable
final class EventsFeedStore {
    var events: [StarzoneEventItem] = []
    var savedIds: Set<String> = []
    var statusLabel: String = "MS Fabric + starzone.ch"
    var isRefreshing: Bool = false

    private let savedKey = "starzone_saved_events_v1"
    private let fabricFeedURL = "https://raw.githubusercontent.com/amaajourneyinto/dataexchange/main/msFabric/EventData-Feed.json"

    init() {
        loadSavedIds()
        loadBundledFeed()
    }

    func toggleSaved(_ id: String) {
        if savedIds.contains(id) {
            savedIds.remove(id)
        } else {
            savedIds.insert(id)
        }
        UserDefaults.standard.set(Array(savedIds), forKey: savedKey)
    }

    func isSaved(_ id: String) -> Bool {
        savedIds.contains(id)
    }

    private func loadSavedIds() {
        if let arr = UserDefaults.standard.stringArray(forKey: savedKey) {
            savedIds = Set(arr)
        }
    }

    private func loadBundledFeed() {
        guard let url = Bundle.main.url(forResource: "events_feed", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let payload = try? JSONDecoder().decode(EventsFeedPayload.self, from: data) else {
            return
        }
        events = payload.events
        statusLabel = "MS Fabric (\(payload.fabricCount)) · \(payload.totalCount) Events"
    }

    @MainActor
    func refreshFromFabric() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        guard let url = URL(string: fabricFeedURL) else { return }
        var req = URLRequest(url: url, timeoutInterval: 15)
        req.cachePolicy = .reloadIgnoringLocalCacheData

        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              let http = resp as? HTTPURLResponse,
              (200...299).contains(http.statusCode),
              let text = String(data: data, encoding: .utf8) else {
            return
        }

        let liveRecords = Self.parseFlexibleJSON(text).map(Self.normalizeFabricRecord)
        guard !liveRecords.isEmpty else { return }

        let otherEvents = events.filter { $0.source != "msFabric" }
        events = liveRecords + otherEvents
        statusLabel = "MS Fabric Live (\(liveRecords.count)) · \(events.count) Events"
    }

    private static func parseFlexibleJSON(_ raw: String) -> [[String: Any]] {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        if let data = trimmed.data(using: .utf8),
           let obj = try? JSONSerialization.jsonObject(with: data) {
            if let arr = obj as? [[String: Any]] {
                return arr
            }
            if let dict = obj as? [String: Any] {
                for key in ["events", "items", "data", "value"] {
                    if let nested = dict[key] as? [[String: Any]] {
                        return nested
                    }
                }
                return [dict]
            }
        }

        var rows: [[String: Any]] = []
        for line in trimmed.components(separatedBy: .newlines) {
            let l = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !l.isEmpty,
                  let d = l.data(using: .utf8),
                  let dict = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else {
                continue
            }
            rows.append(dict)
        }
        return rows
    }

    private static func normalizeFabricRecord(_ rec: [String: Any]) -> StarzoneEventItem {
        let rawId = rec["eventId"] ?? rec["esId"] ?? rec["tdlEventId"] ?? UUID().uuidString
        let idStr = "\(rawId)"
        let title = (rec["eventName"] as? String ?? rec["esName"] as? String ?? "Veranstaltung").trimmingCharacters(in: .whitespacesAndNewlines)
        let artist = (rec["esName"] as? String ?? rec["artists"] as? String ?? title).trimmingCharacters(in: .whitespacesAndNewlines)
        let venue = (rec["eventVenue"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let city = (rec["eventCity"] as? String ?? "Schweiz").trimmingCharacters(in: .whitespacesAndNewlines).capitalized
        let street = (rec["eventStreet"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let zip = (rec["eventZip"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let address = [street, "\(zip) \(city)".trimmingCharacters(in: .whitespaces)].filter { !$0.isEmpty }.joined(separator: ", ")

        let isoStart = (rec["eventDateIso8601"] as? String)
            ?? (rec["dateRangeStart"] as? String)
            ?? (rec["eventDate"] as? String)
            ?? ""
        let dStart = formatSwissDate((rec["dateRangeStart"] as? String) ?? isoStart)
        let dEnd = formatSwissDate(rec["dateRangeEnd"] as? String ?? "")
        let dateLabel = (dEnd.isEmpty || dEnd == dStart) ? (dStart.isEmpty ? "Demnächst" : dStart) : "\(dStart) – \(dEnd)"
        let timeLabel = String((rec["eventTime"] as? String ?? "").prefix(5))

        let minP = (rec["minPrice"] as? Double) ?? (rec["eventminPrice"] as? Double)
        let maxP = (rec["maxPrice"] as? Double) ?? (rec["eventmaxPrice"] as? Double)
        let priceCats = (rec["priceCategories"] as? String ?? "")
            .split(separator: ";")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var badges = ["MS Fabric Feed"]
        if (rec["ticketdirect"] as? Bool) == true { badges.append("Priority Tickets") }
        if let ft = rec["fanticket"] as? Int, ft > 0 { badges.append("Fanticket") }

        let ratingStr = "\(rec["artistRating"] ?? "")".replacingOccurrences(of: ",", with: ".")
        let rating = Double(ratingStr)
        let ratingCount = rec["numberArtistRatings"] as? Int ?? 0

        let imageURL = (rec["fanticketImage"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? (rec["esPictureBig"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? (rec["esPicture"] as? String)
            ?? ""
        let ticketURL = (rec["eventEvoLink"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? (rec["eventLink"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? "https://starzone.ch/de/page/events"

        let rawText = rec["esText"] as? String ?? ""
        let paragraphs = rawText
            .replacingOccurrences(of: "<br><br>", with: "\n\n", options: .caseInsensitive)
            .replacingOccurrences(of: "<br>", with: "\n", options: .caseInsensitive)
            .replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return StarzoneEventItem(
            id: "fabric-\(idStr)",
            source: "msFabric",
            isHighlight: true,
            title: title,
            artist: artist,
            venue: venue,
            city: city,
            address: address,
            dateLabel: dateLabel,
            timeLabel: timeLabel,
            startIso: isoStart,
            category: (rec["mdmMainCategory"] as? String ?? "Kultur"),
            genre: (rec["esCategories"] as? String ?? "Event").capitalized,
            badges: badges,
            imageURL: imageURL,
            ticketURL: ticketURL,
            minPrice: minP,
            maxPrice: maxP,
            priceCategories: priceCats,
            rating: rating,
            ratingCount: ratingCount,
            promoter: rec["mdmPromoter Name"] as? String ?? "",
            paragraphs: paragraphs
        )
    }

    private static func formatSwissDate(_ iso: String) -> String {
        let prefix = String(iso.prefix(10))
        let parts = prefix.split(separator: "-")
        guard parts.count == 3 else { return "" }
        return "\(parts[2]).\(parts[1]).\(parts[0])"
    }
}

// MARK: - Main Events View

struct EventsView: View {
    @State private var store = EventsFeedStore()
    @State private var selectedBenefit: EventBenefitFilter = .alle
    @State private var selectedCity = "Alle Städte"
    @State private var searchText = ""
    @State private var selectedEvent: StarzoneEventItem?

    private var availableCities: [String] {
        let unique = Set(store.events.map(\.city).filter { !$0.isEmpty })
        return ["Alle Städte"] + unique.sorted()
    }

    private var highlights: [StarzoneEventItem] {
        Array(store.events.filter(\.isHighlight).prefix(8))
    }

    private var filteredEvents: [StarzoneEventItem] {
        store.events.filter { ev in
            switch selectedBenefit {
            case .alle:
                break
            case .fabric:
                if ev.source != "msFabric" { return false }
            case .discounted:
                if !ev.badges.contains("Discounted Tickets") { return false }
            case .hospitality:
                if !ev.badges.contains("Hospitality Tickets") { return false }
            case .priority:
                if !ev.badges.contains("Priority Tickets") { return false }
            case .gemerkt:
                if !store.isSaved(ev.id) { return false }
            }

            if selectedCity != "Alle Städte" && ev.city != selectedCity {
                return false
            }

            if !searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                let q = searchText.lowercased()
                return ev.title.lowercased().contains(q)
                    || ev.artist.lowercased().contains(q)
                    || ev.venue.lowercased().contains(q)
                    || ev.city.lowercased().contains(q)
                    || ev.category.lowercased().contains(q)
            }
            return true
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if !highlights.isEmpty {
                        highlightsSection
                    }
                    allEventsSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(SunriseTheme.background)
            .refreshable {
                await store.refreshFromFabric()
            }
            .task {
                await store.refreshFromFabric()
            }
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                StarzoneBrandHeader(sectionTitle: "Events") {
                    StarzoneHeaderIconButton(
                        systemImage: store.isRefreshing ? "arrow.triangle.2.circlepath" : "arrow.clockwise",
                        tint: SunriseTheme.ink,
                        accessibilityLabel: "Events aus MS Fabric aktualisieren"
                    ) {
                        Task { await store.refreshFromFabric() }
                    }
                }
            }
            .sheet(item: $selectedEvent) { ev in
                EventDetailSheetView(
                    event: ev,
                    isSaved: store.isSaved(ev.id),
                    onToggleSave: { store.toggleSaved(ev.id) }
                )
            }
        }
    }

    // MARK: - Aktuelle Highlights

    private var highlightsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Aktuelle Event & Festival Highlights")
                        .font(.headline.weight(.heavy))
                        .foregroundStyle(SunriseTheme.ink)
                    Text(store.statusLabel)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(SunriseTheme.subtle)
                }
                Spacer()
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(highlights) { ev in
                        highlightCard(ev)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func highlightCard(_ ev: StarzoneEventItem) -> some View {
        Button {
            selectedEvent = ev
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    eventAsyncImage(url: ev.imageEndpoint, height: 145)
                    Button {
                        store.toggleSaved(ev.id)
                    } label: {
                        Image(systemName: store.isSaved(ev.id) ? "bookmark.fill" : "bookmark")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(store.isSaved(ev.id) ? .white : SunriseTheme.ink)
                            .frame(width: 30, height: 30)
                            .background(store.isSaved(ev.id) ? SunriseTheme.red : .white.opacity(0.92))
                            .clipShape(Circle())
                    }
                    .padding(8)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 5) {
                        ForEach(ev.badges.prefix(2), id: \.self) { b in
                            SunrisePillBadge(
                                text: b,
                                background: badgeBackground(b),
                                foreground: badgeForeground(b)
                            )
                        }
                    }

                    Label(ev.timeLabel.isEmpty ? ev.dateLabel : "\(ev.dateLabel) · \(ev.timeLabel)", systemImage: "calendar")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(SunriseTheme.ink)

                    Text(ev.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(SunriseTheme.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Label(ev.locationLine, systemImage: "mappin.and.ellipse")
                        .font(.caption2)
                        .foregroundStyle(SunriseTheme.muted)
                        .lineLimit(1)

                    if let cd = ev.countdownText {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Veranstaltung startet in:")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(SunriseTheme.subtle)
                            Text(cd)
                                .font(.caption.weight(.heavy).monospacedDigit())
                                .foregroundStyle(SunriseTheme.red)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(SunriseTheme.background)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .padding(12)
            }
            .frame(width: 256)
            .background(SunriseTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(ev.source == "msFabric" ? SunriseTheme.red : SunriseTheme.border, lineWidth: ev.source == "msFabric" ? 2 : 1)
            )
            .shadow(color: SunriseTheme.ink.opacity(0.08), radius: 8, x: 0, y: 3)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Alle Veranstaltungen

    private var allEventsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Alle Veranstaltungen")
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(SunriseTheme.ink)
                Spacer()
                Text("\(filteredEvents.count) von \(store.events.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(SunriseTheme.subtle)
            }

            // Search + City Filter
            HStack(spacing: 8) {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(SunriseTheme.subtle)
                    TextField("Künstler, Event oder Ort…", text: $searchText)
                        .font(.subheadline)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    if !searchText.isEmpty {
                        Button { searchText = "" } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(SunriseTheme.subtle)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .background(SunriseTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(SunriseTheme.border))

                Menu {
                    ForEach(availableCities, id: \.self) { city in
                        Button(city) { selectedCity = city }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "mappin.circle.fill")
                            .foregroundStyle(SunriseTheme.red)
                        Text(selectedCity == "Alle Städte" ? "Ort" : selectedCity)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(SunriseTheme.ink)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 10)
                    .background(SunriseTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(SunriseTheme.border))
                }
            }

            // Benefit Chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(EventBenefitFilter.allCases) { filter in
                        let active = selectedBenefit == filter
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                selectedBenefit = filter
                            }
                        } label: {
                            Text(filter.rawValue)
                                .font(.caption.weight(.bold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .foregroundStyle(active ? .white : SunriseTheme.ink)
                                .background(active ? SunriseTheme.red : SunriseTheme.surface)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(active ? Color.clear : SunriseTheme.border))
                        }
                    }
                }
            }

            if filteredEvents.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "ticket")
                        .font(.largeTitle)
                        .foregroundStyle(SunriseTheme.subtle)
                    Text("Keine Veranstaltungen gefunden")
                        .font(.headline.weight(.bold))
                    Text("Passe deine Filter oder den Suchbegriff an.")
                        .font(.caption)
                        .foregroundStyle(SunriseTheme.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .sunriseCard()
            } else {
                LazyVStack(spacing: 14) {
                    ForEach(filteredEvents) { ev in
                        eventRowCard(ev)
                    }
                }
            }
        }
    }

    private func eventRowCard(_ ev: StarzoneEventItem) -> some View {
        Button {
            selectedEvent = ev
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    eventAsyncImage(url: ev.imageEndpoint, height: 165)
                    Button {
                        store.toggleSaved(ev.id)
                    } label: {
                        Image(systemName: store.isSaved(ev.id) ? "bookmark.fill" : "bookmark")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(store.isSaved(ev.id) ? .white : SunriseTheme.ink)
                            .frame(width: 32, height: 32)
                            .background(store.isSaved(ev.id) ? SunriseTheme.red : .white.opacity(0.92))
                            .clipShape(Circle())
                    }
                    .padding(10)
                }

                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 6) {
                        ForEach(ev.badges.prefix(2), id: \.self) { b in
                            SunrisePillBadge(text: b, background: badgeBackground(b), foreground: badgeForeground(b))
                        }
                        if let r = ev.rating {
                            SunrisePillBadge(
                                text: String(format: "★ %.1f (%d)", r, ev.ratingCount),
                                background: SunriseTheme.orange.opacity(0.15),
                                foreground: SunriseTheme.ink
                            )
                        }
                    }

                    Label(ev.timeLabel.isEmpty ? ev.dateLabel : "\(ev.dateLabel) · \(ev.timeLabel) Uhr", systemImage: "calendar")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(SunriseTheme.ink)

                    Text(ev.title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(SunriseTheme.ink)
                        .multilineTextAlignment(.leading)

                    Label(ev.locationLine, systemImage: "mappin.and.ellipse")
                        .font(.caption)
                        .foregroundStyle(SunriseTheme.muted)

                    HStack {
                        Text(ev.priceLabel)
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(SunriseTheme.ink)
                        Spacer()
                        HStack(spacing: 3) {
                            Text("Tickets & Details")
                            Image(systemName: "chevron.right")
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(SunriseTheme.red)
                    }
                    .padding(.top, 4)
                }
                .padding(14)
            }
            .background(SunriseTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(ev.source == "msFabric" ? SunriseTheme.red : SunriseTheme.border, lineWidth: ev.source == "msFabric" ? 1.8 : 1)
            )
            .shadow(color: SunriseTheme.ink.opacity(0.08), radius: 8, x: 0, y: 3)
        }
        .buttonStyle(.plain)
    }

    private func eventAsyncImage(url: URL?, height: CGFloat) -> some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            case .failure:
                Image("festival_mainstage").resizable().scaledToFill()
            default:
                ZStack {
                    SunriseTheme.border.opacity(0.5)
                    ProgressView().tint(SunriseTheme.red)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
    }

    private func badgeBackground(_ badge: String) -> Color {
        if badge == "MS Fabric Feed" { return SunriseTheme.red }
        if badge.contains("Discounted") { return SunriseTheme.red.opacity(0.13) }
        if badge.contains("Hospitality") { return SunriseTheme.orange.opacity(0.16) }
        if badge.contains("Priority") { return SunriseTheme.teal.opacity(0.14) }
        return SunriseTheme.background
    }

    private func badgeForeground(_ badge: String) -> Color {
        if badge == "MS Fabric Feed" { return .white }
        if badge.contains("Discounted") { return SunriseTheme.red }
        if badge.contains("Hospitality") { return SunriseTheme.orange }
        if badge.contains("Priority") { return SunriseTheme.teal }
        return SunriseTheme.muted
    }
}

// MARK: - Native Event Detail Sheet

private struct EventDetailSheetView: View {
    @Environment(\.dismiss) private var dismiss

    let event: StarzoneEventItem
    let isSaved: Bool
    let onToggleSave: () -> Void

    @State private var showSafari = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    AsyncImage(url: event.imageEndpoint) { phase in
                        switch phase {
                        case .success(let img): img.resizable().scaledToFill()
                        case .failure: Image("festival_mainstage").resizable().scaledToFill()
                        default:
                            ZStack {
                                SunriseTheme.border.opacity(0.5)
                                ProgressView().tint(SunriseTheme.red)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 225)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    HStack(spacing: 6) {
                        ForEach(event.badges.prefix(3), id: \.self) { b in
                            SunrisePillBadge(
                                text: b,
                                background: b == "MS Fabric Feed" ? SunriseTheme.red : SunriseTheme.red.opacity(0.12),
                                foreground: b == "MS Fabric Feed" ? .white : SunriseTheme.red
                            )
                        }
                    }

                    Text(event.title)
                        .font(.title2.weight(.heavy))
                        .foregroundStyle(SunriseTheme.ink)

                    if let cd = event.countdownText {
                        HStack {
                            Image(systemName: "timer")
                                .foregroundStyle(SunriseTheme.red)
                            Text("Startet in \(cd)")
                                .font(.subheadline.weight(.heavy).monospacedDigit())
                                .foregroundStyle(SunriseTheme.red)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(SunriseTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(SunriseTheme.border))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        detailRow(icon: "calendar", label: "Datum & Zeit", value: event.timeLabel.isEmpty ? event.dateLabel : "\(event.dateLabel) · \(event.timeLabel) Uhr")
                        detailRow(icon: "mappin.and.ellipse", label: "Location", value: event.locationLine)
                        if !event.address.isEmpty {
                            detailRow(icon: "map", label: "Adresse", value: event.address)
                        }
                        if let minP = event.minPrice, let maxP = event.maxPrice {
                            detailRow(icon: "tag.fill", label: "Preise", value: String(format: "CHF %.2f – %.2f", minP, maxP))
                        }
                        if let r = event.rating {
                            detailRow(icon: "star.fill", label: "Bewertung", value: String(format: "%.1f / 5 (%d Bewertungen)", r, event.ratingCount))
                        }
                    }
                    .sunriseCard()

                    if !event.priceCategories.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Preiskategorien")
                                .font(.headline.weight(.bold))
                            ForEach(event.priceCategories, id: \.self) { cat in
                                Text("• \(cat)")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(SunriseTheme.ink)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .sunriseCard()
                    }

                    if !event.paragraphs.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Über das Event")
                                .font(.headline.weight(.bold))
                            ForEach(Array(event.paragraphs.enumerated()), id: \.offset) { _, p in
                                Text(p)
                                    .font(.body)
                                    .foregroundStyle(SunriseTheme.ink.opacity(0.92))
                                    .lineSpacing(4)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .sunriseCard()
                    }

                    if !event.promoter.isEmpty {
                        Text("Veranstalter: \(event.promoter)")
                            .font(.caption)
                            .foregroundStyle(SunriseTheme.subtle)
                    }

                    if let url = event.ticketEndpoint {
                        VStack(spacing: 10) {
                            Button {
                                showSafari = true
                            } label: {
                                Label("Tickets sichern", systemImage: "ticket.fill")
                                    .font(.subheadline.weight(.bold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .foregroundStyle(.white)
                                    .background(SunriseTheme.red)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            ShareLink(item: url, subject: Text(event.title)) {
                                Label("Event teilen", systemImage: "square.and.arrow.up")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .foregroundStyle(SunriseTheme.ink)
                                    .background(SunriseTheme.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(SunriseTheme.borderStrong))
                            }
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
                        accessibilityLabel: "Event merken"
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
                if let url = event.ticketEndpoint {
                    SafariSheetView(url: url)
                        .ignoresSafeArea()
                }
            }
        }
    }

    private func detailRow(icon: String, label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(SunriseTheme.red)
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(SunriseTheme.subtle)
                Text(value)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(SunriseTheme.ink)
            }
        }
    }
}
