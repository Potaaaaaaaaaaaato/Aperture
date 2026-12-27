import ApertureCore
import SwiftUI

private enum AppTab: Hashable { case home, movies, series, favorites, search, settings }

struct MainView: View {
    let client: JellyfinClient
    @State private var selected = AppTab.home
    @State private var playback: PlaybackRequest?
    @State private var libraryTypes: Set<String>?
    @StateObject private var favorites = FavoritesModel()
    @StateObject private var playbackUpdates = PlaybackUpdatesModel()
    @StateObject private var homeActions = HomeContentActions()
    @Environment(\.scenePhase) private var scenePhase
    @State private var wasBackgrounded = false

    var body: some View {
        TabView(selection: $selected) {
            NavigationStack { CatalogueView(client: client, title: "Accueil", types: "Movie,Series", home: true) }
                .tabItem { Text("Accueil") }.tag(AppTab.home)
            if libraryTypes == nil || libraryTypes?.contains("movies") == true {
                NavigationStack { CatalogueView(client: client, title: "Films", types: "Movie") }
                    .tabItem { Text("Films") }.tag(AppTab.movies)
            }
            if libraryTypes == nil || libraryTypes?.contains("tvshows") == true {
                NavigationStack { CatalogueView(client: client, title: "Séries", types: "Series") }
                    .tabItem { Text("Séries") }.tag(AppTab.series)
            }
            NavigationStack { CatalogueView(client: client, title: "Favoris", types: "Movie,Series", favoritesOnly: true) }
                .tabItem { Text("Favoris") }.tag(AppTab.favorites)
            NavigationStack { SearchView(client: client) }
                .tabItem { Text("Recherche") }.tag(AppTab.search)
            NavigationStack { SettingsView { playback = .sample } }
                .tabItem { Text("Paramètres") }.tag(AppTab.settings)
        }
        .background(ApertureStyle.background)
        .environmentObject(favorites)
        .environmentObject(playbackUpdates)
        .environmentObject(homeActions)
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { wasBackgrounded = true }
            if phase == .active, wasBackgrounded {
                wasBackgrounded = false
                playbackUpdates.returnedFromBackground()
            }
        }
        .fullScreenCover(item: $playback) { request in PlayerScreen(request: request, client: client) }
        .task {
            homeActions.configure(session: await client.session)
            if let libraries = try? await client.libraries() { libraryTypes = Set(libraries.compactMap(\.CollectionType)) }
        }
    }
}

struct CatalogueView: View {
    let client: JellyfinClient
    let title: String
    let types: String
    var home = false
    var favoritesOnly = false
    @EnvironmentObject private var favorites: FavoritesModel
    @EnvironmentObject private var playbackUpdates: PlaybackUpdatesModel
    @EnvironmentObject private var homeActions: HomeContentActions
    @State private var visible = false
    @StateObject private var model = CatalogueModel()
    @State private var selectedGenreID: String?
    @State private var revision = 0
    @State private var genresRevision = 0
    @State private var retryTask: Task<Void, Never>?

    private var query: CatalogueModel.Query { .init(types: types, genreID: selectedGenreID, home: home, favoritesOnly: favoritesOnly) }
    private var selectedGenre: MediaItem? { model.genres.first { $0.id == selectedGenreID } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: ApertureStyle.sectionGap) {
                if !home && !favoritesOnly { genreSelector }
                if model.items.isEmpty && (!home || model.resume.isEmpty) {
                    if model.busy || (home && model.resumeState.request != nil) { ProgressView("Chargement de votre bibliothèque…").frame(maxWidth: .infinity, minHeight: 420) }
                    else if let error = model.error {
                        StatusView(title: "Bibliothèque indisponible", message: error) { revision += 1 }
                    } else {
                        StatusView(title: favoritesOnly ? "Aucun favori" : "Aucun contenu", message: favoritesOnly ? "Ajoutez des films ou des séries avec le cœur sur leur fiche pour les retrouver ici." : (selectedGenreID == nil ? "Aucun contenu disponible dans cette section." : "Aucun contenu disponible pour ce genre."))
                    }
                    if home { resumeRefreshError }
                } else if home {
                    if !model.resume.isEmpty { shelf("Reprendre", items: model.resume) }
                    resumeRefreshError
                    let movies = model.items.filter { $0.Type == "Movie" }
                    let series = model.items.filter { $0.Type == "Series" }
                    if !movies.isEmpty { shelf("Films ajoutés récemment", items: movies) }
                    if !series.isEmpty { shelf("Séries ajoutées récemment", items: series) }
                    if let error = homeActions.error { Text(error).font(.callout).foregroundStyle(.secondary) }
                    if !homeActions.hidden.isEmpty {
                        Button("Réafficher les contenus masqués (\(homeActions.hidden.count))") { homeActions.restoreHidden() }
                    }
                    if let error = model.error { Text(error).font(.callout).foregroundStyle(.secondary) }
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 190, maximum: 220), spacing: 36)], alignment: .leading, spacing: 40) {
                        Section {
                            ForEach(model.items) { item in card(item) }
                        } footer: {
                            if let error = model.error {
                                VStack(spacing: 18) {
                                    Text(error).font(.callout).foregroundStyle(.secondary)
                                    Button("Réessayer") {
                                        retryTask = Task { await model.loadMore(client: client, query: query, retry: true) }
                                    }
                                }.frame(maxWidth: .infinity).padding(.vertical, 24)
                            } else if model.pagination.hasMore {
                                ProgressView()
                                    .frame(maxWidth: .infinity).padding(.vertical, 24)
                                    .task(id: model.pagination.nextStart) { await model.loadMore(client: client, query: query) }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, ApertureStyle.pageInset)
            .padding(.vertical, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ApertureStyle.background)
        .task(id: LoadKey(genreID: selectedGenreID, revision: revision, favoritesRevision: favoritesOnly ? favorites.revision : 0)) {
            await model.loadInitial(client: client, query: query, retry: revision > 0 || favoritesOnly)
        }
        .task(id: genresRevision) { if !home && !favoritesOnly { await model.loadGenres(client: client, types: types) } }
        .task(id: HomeRefreshKey(revision: home ? playbackUpdates.revision : 0, visible: home && visible)) {
            guard home, visible else { return }
            await playbackUpdates.waitForReports()
            guard !Task.isCancelled else { return }
            await model.refreshResume(client: client, revision: playbackUpdates.revision)
        }
        .onAppear { visible = true }
        .onDisappear { visible = false; retryTask?.cancel() }
        .navigationDestination(for: MediaItem.self) { item in DetailView(item: item, client: client) }
    }

    @ViewBuilder
    private var resumeRefreshError: some View {
        if let error = model.resumeState.error {
            Text(error).font(.callout).foregroundStyle(.secondary)
            Button("Réessayer la reprise de lecture") {
                retryTask = Task {
                    await playbackUpdates.waitForReports()
                    await model.refreshResume(client: client, revision: playbackUpdates.revision, force: true)
                }
            }
        }
    }

    private struct HomeRefreshKey: Hashable { let revision: Int; let visible: Bool }

    private struct LoadKey: Hashable { let genreID: String?; let revision: Int; let favoritesRevision: Int }

    private var genreSelector: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 24) {
                Text("Genre").font(.callout).foregroundStyle(.secondary)
                Menu {
                    Button { selectedGenreID = nil } label: {
                        if selectedGenreID == nil { Label("Tous les genres", systemImage: "checkmark") }
                        else { Text("Tous les genres") }
                    }
                    ForEach(model.genres) { genre in
                        Button { selectedGenreID = genre.id } label: {
                            if selectedGenreID == genre.id { Label(genre.title, systemImage: "checkmark") }
                            else { Text(genre.title) }
                        }
                    }
                } label: {
                    HStack(spacing: 16) {
                        Text(selectedGenre?.title ?? "Tous les genres")
                        Image(systemName: "chevron.down").font(.callout)
                    }
                }
                if selectedGenreID != nil {
                    Button("Tous les genres") { selectedGenreID = nil }
                }
            }
            if let error = model.genresError {
                HStack(spacing: 20) {
                    Text(error).font(.callout).foregroundStyle(.secondary)
                    Button("Réessayer") { genresRevision += 1 }
                }
            }
        }
        // The entire band participates in directional focus, including its
        // empty right-hand space beneath the centred native tab bar.
        .frame(maxWidth: .infinity, alignment: .leading)
        .focusSection()
    }

    private func card(_ item: MediaItem) -> some View {
        NavigationLink(value: item) { PosterCard(item: item, client: client) }
            .buttonStyle(PosterButtonStyle())
    }

    @ViewBuilder
    private func shelf(_ title: String, items: [MediaItem]) -> some View {
        let visibleItems = items.filter { !homeActions.hidden.contains($0.id) }
        if !visibleItems.isEmpty {
            HomeShelf(title: title, items: visibleItems, client: client)
        }
    }
}

struct PosterCard: View {
    let item: MediaItem
    let client: JellyfinClient
    var body: some View {
        VStack(alignment: .leading, spacing: ApertureStyle.posterCaptionSpacing) {
            ArtworkView(item: item, client: client)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                // Keep the native lift without the highlighted plate or a custom ring.
                .hoverEffect(.lift)
            VStack(alignment: .leading, spacing: 8) {
                Text(item.title).font(.system(size: 23, weight: .medium)).lineLimit(2)
                if let year = item.ProductionYear { Text(String(year)).font(.system(size: 20)).foregroundStyle(.secondary) }
            }
        }
        .frame(width: ApertureStyle.posterWidth, alignment: .leading)
    }
}

struct PosterButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.primary)
            .padding(8)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct DetailView: View {
    let item: MediaItem
    let client: JellyfinClient
    @State private var complete: MediaItem?
    @State private var error: String?
    @State private var playback: PlaybackRequest?
    @EnvironmentObject private var favorites: FavoritesModel
    @EnvironmentObject private var playbackUpdates: PlaybackUpdatesModel
    @State private var favoriteError: String?
    @FocusState private var favoriteFocused: Bool

    private var content: MediaItem { complete ?? item }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 40) {
                HStack(alignment: .top, spacing: 60) {
                    ArtworkView(item: content, client: client, width: 280).clipShape(RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 25) {
                        Text(content.title).font(.system(size: 56, weight: .bold))
                        HStack(spacing: 18) {
                            if let year = content.ProductionYear { Text(String(year)) }
                            if let rating = content.OfficialRating { Text(rating) }
                            if let ticks = content.RunTimeTicks { Text("\(ticks / 600_000_000) min") }
                        }.font(.callout).foregroundStyle(.secondary)
                        HStack(spacing: 25) {
                            if content.Type != "Series" {
                                Button(content.resumeSeconds > 0 ? "Reprendre" : "Lecture", systemImage: "play.fill") {
                                    playback = .jellyfin(content, start: content.resumeSeconds)
                                }
                                if content.resumeSeconds > 0 {
                                    Button("Depuis le début", systemImage: "arrow.counterclockwise") {
                                        playback = .jellyfin(content, start: 0)
                                    }
                                    .labelStyle(.titleAndIcon)
                                }
                            }
                            if content.Type == "Movie" || content.Type == "Series" {
                                favoriteButton
                            }
                        }
                        .padding(.top, 12)
                        if let overview = content.Overview, !overview.isEmpty {
                            InlineOverview(text: overview)
                        }
                        if let favoriteError { Text(favoriteError).font(.callout).foregroundStyle(.secondary) }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
                if content.Type == "Series" {
                    SeriesEpisodesView(seriesID: content.id, client: client) { episode in
                        playback = .jellyfin(episode, start: episode.resumeSeconds)
                    }
                    .id(content.id)
                }
                if let error { Text(error).foregroundStyle(.secondary) }
            }
            .padding(ApertureStyle.pageInset)
        }
        .background(ApertureStyle.background)
        .task { await refresh() }
        .fullScreenCover(item: $playback, onDismiss: {
            Task {
                await playbackUpdates.waitForReports()
                guard !Task.isCancelled else { return }
                await refresh()
            }
        }) { request in
            PlayerScreen(request: request, client: client, onPlaybackClosed: { reporting in
                playbackUpdates.playbackClosed(reporting: reporting)
            })
        }
    }

    private var favoriteButton: some View {
        let selected = favorites.contains(content)
        return Button {
            favoriteError = nil
            Task { @MainActor in
                do { try await favorites.toggle(content, client: client) }
                catch { favoriteError = "Le favori n’a pas pu être enregistré. \(AppModel.message(error))" }
            }
        } label: {
            Image(systemName: selected ? "heart.fill" : "heart")
                .opacity(selected ? 0 : 1)
        }
        .buttonStyle(.automatic)
        .focused($favoriteFocused)
        .overlay {
            if selected {
                // Keep the favorite color outside the native label's focus tint.
                Image(systemName: "heart.fill")
                    .foregroundStyle(.red)
                    .scaleEffect(favoriteFocused ? 1.1 : 1)
                    .animation(.easeOut(duration: 0.15), value: favoriteFocused)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .disabled(favorites.saving.contains(content.id))
        .accessibilityLabel(selected ? "Retirer des favoris" : "Ajouter aux favoris")
        .accessibilityValue(selected ? "En favori" : "Non favori")
    }

    private func refresh() async {
        do {
            let requestedRevision = favorites.revision
            let refreshed = try await client.item(item.id)
            try Task.checkCancellation()
            favorites.reconcile(refreshed, requestedAt: requestedRevision)
            complete = refreshed
        } catch { if !Task.isCancelled { self.error = AppModel.message(error) } }
    }
}

struct SearchView: View {
    let client: JellyfinClient
    @State private var query = ""
    @State private var items: [MediaItem] = []
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 35) {
                if busy { ProgressView() }
                if let error { Text(error).foregroundStyle(.secondary) }
                if !busy && !query.isEmpty && items.isEmpty && error == nil { Text("Aucun résultat").foregroundStyle(.secondary) }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 210), spacing: 30)], spacing: 35) {
                    ForEach(items) { item in
                        NavigationLink(value: item) { PosterCard(item: item, client: client) }.buttonStyle(PosterButtonStyle())
                    }
                }
            }.padding(ApertureStyle.pageInset)
        }
        .background(ApertureStyle.background)
        .searchable(text: $query, prompt: "Rechercher un film, une série ou ce qui vous passe par la tête")
        .task(id: query) {
            let submitted = query.trimmingCharacters(in: .whitespacesAndNewlines)
            items = []; error = nil
            guard !submitted.isEmpty else { busy = false; return }
            busy = true
            do {
                try await Task.sleep(for: .milliseconds(300))
                let result = try await client.items(search: submitted)
                try Task.checkCancellation()
                items = result.Items
                busy = false
            } catch { if !Task.isCancelled { self.error = AppModel.message(error); busy = false } }
        }
        .navigationDestination(for: MediaItem.self) { item in DetailView(item: item, client: client) }
    }
}

struct SettingsView: View {
    @AppStorage(AppAppearance.storageKey) private var appearance: AppAppearance = .dark
    @EnvironmentObject private var app: AppModel
    let playSample: () -> Void
    @State private var confirmLogout = false

    private enum Choice: String, Identifiable {
        case appearance, audio, subtitleLanguage, subtitleMode, subtitleSize, recap, intro, outro, quality
        var id: String { rawValue }
    }
    @State private var choice: Choice?
    @FocusState private var focusedChoice: Choice?
    @FocusState private var demoFocused: Bool
    @FocusState private var logoutFocused: Bool
    private let languages = [("", "Selon le compte Jellyfin"), ("fr", "Français"), ("en", "Anglais"), ("de", "Allemand"), ("es", "Espagnol"), ("it", "Italien"), ("ja", "Japonais"), ("pt", "Portugais")]
    private func languageLabel(_ code: String) -> String { languages.first { $0.0 == code }?.1 ?? code }

    private func choiceRow(_ title: String, value: String, choice: Choice) -> some View {
        Button { self.choice = choice } label: {
            HStack {
                Text(title).foregroundColor(focusedChoice == choice ? .black : Color.primary)
                Spacer()
                Text(value).foregroundColor(focusedChoice == choice ? .black.opacity(0.65) : Color.primary.opacity(0.6))
                Image(systemName: "chevron.right").font(.callout)
                    .foregroundColor(focusedChoice == choice ? .black.opacity(0.65) : Color.primary.opacity(0.6))
            }
        }
        .focused($focusedChoice, equals: choice)
    }

    var body: some View {
        Form {
            Section("Apparence") {
                choiceRow("Thème", value: appearance.label, choice: .appearance)
            }
            Section {
                SettingsToggleRow(title: "Zoom automatique 4:3 → 16:9", isOn: $app.preferences.autoZoomFourByThree)
                choiceRow("Langue audio préférée", value: languageLabel(app.preferences.audioLanguage), choice: .audio)
                choiceRow("Débit maximal", value: app.preferences.quality.label, choice: .quality)
            } header: { Text("Lecture") } footer: {
                Text("Réglages propres à ce compte et à ce serveur sur cette Apple TV. Une langue audio indisponible conserve le choix Jellyfin. Les changements s’appliquent à la prochaine lecture. Le plafond de débit est demandé à Jellyfin ; la vidéo reste limitée à 1080p. Aucune mesure automatique du réseau.")
            }
            Section {
                choiceRow("Mode", value: app.preferences.subtitleMode.label, choice: .subtitleMode)
                choiceRow("Langue préférée", value: languageLabel(app.preferences.subtitleLanguage), choice: .subtitleLanguage)
                    .disabled(app.preferences.subtitleMode == .off || app.preferences.subtitleMode == .server)
                choiceRow("Taille du texte", value: app.preferences.subtitleSize.label, choice: .subtitleSize)
            } header: { Text("Sous-titres") } footer: {
                Text("Les modes Activés et Forcés utilisent la langue choisie ici, ou celle du compte Jellyfin. À défaut, ils utilisent la langue des sous-titres sélectionnés par le serveur, puis celle de l’audio. Aucun sous-titre n’est activé dans une autre langue. La taille concerne le texte, pas les sous-titres incrustés ou bitmap.")
            }
            Section {
                SettingsToggleRow(title: "Lire automatiquement l’épisode suivant", isOn: $app.preferences.autoplayNextEpisode)
                choiceRow("Récapitulatifs", value: app.preferences.recapSkip.label, choice: .recap)
                choiceRow("Introductions", value: app.preferences.introSkip.label, choice: .intro)
                choiceRow("Génériques de fin", value: app.preferences.outroSkip.label, choice: .outro)
            } header: { Text("Épisodes et sauts") } footer: {
                Text("Les sauts utilisent uniquement les repères valides du serveur. Un segment est passé automatiquement une seule fois par lecture. Passer le générique ne lance pas l’épisode suivant : ce choix reste indépendant.")
            }
            Section {
                SettingsToggleRow(title: "Afficher les informations de lecture", isOn: $app.preferences.showDiagnostics)
            } header: { Text("Diagnostic") } footer: {
                Text("Mode de lecture, codecs, définition et décodage, lorsque les commandes du lecteur sont visibles. Relevé ponctuel, sans mesure du réseau, du processeur ou de la mémoire.")
            }
            Section("Compte et serveur") {
                if let session = app.session {
                    LabeledContent("Compte", value: session.user.Name ?? "Compte Jellyfin")
                    LabeledContent("Serveur", value: session.server.url.host ?? "Serveur Jellyfin")
                }
                Button { confirmLogout = true } label: {
                    Text("Se déconnecter").foregroundColor(logoutFocused ? .black : Color.primary)
                }
                .focused($logoutFocused)
                if let error = app.error { Text(error).font(.callout).foregroundStyle(.secondary) }
            }
            if let client = app.client {
                Section("Connexion rapide") {
                    NavigationLink("Connecter une autre application") {
                        AuthorizeQuickConnectView(client: client)
                    }
                }
            }
            Section("À propos") {
                Text("Aperture \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") · Client Jellyfin pour Apple TV").foregroundStyle(.secondary)
                Button(action: playSample) {
                    Label("Lire la vidéo de démonstration", systemImage: "play.rectangle")
                        .foregroundColor(demoFocused ? .black : Color.primary)
                }
                .focused($demoFocused)
                NavigationLink("Crédits et licences") { ApplicationCreditsView() }
            }
        }
        .background(ApertureStyle.background)
        .sheet(item: $choice) { selection in
            switch selection {
            case .appearance:
                SettingsChoiceSheet(title: "Thème", options: AppAppearance.allCases.map { ($0, $0.label) }, selection: $appearance)
            case .audio:
                SettingsChoiceSheet(title: "Langue audio préférée", options: languages, selection: $app.preferences.audioLanguage)
            case .subtitleLanguage:
                SettingsChoiceSheet(title: "Langue des sous-titres", options: languages, selection: $app.preferences.subtitleLanguage)
            case .subtitleMode:
                SettingsChoiceSheet(title: "Sous-titres", options: PlaybackPreferences.SubtitleMode.allCases.map { ($0, $0.label) }, selection: $app.preferences.subtitleMode)
            case .subtitleSize:
                SettingsChoiceSheet(title: "Taille des sous-titres", options: PlaybackPreferences.SubtitleSize.allCases.map { ($0, $0.label) }, selection: $app.preferences.subtitleSize)
            case .recap:
                SettingsChoiceSheet(title: "Récapitulatifs", options: PlaybackPreferences.SkipMode.allCases.map { ($0, $0.label) }, selection: $app.preferences.recapSkip)
            case .intro:
                SettingsChoiceSheet(title: "Introductions", options: PlaybackPreferences.SkipMode.allCases.map { ($0, $0.label) }, selection: $app.preferences.introSkip)
            case .outro:
                SettingsChoiceSheet(title: "Génériques de fin", options: PlaybackPreferences.SkipMode.allCases.map { ($0, $0.label) }, selection: $app.preferences.outroSkip)
            case .quality:
                SettingsChoiceSheet(title: "Débit maximal", options: PlaybackPreferences.Quality.allCases.map { ($0, $0.label) }, selection: $app.preferences.quality)
            }
        }
        .confirmationDialog("Se déconnecter de Jellyfin ?", isPresented: $confirmLogout, titleVisibility: .visible) {
            Button("Se déconnecter", role: .destructive) { Task { await app.logout() } }
        }
    }
}

private struct SettingsChoiceSheet<Value: Hashable>: View {
    let title: String
    let options: [(Value, String)]
    @Binding var selection: Value
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text(title).font(.title2.bold()).padding(.top, 30)
            List {
                ForEach(options, id: \.0) { option in
                    Button { selection = option.0; dismiss() } label: {
                        HStack {
                            Text(option.1)
                            Spacer()
                            Image(systemName: "checkmark").opacity(selection == option.0 ? 1 : 0)
                        }
                    }
                    .accessibilityValue(selection == option.0 ? "Sélectionné" : "")
                }
            }
            .scrollClipDisabled()
            Button("Terminé") { dismiss() }.padding(.bottom, 30)
        }
        .padding(.horizontal, 40)
        .frame(width: 900, height: 720)
        .padding(.horizontal, 20)
        .onExitCommand { dismiss() }
    }
}

/// Native list button with explicit contrast for both title and state on tvOS.
private struct SettingsToggleRow: View {
    let title: String
    @Binding var isOn: Bool
    @FocusState private var focused: Bool
    var body: some View {
        Button { isOn.toggle() } label: {
            HStack {
                Text(title).foregroundColor(focused ? .black : Color.primary)
                Spacer()
                Text(isOn ? "Activé" : "Désactivé")
                    .foregroundColor(focused ? .black.opacity(0.65) : Color.primary.opacity(0.6))
            }
        }
        .focused($focused)
        .accessibilityValue(isOn ? "Activé" : "Désactivé")
        .accessibilityHint("Appuyez pour changer ce réglage")
    }
}

/// Keep the entire synopsis in the detail page. Short focus targets let the
/// native tvOS scroll view reveal every part with the Siri Remote, even when
/// Jellyfin supplies a single paragraph taller than the screen.
private struct InlineOverview: View {
    let text: String

    private var paragraphs: [[String]] {
        text.components(separatedBy: .newlines).filter { !$0.isEmpty }.map { paragraph in
            var chunks: [String] = []
            var remainder = paragraph[...]
            while remainder.count > 420 {
                let limit = remainder.index(remainder.startIndex, offsetBy: 420)
                let end = remainder[..<limit].lastIndex(where: { $0.isWhitespace }) ?? limit
                chunks.append(String(remainder[..<end]))
                remainder = remainder[end...].drop(while: { $0.isWhitespace })
            }
            if !remainder.isEmpty { chunks.append(String(remainder)) }
            return chunks
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, chunks in
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(chunks.enumerated()), id: \.offset) { _, chunk in
                        Text(chunk)
                            .font(.body).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .focusable()
                            .focusEffectDisabled()
                    }
                }
            }
        }
    }
}
