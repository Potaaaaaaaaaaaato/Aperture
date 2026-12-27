import SwiftUI
import ApertureCore

struct MobileLibrary: View {
    let client: JellyfinClient
    @StateObject private var downloads = MobileDownloads()
    @StateObject private var updates = PlaybackUpdatesModel()
    @StateObject private var favorites = FavoritesModel()
    @StateObject private var actions = HomeContentActions()
    @Environment(\.scenePhase) private var scenePhase
    @State private var selection = 0
    var body: some View {
        tabs
            .environmentObject(downloads)
            .alert("Téléchargements", isPresented: Binding(get: { downloads.message != nil }, set: { if !$0 { downloads.message = nil } })) {
                Button("OK") { downloads.message = nil }
            } message: { Text(downloads.message ?? "") }
            .environmentObject(updates).environmentObject(favorites).environmentObject(actions)
            .task { let session = await client.session; downloads.configure(session); actions.configure(session: session) }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { updates.returnedFromBackground() }
            }
    }

    private var tabs: some View {
        TabView(selection: $selection) {
            NavigationStack { MobileCatalogue(client: client, types: "Movie,Series", home: true) }
                .tabItem { Label("Accueil", systemImage: "house") }.tag(0)
            NavigationStack { MobileCatalogue(client: client, types: "Movie") }
                .tabItem { Label("Films", systemImage: "film") }.tag(1)
            NavigationStack { MobileCatalogue(client: client, types: "Series") }
                .tabItem { Label("Séries", systemImage: "tv") }.tag(2)
            NavigationStack { MobileCatalogue(client: client, types: "Movie,Series", favoriteOnly: true) }
                .tabItem { Label("Favoris", systemImage: "heart") }.tag(3)
        }
        .tabViewStyle(.tabBarOnly)
    }
}

// Read the available container width, including iPad window resizing and sheets.
private struct MobileLayout {
    var width: CGFloat
    var roomy: Bool { UIDevice.current.userInterfaceIdiom == .pad && width >= 600 }
    var margin: CGFloat { roomy ? 32 : 20 }
    var spacing: CGFloat { roomy ? 24 : 16 }
    var shelfWidth: CGFloat { roomy ? (width >= 1000 ? 190 : 170) : 140 }
    var columns: Int { max(2, Int((width - margin * 2 + spacing) / ((roomy ? 155 : 140) + spacing))) }
    var posterWidth: CGFloat { floor((width - margin * 2 - CGFloat(columns - 1) * spacing) / CGFloat(columns)) }
}

struct MobileCatalogue: View {
    let client: JellyfinClient
    let types: String
    var home = false
    var favoriteOnly = false
    @StateObject private var model = CatalogueModel()
    @EnvironmentObject private var updates: PlaybackUpdatesModel
    @EnvironmentObject private var favorites: FavoritesModel
    @EnvironmentObject private var actions: HomeContentActions
    @State private var genre: String?
    @State private var settings = false
    @State private var searching = false
    @State private var showingDownloads = false
    private var query: CatalogueModel.Query { .init(types: types, genreID: genre, home: false, favoritesOnly: favoriteOnly) }

    var body: some View {
        GeometryReader { geometry in
            let layout = MobileLayout(width: geometry.size.width)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: layout.roomy ? 32 : 24) {
                    if home {
                        if !model.resume.isEmpty {
                            homeShelf(model.resume.filter { !actions.hidden.contains($0.id) }, width: layout.shelfWidth)
                        }
                        if let error = model.resumeState.error {
                            Text(error).font(.callout).foregroundStyle(.secondary)
                            Button("Réessayer Reprendre") {
                                Task { await model.refreshResume(client: client, revision: updates.revision, force: true) }
                            }
                        }
                        Text("Ajoutés récemment").font(.title2.bold())
                    }
                    if home {
                        homeShelf(model.items.filter { !actions.hidden.contains($0.id) }, catalogue: true, width: layout.shelfWidth)
                    } else {
                        MobileGrid(items: model.items, client: client, layoutWidth: geometry.size.width)
                    }
                    if home, !actions.hidden.isEmpty {
                        Button("Réafficher les contenus masqués") { actions.restoreHidden() }
                    }
                    if home, let error = actions.error { Text(error).font(.callout).foregroundStyle(.secondary) }
                    if model.busy { ProgressView().frame(maxWidth: .infinity) }
                    if let error = model.error {
                        Text(error).foregroundStyle(.secondary)
                        Button("Réessayer") { Task { if model.items.isEmpty { await model.loadInitial(client: client, query: query, retry: true) }
                                else { await model.loadMore(client: client, query: query, retry: true) } } }
                    } else if !home && model.pagination.hasMore && !model.items.isEmpty {
                        ProgressView().task(id: model.items.count) { await model.loadMore(client: client, query: query) }
                    } else if !model.busy && model.items.isEmpty { Text(favoriteOnly ? "Aucun résultat dans vos favoris." : "Aucun résultat.").foregroundStyle(.secondary) }
                }.padding(layout.margin)
            }
        }
        .background(ApertureStyle.background)
        .toolbar {
            if home, !model.resume.isEmpty {
                ToolbarItem(placement: .topBarLeading) {
                    Text("Reprendre")
                        .font(.title2.bold())
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.leading, UIDevice.current.userInterfaceIdiom == .pad ? 16 : 0)
                        .accessibilityAddTraits(.isHeader)
                }
                .sharedBackgroundVisibility(.hidden)
            } else if !home, !favoriteOnly {
                ToolbarItem(placement: .topBarLeading) { genreMenu }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Recherche", systemImage: "magnifyingglass") { searching = true }
            }
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
            ToolbarItem(placement: .topBarTrailing) {
                Button("Téléchargements", systemImage: "arrow.down.circle") { showingDownloads = true }
            }
            if home {
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Paramètres", systemImage: "gearshape") { settings = true }
                }
            }
        }
        .sheet(isPresented: $showingDownloads) {
            NavigationStack { MobileDownloadsView(client: client) }.presentationSizing(.page)
        }
        .sheet(isPresented: $settings) {
            NavigationStack { MobileSettings() }.presentationSizing(.form)
        }
        .sheet(isPresented: $searching) {
            NavigationStack { MobileSearch(client: client, types: types, favoritesOnly: favoriteOnly) }
                .presentationSizing(.page)
        }
        .task(id: query) { await model.loadInitial(client: client, query: query) }
        .task { if !home && !favoriteOnly { await model.loadGenres(client: client, types: types) } }
        .task(id: updates.revision) {
            if home {
                await updates.waitForReports()
                await model.refreshResume(client: client, revision: updates.revision)
            }
        }
        .task(id: favorites.revision) {
            if favoriteOnly { await model.loadInitial(client: client, query: query, retry: true) }
        }
    }
    private var genreMenu: some View {
        Menu {
            Button { genre = nil } label: {
                if genre == nil { Label("Tous les genres", systemImage: "checkmark") }
                else { Text("Tous les genres") }
            }
            ForEach(model.genres) { item in
                Button { genre = item.id } label: {
                    if genre == item.id { Label(item.title, systemImage: "checkmark") }
                    else { Text(item.title) }
                }
            }
        } label: {
            HStack(spacing: 8) {
                Text(model.genres.first(where: { $0.id == genre })?.title ?? "Tous les genres")
                Image(systemName: "chevron.down").font(.caption.weight(.semibold))
            }
            .font(.body)
            .fixedSize(horizontal: true, vertical: false)
        }
        .labelStyle(.titleAndIcon)
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityLabel("Genre")
        .accessibilityValue(model.genres.first(where: { $0.id == genre })?.title ?? "Tous les genres")
    }

    private func homeShelf(_ items: [MediaItem], catalogue: Bool = false, width: CGFloat) -> some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: 16) {
                ForEach(items) { item in
                    NavigationLink { MobileDetail(item: item, client: client) } label: {
                        MobilePoster(item: item, client: client, width: width)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        DownloadAction(item: item, client: client)
                        Button(actions.isPlayed(item) ? "Marquer comme non vu" : "Marquer comme vu",
                               systemImage: actions.isPlayed(item) ? "eye.slash" : "checkmark") {
                            Task { await actions.togglePlayed(item, client: client, updates: updates) }
                        }
                        Button(favorites.contains(item) ? "Retirer des favoris" : "Ajouter aux favoris",
                               systemImage: favorites.contains(item) ? "heart.slash" : "heart") {
                            Task { await actions.toggleFavorite(item, client: client, favorites: favorites) }
                        }
                        Button("Masquer de l’accueil", systemImage: "eye.slash") { actions.hide(item) }
                    }
                }
                if catalogue, model.pagination.hasMore, model.error == nil, !model.items.isEmpty {
                    ProgressView()
                        .frame(width: 44, height: 210)
                        .task(id: model.items.count) { await model.loadMore(client: client, query: query) }
                }
            }
        }
        .scrollIndicators(.hidden)
    }

}

struct MobilePoster: View {
    let item: MediaItem
    let client: JellyfinClient
    var width: CGFloat = 140
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ArtworkView(item: item, client: client, width: width).clipShape(RoundedRectangle(cornerRadius: 8))
            Text(item.title).font(.callout).lineLimit(2).frame(width: width, alignment: .leading)
        }
        .frame(width: width, alignment: .leading)
        // Aspect-fill artwork may extend beyond its visible clipping bounds.
        // Bound both taps and the context-menu region to this card.
        .contentShape(.interaction, Rectangle())
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }
}

struct MobileGrid: View {
    let items: [MediaItem]
    let client: JellyfinClient
    var layoutWidth: CGFloat
    private var layout: MobileLayout { MobileLayout(width: layoutWidth) }
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: layout.spacing, alignment: .top), count: layout.columns), alignment: .leading, spacing: 24) {
            ForEach(items) { item in
                NavigationLink { MobileDetail(item: item, client: client) } label: { MobilePoster(item: item, client: client, width: layout.posterWidth) }
                    .buttonStyle(.plain)
                    .contextMenu { DownloadAction(item: item, client: client) }
            }
        }
    }
}

struct MobileDetail: View {
    let item: MediaItem
    let client: JellyfinClient
    @State private var current: MediaItem?
    @State private var error: String?
    @State private var playback: PlaybackRequest?
    @EnvironmentObject private var updates: PlaybackUpdatesModel
    @EnvironmentObject private var downloads: MobileDownloads
    @EnvironmentObject private var favorites: FavoritesModel
    @ScaledMetric(relativeTo: .body) private var actionLabelHeight: CGFloat = 20
    private var content: MediaItem { current ?? item }
    var body: some View {
        GeometryReader { geometry in
            let layout = MobileLayout(width: geometry.size.width)
            let wide = layout.roomy && geometry.size.width >= 760
            ScrollView {
                VStack(alignment: .leading, spacing: layout.roomy ? 36 : 20) {
                    if wide {
                        HStack(alignment: .top, spacing: 36) {
                            poster(width: geometry.size.width >= 1100 ? 260 : 220)
                            information(roomy: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        poster(width: layout.roomy ? 220 : 180)
                            .frame(maxWidth: .infinity)
                        information(roomy: layout.roomy)
                    }
                    if content.Type == "Series" {
                        MobileEpisodes(seriesID: content.id, client: client, roomy: layout.roomy) {
                            playback = .jellyfin($0, start: $0.resumeSeconds)
                        }
                    }
                }
                .padding(layout.margin)
                .frame(maxWidth: layout.roomy ? 1180 : 720, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if let message = downloads.message { Text(message).font(.callout).padding().frame(maxWidth: .infinity).background(.regularMaterial) }
        }
        .background(ApertureStyle.background)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: updates.revision) {
            await updates.waitForReports()
            do {
                let revision = favorites.revision
                let loaded = try await client.item(item.id)
                try Task.checkCancellation()
                current = loaded
                favorites.reconcile(loaded, requestedAt: revision)
            } catch { if !Task.isCancelled { self.error = AppModel.message(error) } }
        }
        .fullScreenCover(item: $playback) { request in
            MobilePlayer(request: request, client: client, onPlaybackClosed: updates.playbackClosed)
        }
    }

    private func poster(width: CGFloat) -> some View {
        ArtworkView(item: content, client: client, width: width)
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func information(roomy: Bool) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(content.title).font(roomy ? .system(.largeTitle, design: .default, weight: .bold) : .largeTitle.bold())
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                if let year = content.ProductionYear { Text(String(year)) }
                if roomy, let rating = content.OfficialRating { Text(rating) }
                if roomy, let ticks = content.RunTimeTicks, ticks > 0 { Text("\(ticks / 600_000_000) min") }
            }
            .font(roomy ? .subheadline : .body).foregroundStyle(.secondary)
            detailActions
            if let error { Text(error).foregroundStyle(.secondary) }
            if let overview = content.Overview {
                Text(overview).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(roomy ? 4 : 0)
            }
        }
    }

    private var detailActions: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                DownloadAction(item: content, client: client)
                if content.Type != "Series" {
                    Button {
                        playback = .jellyfin(content, start: content.resumeSeconds)
                    } label: {
                        Label(content.resumeSeconds > 0 ? "Reprendre" : "Lecture", systemImage: "play.fill")
                            .frame(minHeight: actionLabelHeight)
                    }
                    if content.resumeSeconds > 0 {
                        Button {
                            playback = .jellyfin(content, start: 0)
                        } label: {
                            Label("Depuis le début", systemImage: "arrow.counterclockwise")
                                .frame(minHeight: actionLabelHeight)
                        }
                    }
                }
                Button {
                    Task {
                        do { try await favorites.toggle(content, client: client) }
                        catch { self.error = AppModel.message(error) }
                    }
                } label: {
                    Image(systemName: "heart")
                        .hidden()
                        .frame(minWidth: actionLabelHeight, minHeight: actionLabelHeight)
                }
                .overlay {
                    Image(systemName: favorites.contains(content) ? "heart.fill" : "heart")
                        .foregroundStyle(favorites.contains(content) ? .red : .primary)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                .disabled(favorites.saving.contains(content.id))
                .accessibilityLabel(favorites.contains(content) ? "Retirer des favoris" : "Ajouter aux favoris")
            }
            .fixedSize(horizontal: true, vertical: false)
            .padding(.vertical, 4)
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .font(.body)
        .buttonStyle(.glass)
        .buttonBorderShape(.capsule)
        .controlSize(.regular)
    }

}

struct MobileEpisodes: View {
    let seriesID: String
    let client: JellyfinClient
    var roomy = false
    let play: (MediaItem) -> Void
    @StateObject private var model = SeriesEpisodesModel()
    var body: some View {
        LazyVStack(alignment: .leading, spacing: roomy ? 24 : 16) {
            if roomy { Text("Épisodes").font(.title2.bold()) }
            if model.loadingSeasons { ProgressView("Chargement des saisons…") }
            if model.list.ready, !model.list.seasons.isEmpty {
                Menu {
                    Button { model.select(nil) } label: {
                        Label("Toutes les saisons", systemImage: model.list.selectedSeasonID == nil ? "checkmark" : "list.bullet")
                    }
                    ForEach(model.list.seasons) { season in
                        Button { model.select(season.id) } label: {
                            if model.list.selectedSeasonID == season.id {
                                Label(season.seasonTitle, systemImage: "checkmark")
                            } else { Text(season.seasonTitle) }
                        }
                    }
                } label: {
                    HStack {
                        Text(model.list.selectedSeasonTitle)
                        Image(systemName: "chevron.down").font(.callout)
                    }
                    .foregroundStyle(.primary)
                }
                .font(.body)
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
                .controlSize(.regular)
                .accessibilityLabel("Saison")
                .accessibilityValue(model.list.selectedSeasonTitle)
            }
            ForEach(model.list.pagination.items) { episode in
                Button { play(episode) } label: {
                    HStack(alignment: .center, spacing: 20) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(episode.episodeTitle).font(roomy ? .headline : .body)
                            if roomy {
                                HStack(spacing: 12) {
                                    if model.list.selectedSeasonID == nil, let season = episode.ParentIndexNumber {
                                        Text(season == 0 ? "Épisodes spéciaux" : "Saison \(season)")
                                    }
                                    if let ticks = episode.RunTimeTicks, ticks > 0 { Text("\(ticks / 600_000_000) min") }
                                    if episode.UserData?.Played == true { Label("Vu", systemImage: "checkmark") }
                                }.font(.subheadline).foregroundStyle(.secondary)
                                if let overview = episode.Overview, !overview.isEmpty {
                                    Text(overview).font(.callout).foregroundStyle(.secondary).lineLimit(3)
                                }
                            }
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "play.fill").accessibilityHidden(true)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .padding(roomy ? 20 : 0)
                    .background(roomy ? ApertureStyle.surface : .clear, in: RoundedRectangle(cornerRadius: 16))
                }
                .contextMenu { DownloadAction(item: episode, client: client) }
                DownloadAction(item: episode, client: client)
            }
            if let error = model.seasonsError {
                Text(error)
                Button("Réessayer les saisons") { Task { await model.loadSeasons(client: client, seriesID: seriesID) } }
            }
            if let error = model.episodesError {
                Text(error)
                Button("Réessayer les épisodes") { Task { await model.loadPage(client: client, seriesID: seriesID, retry: true) } }
            } else if model.list.ready, model.list.pagination.hasMore {
                ProgressView().task(id: model.list.request) { await model.loadPage(client: client, seriesID: seriesID) }
            } else if model.list.ready, model.list.pagination.items.isEmpty {
                Text("Aucun épisode disponible pour cette sélection.").foregroundStyle(.secondary)
            }
        }.task { await model.loadSeasons(client: client, seriesID: seriesID) }
    }
}

struct MobileSearch: View {
    let client: JellyfinClient
    var types = "Movie,Series"
    var favoritesOnly = false
    @EnvironmentObject private var downloads: MobileDownloads
    @State private var text = ""
    @State private var items: [MediaItem] = []
    @State private var error: String?
    @State private var loading = false
    @State private var completedSearch: String?
    @FocusState private var searchFocused: Bool
    @Environment(\.dismiss) private var dismiss
    private var prompt: String {
        if favoritesOnly { return "Dans vos favoris" }
        return types == "Movie" ? "Films" : types == "Series" ? "Séries" : "Films et séries"
    }
    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack {
                    if let message = downloads.message { Text(message).font(.callout).foregroundStyle(.secondary) }
                    if let error { Text(error).foregroundStyle(.secondary) }
                    if loading { ProgressView("Recherche…") }
                    if !loading, error == nil, completedSearch != nil, items.isEmpty {
                        Text(favoritesOnly ? "Aucun résultat dans vos favoris." : "Aucun résultat.")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    MobileGrid(items: items, client: client, layoutWidth: geometry.size.width)
                }.padding(MobileLayout(width: geometry.size.width).margin)
            }
        }
        .background(ApertureStyle.background)
        .navigationTitle("Recherche")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) { Button("Terminé") { dismiss() } }
        }
        .safeAreaInset(edge: .top) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField(prompt, text: $text,
                          prompt: Text(prompt).foregroundStyle(.secondary))
                    .focused($searchFocused)
                    .submitLabel(.search)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if !text.isEmpty {
                    Button("Effacer", systemImage: "xmark.circle.fill") { text = "" }
                        .labelStyle(.iconOnly)
                }
            }
            .padding(14)
            .background(ApertureStyle.surface, in: RoundedRectangle(cornerRadius: 12))
            .padding(.horizontal, 20).padding(.bottom, 12)
            .background(ApertureStyle.background)
        }
        .scrollDismissesKeyboard(.interactively)
        .task { searchFocused = true }
        .task(id: text) {
            items = []; error = nil; completedSearch = nil
            loading = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let search = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !search.isEmpty else { return }
            do {
                try await Task.sleep(for: .milliseconds(300))
                let page = try await client.items(types: types, search: search, favoritesOnly: favoritesOnly)
                try Task.checkCancellation()
                items = page.Items
                completedSearch = search
                loading = false
            } catch {
                if !Task.isCancelled {
                    self.error = AppModel.message(error)
                    loading = false
                }
            }
        }
    }
}

struct MobileSettings: View {
    @AppStorage(MobileAppearance.storageKey) private var appearance: MobileAppearance = .dark
    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var sample: PlaybackRequest?
    @State private var confirmLogout = false
    @State private var loggingOut = false
    private let languages = [("", "Selon le compte Jellyfin"), ("fr", "Français"), ("en", "Anglais"), ("de", "Allemand"), ("es", "Espagnol"), ("it", "Italien"), ("ja", "Japonais"), ("pt", "Portugais")]

    private func languageOptions(selected: String) -> some View {
        Group {
            ForEach(languages, id: \.0) { Text($0.1).tag($0.0) }
            // Preserve a language code previously entered on this device.
            if !languages.contains(where: { $0.0 == selected }) { Text(selected).tag(selected) }
        }
    }
    private var skipOptions: some View {
        ForEach(PlaybackPreferences.SkipMode.allCases, id: \.self) { Text($0.label).tag($0) }
    }
    var body: some View {
        Form {
            Section("Apparence") {
                Picker("Thème", selection: $appearance) {
                    ForEach(MobileAppearance.allCases, id: \.self) { Text($0.label).tag($0) }
                }
            }
            Section {
                Picker("Langue audio préférée", selection: $app.preferences.audioLanguage) {
                    languageOptions(selected: app.preferences.audioLanguage)
                }
                Toggle("Zoom automatique 4:3 → 16:9", isOn: $app.preferences.autoZoomFourByThree)
                    .tint(.green)
                Picker("Débit maximal", selection: $app.preferences.quality) {
                    ForEach(PlaybackPreferences.Quality.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                Text("La vidéo continue en image dans l’image lorsque vous quittez Aperture, si votre appareil le permet. Sinon, la lecture se met en pause.")
                    .font(.footnote).foregroundStyle(.secondary)
            } header: { Text("Lecture") } footer: {
                Text("Réglages propres à ce compte et à ce serveur sur cet appareil. Une langue audio indisponible conserve le choix Jellyfin. Les changements s’appliquent à la prochaine lecture. Le plafond de débit est demandé à Jellyfin ; la vidéo reste limitée à 1080p. Aucune mesure automatique du réseau.")
            }
            Section {
                Picker("Mode", selection: $app.preferences.subtitleMode) {
                    ForEach(PlaybackPreferences.SubtitleMode.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                Picker("Langue préférée", selection: $app.preferences.subtitleLanguage) {
                    languageOptions(selected: app.preferences.subtitleLanguage)
                }
                .disabled(app.preferences.subtitleMode == .off || app.preferences.subtitleMode == .server)
                Picker("Taille du texte", selection: $app.preferences.subtitleSize) {
                    ForEach(PlaybackPreferences.SubtitleSize.allCases, id: \.self) { Text($0.label).tag($0) }
                }
            } header: { Text("Sous-titres") } footer: {
                Text("Les modes Activés et Forcés utilisent la langue choisie ici, ou celle du compte Jellyfin. À défaut, ils utilisent la langue des sous-titres sélectionnés par le serveur, puis celle de l’audio. Aucun sous-titre n’est activé dans une autre langue. La taille concerne le texte, pas les sous-titres incrustés ou bitmap.")
            }
            Section {
                Toggle("Lire automatiquement l’épisode suivant", isOn: $app.preferences.autoplayNextEpisode)
                    .tint(.green)
                Picker("Récapitulatifs", selection: $app.preferences.recapSkip) { skipOptions }
                Picker("Introductions", selection: $app.preferences.introSkip) { skipOptions }
                Picker("Génériques de fin", selection: $app.preferences.outroSkip) { skipOptions }
            } header: { Text("Épisodes et sauts") } footer: {
                Text("Les sauts utilisent uniquement les repères valides du serveur. Un segment est passé automatiquement une seule fois par lecture. Passer le générique ne lance pas l’épisode suivant : ce choix reste indépendant.")
            }
            Section {
                Toggle("Afficher les informations de lecture", isOn: $app.preferences.showDiagnostics)
                    .tint(.green)
            } header: { Text("Diagnostic") } footer: {
                Text("Mode de lecture, codecs, définition et décodage, lorsque les commandes du lecteur sont visibles. Relevé ponctuel, sans mesure du réseau, du processeur ou de la mémoire.")
            }
            Section("Compte et serveur") {
                if let session = app.session {
                    LabeledContent("Compte", value: session.user.Name ?? "Compte Jellyfin")
                    LabeledContent("Serveur", value: session.server.url.host ?? "Serveur Jellyfin")
                }
                Button("Se déconnecter", role: .destructive) { confirmLogout = true }
                    .disabled(loggingOut)
                if let error = app.error { Text(error).font(.callout).foregroundStyle(.secondary) }
            }
            if let client = app.client {
                Section("Connexion rapide") {
                    NavigationLink("Connecter une autre application") {
                        MobileAuthorizeQuickConnect(client: client)
                    }
                }
            }
            Section("À propos") {
                Text("Aperture " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""))
                Text("Client Jellyfin natif").foregroundStyle(.secondary)
                Button("Lire la vidéo de démonstration") { sample = .sample }
                NavigationLink("Crédits et licences") { ApplicationCreditsView() }
            }
        }
        .navigationTitle("Paramètres")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { dismiss() } } }
        .fullScreenCover(item: $sample) { MobilePlayer(request: $0) }
        .confirmationDialog("Se déconnecter de Jellyfin ?", isPresented: $confirmLogout, titleVisibility: .visible) {
            Button("Se déconnecter", role: .destructive) {
                loggingOut = true
                Task { @MainActor in
                    await app.logout()
                    loggingOut = false
                    if app.client == nil { dismiss() }
                }
            }
            Button("Annuler", role: .cancel) { }
        }
    }
}

private struct MobileAuthorizeQuickConnect: View {
    let client: JellyfinClient
    @State private var code = ""
    @State private var busy = false
    @State private var message: String?
    @State private var confirm = false
    private var normalizedCode: String { code.filter { !$0.isWhitespace }.uppercased() }

    var body: some View {
        Form {
            Section {
                TextField("Code affiché par l’autre application", text: $code)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .disabled(busy)
                    .onChange(of: code) { _, _ in message = nil }
                Button("Autoriser la connexion") { confirm = true }
                    .disabled(normalizedCode.isEmpty || busy)
                if busy { ProgressView() }
                if let message { Text(message).font(.callout).accessibilityAddTraits(.updatesFrequently) }
            } footer: {
                Text("Sur l’autre application, choisissez Connexion rapide sur le même serveur Jellyfin, puis saisissez son code ici. Elle sera connectée avec votre compte actuel.")
            }
        }
        .navigationTitle("Connexion rapide")
        .confirmationDialog("Connecter cette application à votre compte Jellyfin ?", isPresented: $confirm, titleVisibility: .visible) {
            Button("Autoriser") { authorize() }
            Button("Annuler", role: .cancel) { }
        } message: {
            Text("Vérifiez que le code \(normalizedCode) est bien celui affiché par l’application que vous souhaitez connecter.")
        }
    }

    private func authorize() {
        let submittedCode = normalizedCode
        busy = true
        message = nil
        Task { @MainActor in
            defer { busy = false }
            do {
                if try await client.authorizeQuickConnect(code: submittedCode) {
                    code = ""
                    message = "Connexion autorisée. Vous pouvez revenir dans l’autre application."
                } else {
                    message = "Code inconnu ou expiré. Demandez un nouveau code dans l’autre application."
                }
            } catch {
                message = "Impossible d’autoriser la connexion. Vérifiez le code, votre connexion et l’activation de la connexion rapide sur le serveur, puis réessayez."
            }
        }
    }
}
