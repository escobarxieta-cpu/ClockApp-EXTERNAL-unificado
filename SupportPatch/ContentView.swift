import SwiftUI
import UIKit

struct ContentView: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var tabNavigation: AppTabNavigationState

    init() {
        _tabNavigation = State(initialValue: AppTabNavigationState())
    }

    var body: some View {
        Group {
            if horizontalSizeClass == .regular {
                regularLayout
            } else {
                compactLayout
            }
        }
        .tint(AppTheme.accent)
        .imageScale(.small)
        .onAppear {
            tabNavigation.reconcileSelection(with: featureVisibility)
        }
    }

    private var compactLayout: some View {
        TabView(selection: tabSelection) {
            ForEach(featureVisibility.visibleSections) { section in
                sectionContent(section)
                    .tabItem {
                        CompactTabLabel(
                            title: language.text(section.titleKey),
                            systemImage: section.systemImage
                        )
                    }
                    .tag(section.rawValue)
            }
        }
    }

    private var regularLayout: some View {
        NavigationSplitView {
            List {
                ForEach(featureVisibility.visibleSections) { section in
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            tabNavigation.select(section.rawValue)
                        }
                    } label: {
                        Label(language.text(section.titleKey), systemImage: section.systemImage)
                            .fontWeight(section.rawValue == tabNavigation.selectedTab ? .semibold : .regular)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(
                        section.rawValue == tabNavigation.selectedTab
                            ? AppTheme.accent.opacity(0.14)
                            : Color.clear
                    )
                    .accessibilityAddTraits(
                        section.rawValue == tabNavigation.selectedTab ? .isSelected : []
                    )
                }
            }
            .navigationTitle("EDGAR STORE")
            .navigationSplitViewColumnWidth(min: 210, ideal: 240, max: 300)
        } detail: {
            sectionContent(selectedVisibleSection)
                .id(selectedVisibleSection.rawValue)
        }
        .navigationSplitViewStyle(.balanced)
    }

    @ViewBuilder
    private func sectionContent(_ section: AppSection) -> some View {
        switch section {
        case .home:
            DashboardView()
        case .settings:
            SettingsView()
        }
    }

    private var tabSelection: Binding<Int> {
        Binding(
            get: { tabNavigation.selectedTab },
            set: { tabNavigation.select($0) }
        )
    }

    private var featureVisibility: FeatureVisibility {
        FeatureVisibility()
    }

    private var selectedVisibleSection: AppSection {
        guard let section = AppSection(rawValue: tabNavigation.selectedTab),
              featureVisibility.isVisible(section) else {
            return .home
        }
        return section
    }
}

private struct CompactTabLabel: View {
    let title: String
    let systemImage: String

    @ViewBuilder
    var body: some View {
        if let image = UIImage(
            systemName: systemImage,
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .medium)
        )?.withRenderingMode(.alwaysTemplate) {
            Image(uiImage: image)
        } else {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .medium))
        }
        Text(title)
    }
}

private extension AppSection {
    var titleKey: String {
        switch self {
        case .home: return "tab.home"
        case .settings: return "settings.title"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .settings: return "gearshape.2.fill"
        }
    }
}

// MARK: - DashboardView
private struct DashboardView: View {
    @Environment(\.appLanguage) private var language
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    BrandHeaderView(
                        logoSize: 70,
                        title: "𝐄𝐃𝐆𝐀𝐑 𝐒𝐓𝐎𝐑𝐄"
                    )
                        .padding(.horizontal, AppTheme.pageInset)
                        .padding(.top, 4)
                    deviceSection
                    VStack(spacing: 12) {
                        FreeFireGameEntryView(game: .max)
                        FreeFireGameEntryView(game: .regular)
                        FreeFireGameEntryView(game: .capCut)
                    }
                }
                .padding(.vertical, 8)
            }
            .background {
                ZStack {
                    NeonBackdrop()
                    FallingRedParticlesBackdrop()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .tint(AppTheme.accent)
        }
    }

    private var deviceSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(language.text("dashboard.device_status"))
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.accentSoft)
                .textCase(.uppercase)

            DashboardStatusRow(
                title: language.text("dashboard.hardware_model"),
                value: AppInfo.displayMachineName,
                systemImage: "iphone",
                tint: AppTheme.accent
            )
            DashboardStatusRow(
                title: language.text("settings.ios_version"),
                value: "iOS \(AppInfo.osVersion) (\(AppInfo.osBuild))",
                systemImage: "info.circle.fill",
                tint: AppTheme.accent
            )
            DashboardStatusRow(
                title: language.text("settings.exploit_compatibility"),
                value: language.text(appState.isSupported ? "settings.supported" : "settings.exploit_unverified"),
                systemImage: appState.isSupported ? "checkmark.seal.fill" : "exclamationmark.triangle.fill",
                tint: appState.isSupported ? AppTheme.accent : .orange
            )

            if appState.kernelExploitApplicable && AppInfo.versionTuple.major < 26 {
                DashboardStatusRow(
                    title: language.text("dashboard.kernel_status"),
                    value: language.text(appState.kernelExploitRunning
                        ? "dashboard.kernel_running"
                        : (appState.exploitStatus.isSuccess ? "dashboard.kernel_active" : "dashboard.kernel_inactive")),
                    systemImage: appState.exploitStatus.isSuccess ? "bolt.fill" : "bolt.slash.fill",
                    tint: appState.exploitStatus.isSuccess ? .green : .secondary
                )
            }
        }
        .padding(.horizontal, AppTheme.pageInset)
    }
}

private struct DashboardStatusRow: View {
    let title: String
    let value: String
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(spacing: 10) {
            AppRowIcon(systemName: systemImage, tint: tint, symbolSize: 15, frameSize: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint == AppTheme.accent ? Color.primary : tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 0)
        }
        .settingsOptionCardContent()
    }
}

private extension FreeFireGame {
    var scheme: String {
        switch self {
        case .max: return "freefiremax"
        case .regular: return "freefire"
        case .capCut: return "com.googleusercontent.apps.753696289953-c71g0mbsqjtrtdgf1ov874fpru7f22g6"
        }
    }

    var titleKey: String {
        switch self {
        case .max: return "freefire.title"
        case .regular: return "freefire.title_regular"
        case .capCut: return "capcut.title"
        }
    }

    var artworkName: String {
        switch self {
        case .max: return "FreeFireMax"
        case .regular: return "FreeFire"
        case .capCut: return ""
        }
    }

    var logoURL: String {
        "https://play-lh.googleusercontent.com/M78HyakHaxKrjoeqYx41E9DXfVYYtx67nvc7Ks4G4zFQeaAJdGCi8gzzGSrHIwlrmnJS6zD9S4fAXqdEwfuHQAQ=w480-h960"
    }

    var aimProjectNames: [String] {
        switch self {
        case .max: return [
                "Aim Neck", "Aim Chest", "Aim Drag", "Aim Đầu",
                "Aim Cuello 95", "Aim Pecho 95", "Aim Cabeza 95", "Aim Drag 95"
            ]
        case .regular: return [
                "Aim Body Free Fire", "Aim Drag Free Fire", "Aim Neck Free Fire", "Aim Head Free Fire", "Unlock FPS 144",
                "Aim Cuello 95 Free Fire", "Aim Pecho 95 Free Fire", "Aim Cabeza 95 Free Fire", "Aim Drag 95 Free Fire"
            ]
        case .capCut: return ["CapCut Pro"]
        }
    }

    var locationProjectNames: [String] {
        switch self {
        case .max: return ["Súng Trắng", "Chạm Đỏ"]
        case .regular: return [
                "Chams + Holo tím",
                "Chams Không màu",
                "ChamsKhongMau",
                "Định vị blue",
                "DinhViBlue",
                "Định Vị"
            ]
        case .capCut: return []
        }
    }

    var skinProjectNames: [String] {
        switch self {
        case .max: return []
        case .regular: return ["Mod Skin Gojo"]
        case .capCut: return []
        }
    }

    var openGameKey: String {
        switch self {
        case .max: return "freefire.open_game"
        case .regular: return "freefire.open_game_regular"
        case .capCut: return "capcut.open"
        }
    }

    var bundleIDs: [String] {
        switch self {
        case .max: return ["com.dts.freefiremax"]
        case .regular: return ["com.dts.freefireth"]
        case .capCut: return ["com.lemon.lvoverseas"]
        }
    }

    /// Only true when the target app is actually installed on the device.
    func canOpen() -> Bool {
        bundleIDs.contains(where: Self.isBundleInstalled)
    }

    static func isBundleInstalled(_ bundleID: String) -> Bool {
        if let info = appInfoForBundleID(bundleID) as? [String: Any],
           let found = info["found"] as? NSNumber,
           found.boolValue {
            return true
        }
        return false
    }
}

// MARK: - FreeFireGameEntryView
private struct FreeFireGameEntryView: View {
    @Environment(\.appLanguage) private var language
    let game: FreeFireGame
    @State private var isAvailable: Bool
    @State private var showNotice = false
    @State private var showUnavailableNotice = false
    @State private var navigateToPatch = false

    init(game: FreeFireGame) {
        self.game = game
        _isAvailable = State(initialValue: game.canOpen())
    }

    var body: some View {
        Button {
            let currentlyAvailable = game.canOpen()
            isAvailable = currentlyAvailable
            guard currentlyAvailable else {
                showUnavailableNotice = true
                return
            }
            if game == .max || game == .regular {
                showNotice = true
            } else {
                navigateToPatch = true
            }
        } label: {
            VStack(spacing: 10) {
                FreeFireArtwork(game: game, size: 68)
                Text(language.text(game.titleKey))
                    .font(.headline)
                    .foregroundStyle(isAvailable ? .primary : .secondary)
                    .textCase(.uppercase)
                if !isAvailable {
                    Text(language.text("dashboard.unavailable"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Label(language.text("freefire.open_panel"), systemImage: "arrow.up.right.square.fill")
                    .font(.caption.weight(.black))
                    .tracking(1.1)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(AppTheme.accent.opacity(0.86), in: Capsule())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background { SettingsOptionCardSurface(radius: 18) }
            .opacity(isAvailable ? 1 : 0.7)
        }
        .buttonStyle(RedPulseButtonStyle(cornerRadius: 18))
        .navigationDestination(isPresented: $navigateToPatch) {
            FreeFirePatchView(game: game)
        }
        .alert(language.text("freefire.notice_title"), isPresented: $showNotice) {
            Button(language.text("freefire.notice_confirm")) {
                navigateToPatch = true
            }
        } message: {
            Text(language.text("freefire.notice_message"))
        }
        .alert(language.text("dashboard.unavailable"), isPresented: $showUnavailableNotice) {
            Button(language.text("freefire.notice_confirm"), role: .cancel) {}
        } message: {
            Text(language.text("dashboard.app_missing_message"))
        }
        .tint(AppTheme.accent)
        .padding(.horizontal, 16)
        .padding(.top, 0)
        .onAppear {
            isAvailable = game.canOpen()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            isAvailable = game.canOpen()
        }
    }
}

// MARK: - FreeFirePatchView
private struct FreeFirePatchView: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.openURL) private var openURL
    let game: FreeFireGame
    @StateObject private var store: PatchProjectStore
    @State private var selectedSegment = 0
    @State private var isLoading = true
    @State private var loadError: String?
    @State private var isGameAvailable: Bool

    init(game: FreeFireGame) {
        self.game = game
        _store = StateObject(wrappedValue: PatchProjectStore(game: game))
        _isGameAvailable = State(initialValue: game.canOpen())
    }

    // MARK: - Hàm lấy danh sách item
    private var aimItems: [PatchLibraryItem] {
        var matchedIDs = Set<UUID>()
        return game.aimProjectNames.compactMap { name in
            let acceptedNames = aimNameAliases(for: name)
            // Prefer the package file name: the Pose bundles keep their own
            // embedded name, so the file is what tells Pose01 and Pose05 apart.
            let byFileName = store.items.first(where: { item in
                acceptedNames.contains(
                    normalizedPatchName(item.packageURL.deletingPathExtension().lastPathComponent)
                )
            })
            let byProjectName = store.items.first(where: { item in
                acceptedNames.contains(normalizedPatchName(item.project?.name ?? ""))
            })
            guard let item = byFileName ?? byProjectName,
                  matchedIDs.insert(item.id).inserted else {
                return nil
            }
            return item
        }
    }

    private func normalizedPatchName(_ name: String) -> String {
        name.folding(
            options: [.caseInsensitive, .diacriticInsensitive],
            locale: Locale(identifier: "en_US_POSIX")
        )
        .filter { $0.isLetter || $0.isNumber }
    }

    private func aimNameAliases(for name: String) -> Set<String> {
        let normalized = normalizedPatchName(name)
        var aliases: Set<String> = [normalized]
        if normalized == "aimdau" { aliases.insert("aimhead") }
        if normalized == "aimhead" { aliases.insert("aimdau") }
        return aliases
    }

    private var aimToggleGroup: PatchToggleGroup {
        game == .max ? .aimMax : .aimFreeFire
    }

    private func setPatchEnabled(
        _ enabled: Bool,
        for item: PatchLibraryItem,
        group: PatchToggleGroup,
        displayName: String
    ) {
        let currentlyAvailable = game.canOpen()
        isGameAvailable = currentlyAvailable
        guard currentlyAvailable else { return }
        let actionKey = enabled ? "patch.loading.activate" : "patch.loading.deactivate"
        let operationTitle = "\(language.text(actionKey)) \(displayName.uppercased(with: language.locale))"
        store.setEnabled(enabled, for: item, group: group, operationTitle: operationTitle)
    }

    private var locationItems: [PatchLibraryItem] {
        let names = game.locationProjectNames
        var seen: Set<UUID> = []
        return names.compactMap { name in
            guard let match = store.items.first(where: { item in
                let currentName = item.project?.name ?? item.packageURL.deletingPathExtension().lastPathComponent
                let normalizedName = currentName.lowercased()
                let aliasSet = [name.lowercased(), name.replacingOccurrences(of: " ", with: "").lowercased()]
                return aliasSet.contains(normalizedName)
                    || normalizedName == name.lowercased().replacingOccurrences(of: " ", with: "")
                    || normalizedName == "chamskhongmau"
                    || normalizedName == "dinhviblue"
            }) else { return nil }
            if seen.insert(match.id).inserted { return match }
            return nil
        }
    }

    // MARK: - Display Name
    private func aimDisplayName(for item: PatchLibraryItem) -> String {
        let name = item.project?.name ?? item.packageURL.deletingPathExtension().lastPathComponent
        // Display labels only — the internal project names stay untouched.
        switch normalizedPatchName(item.packageURL.deletingPathExtension().lastPathComponent) {
        case "aimcuello95", "aimcuello95freefire": return "Aim Cuello"
        case "aimpecho95", "aimpecho95freefire": return "Aim Pecho"
        case "aimcabeza95", "aimcabeza95freefire": return "Aim Head"
        case "aimdrag95", "aimdrag95freefire": return "Aim Drag"
        default: break
        }
        switch normalizedPatchName(name) {
        case "aimneck", "aimneckfreefire": return language.text("freefire.aim_neck")
        case "aimchest": return language.text("freefire.aim_chest")
        case "aimdrag", "aimdragfreefire": return language.text("freefire.aim_drag")
        case "aimdau", "aimhead": return language.text("freefire.aim_head")
        case "aimbodyfreefire": return language.text("freefire.aim_body")
        case "aimheadfreefire": return language.text("freefire.aim_head")
        case "unlockfps144": return language.text("freefire.unlock_fps_144")
        default: return item.project?.name ?? language.text("freefire.aim_file")
        }
    }

    private func locationDisplayName(for item: PatchLibraryItem) -> String {
        switch item.project?.name ?? item.packageURL.deletingPathExtension().lastPathComponent {
        case "Súng Trắng": return language.text("freefire.white_gun")
        case "Chạm Đỏ": return language.text("freefire.red_touch")
        case "Chams + Holo tím": return language.text("freefire.chams_holo")
        case "Chams Không màu", "ChamsKhongMau": return language.text("freefire.chams_no_color")
        case "Định vị blue", "DinhViBlue": return language.text("freefire.blue_location")
        case "Định Vị": return language.text("freefire.location_main")
        default: return item.project?.name ?? language.text("freefire.location")
        }
    }

    private var skinItems: [PatchLibraryItem] {
        game.skinProjectNames.compactMap { name in
            store.items.first { $0.project?.name == name }
        }
    }

    private func skinDisplayName(for item: PatchLibraryItem) -> String {
        switch item.project?.name ?? item.packageURL.deletingPathExtension().lastPathComponent {
        case "Mod Skin Gojo": return language.text("freefire.gojo")
        default: return item.project?.name ?? language.text("freefire.mod_skin")
        }
    }

    // MARK: - Body
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text(language.text(game.titleKey).uppercased(with: language.locale))
                    .font(.title2.weight(.semibold))
                    .frame(maxWidth: .infinity)
                FreeFireArtwork(game: game, size: 112)
                Text("EDGAR STORE  //  AIM SELECTION")
                    .font(.caption.weight(.black).monospaced())
                    .tracking(1.4)
                    .foregroundStyle(AppTheme.accentSoft)

                if isLoading {
                    ProgressView(language.text("freefire.loading"))
                        .padding(.vertical, 40)
                } else if let error = loadError {
                    Text(error)
                        .foregroundColor(.red)
                        .padding()
                } else {
                    // Nội dung chính
                    if let project = aimItems.first?.project {
                        Text(project.allBundleIdentifiers.joined(separator: ", "))
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    if game != .capCut {
                        Picker(language.text("freefire.patch_type"), selection: $selectedSegment) {
                            Label(language.text("freefire.aim_selection"), systemImage: "scope").tag(0)
                            Label(language.text("freefire.holograms"), systemImage: "location.fill").tag(1)
                            Label(language.text("freefire.mod_skin"), systemImage: "paintbrush.fill").tag(2)
                        }
                        .pickerStyle(.segmented)
                        .textCase(.uppercase)
                        .redGlassPanel(radius: 16)
                    }

                    if game == .capCut {
                        if let item = aimItems.first {
                            PatchToggleCard(title: language.text("capcut.activate_pro"), systemImage: "crown.fill", isOn: Binding(
                                get: { store.isApplied(item) },
                                set: { setPatchEnabled($0, for: item, group: .capCut, displayName: language.text("capcut.activate_pro")) }
                            ), disabled: store.isBusy || !isGameAvailable)
                        }
                    } else if selectedSegment == 0 {
                        if aimItems.isEmpty {
                            VStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(AppTheme.accent)
                                Text(language.text("patch.empty_title"))
                                    .font(.headline)
                                Text(language.text("patch.empty_message"))
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(16)
                            .redGlassPanel(radius: 15)
                        } else {
                            ForEach(aimItems) { item in
                                if item.isLocked {
                                    Button {
                                        store.requestUnlock(for: item)
                                    } label: {
                                        LockedAimPatchCard(title: aimDisplayName(for: item))
                                    }
                                    .buttonStyle(RedPulseButtonStyle(cornerRadius: 15))
                                    .disabled(store.isBusy || !isGameAvailable)
                                } else {
                                PatchToggleCard(title: aimDisplayName(for: item), systemImage: "scope", isOn: Binding(
                                        get: { store.isApplied(item) },
                                        set: { setPatchEnabled($0, for: item, group: aimToggleGroup, displayName: aimDisplayName(for: item)) }
                                    ), disabled: store.isBusy || !isGameAvailable)
                                }
                            }
                        }
                    } else if selectedSegment == 1 {
                        ForEach(locationItems) { item in
                            PatchToggleCard(title: locationDisplayName(for: item), systemImage: "location.fill", isOn: Binding(
                                get: { store.isApplied(item) },
                                set: { setPatchEnabled($0, for: item, group: .location, displayName: locationDisplayName(for: item)) }
                            ), disabled: store.isBusy || !isGameAvailable)
                        }
                    } else {
                        ForEach(skinItems) { item in
                            PatchToggleCard(title: skinDisplayName(for: item), systemImage: "tshirt.fill", isOn: Binding(
                                get: { store.isApplied(item) },
                                set: { setPatchEnabled($0, for: item, group: .skin, displayName: skinDisplayName(for: item)) }
                            ), disabled: store.isBusy || !isGameAvailable)
                        }
                    }

                    Button {
                        let currentlyAvailable = game.canOpen()
                        isGameAvailable = currentlyAvailable
                        guard currentlyAvailable,
                              let url = URL(string: "\(game.scheme)://") else { return }
                        openURL(url)
                    } label: {
                        Label(
                            isGameAvailable ? language.text(game.openGameKey) : language.text("dashboard.unavailable"),
                            systemImage: isGameAvailable ? "gamecontroller.fill" : "gamecontroller"
                        )
                        .font(.headline.weight(.black))
                        .textCase(.uppercase)
                        .tracking(1.0)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                    }
                    .disabled(!isGameAvailable)
                    .background(
                        LinearGradient(
                            colors: isGameAvailable
                                ? [AppTheme.accent, Color(red: 0.58, green: 0.025, blue: 0.09)]
                                : [Color(uiColor: .systemGray4), Color(uiColor: .systemGray3)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(AppTheme.accentSoft.opacity(isGameAvailable ? 0.9 : 0.2), lineWidth: 1)
                    }
                    .buttonStyle(RedPulseButtonStyle(cornerRadius: 12))
                }
            }
            .padding(16)
        }
        .background {
            ZStack {
                NeonBackdrop()
                FallingRedParticlesBackdrop()
            }
        }
        .tint(AppTheme.accent)
        .navigationTitle(language.text(game.titleKey))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            isGameAvailable = game.canOpen()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            isGameAvailable = game.canOpen()
        }
        .task {
            await loadPatchLibrary()
        }
        .overlay {
            if store.isBusy {
                PatchActivityOverlay(title: store.operationTitle)
            }
        }
        .overlay {
            if let alert = store.alert {
                PatchOperationDialog(alert: alert) {
                    store.alert = nil
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
                .zIndex(10)
            }
        }
    }

    // MARK: - Hàm tải patch (chạy background)
    private func loadPatchLibrary() async {
        // Chỉ tải một lần (dùng static flag)
        guard !Self.loadedGames.contains(game) else {
            // Nếu đã tải, chỉ cần reload store và tắt loading
            await MainActor.run {
                store.reload()
                isLoading = false
            }
            return
        }

        // Bắt đầu loading
        await MainActor.run {
            isLoading = true
            loadError = nil
        }

        // Chạy tác vụ nặng trong background
        await Task.detached(priority: .userInitiated) {
            do {
                // Gọi các hàm install (có thể là đồng bộ, nhưng chạy ở background)
                // Nếu các hàm này throw, catch sẽ bắt
                try await withCheckedThrowingContinuation { continuation in
                    DispatchQueue.global(qos: .userInitiated).async {
                        // Thực hiện cài đặt
                        for patch in game.bundledPatches {
                            if patch.resourceName.hasSuffix(".3105") {
                                PatchProjectLibrary.installBundledFileIfNeeded(
                                    filename: patch.resourceName,
                                    projectName: patch.projectName,
                                    password: patch.password
                                )
                            } else {
                                PatchProjectLibrary.installBundledPackageIfNeeded(
                                    resourceName: patch.resourceName,
                                    projectName: patch.projectName,
                                    password: patch.password
                                )
                            }
                        }

                        // Sau khi cài xong, reload store
                        DispatchQueue.main.async {
                            store.reload()
                            // Đánh dấu đã load
                            Self.loadedGames.insert(game)
                            continuation.resume()
                        }
                    }
                }
                // Cập nhật UI: tắt loading
                await MainActor.run {
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    loadError = "Failed to load patches: \(error.localizedDescription)"
                    isLoading = false
                }
            }
        }.value // chờ task hoàn thành
    }

    // Static flag để chỉ load một lần
    private static var loadedGames: Set<FreeFireGame> = []
}

struct PatchOperationDialog: View {
    @Environment(\.appLanguage) private var language
    let alert: PatchStoreAlert
    let onDismiss: () -> Void

    private var isSuccess: Bool { alert.titleKey == "common.done" }

    var body: some View {
        ZStack {
            Color.black.opacity(0.62)
                .ignoresSafeArea()
            VStack(spacing: 15) {
                Image(systemName: isSuccess ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                    .shadow(color: AppTheme.glow, radius: 12)
                Text(language.text(alert.titleKey))
                    .font(.headline.weight(.bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                Text(alert.message(language: language))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))
                    .multilineTextAlignment(.center)
                Button(action: onDismiss) {
                    Text(language.text("common.ok"))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppTheme.accent.opacity(0.86), in: Capsule())
                }
                .buttonStyle(RedPulseButtonStyle(cornerRadius: 24))
            }
            .padding(22)
            .frame(maxWidth: 340)
            .redGlassPanel(radius: 22)
            .padding(.horizontal, 28)
        }
        .animation(.easeOut(duration: 0.18), value: alert.id)
        .accessibilityAddTraits(.isModal)
    }
}

private struct LockedAimPatchCard: View {
    @Environment(\.appLanguage) private var language
    let title: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.fill")
                .foregroundStyle(AppTheme.accent)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(language.text("patch.tap_to_unlock"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.accent)
        }
        .padding(14)
        .redGlassPanel(radius: 15)
    }
}

private struct PatchToggleCard: View {
    @Environment(\.appLanguage) private var language
    let title: String
    let systemImage: String
    @Binding var isOn: Bool
    var disabled = false

    @State private var isPulsing = false

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: 11) {
                ZStack {
                    Circle()
                        .stroke(AppTheme.accent.opacity(isOn ? 0.75 : 0.32), lineWidth: 1)
                        .frame(width: 34, height: 34)
                        .scaleEffect(isOn && isPulsing ? 1.12 : 0.92)
                    Image(systemName: isOn ? "viewfinder" : systemImage)
                        .font(.system(size: 15, weight: .black))
                        .foregroundStyle(isOn ? AppTheme.accentSoft : AppTheme.accent)
                        .rotationEffect(.degrees(isOn && isPulsing ? -8 : 8))
                        .symbolEffect(.pulse, value: isOn)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title.uppercased())
                        .font(.subheadline.weight(.black))
                        .tracking(0.8)
                        .foregroundStyle(isOn ? Color.white : Color.primary)
                    Text(language.text(isOn ? "patch.toggle.active" : "patch.toggle.inactive"))
                        .font(.caption2.weight(.bold).monospaced())
                        .tracking(1.0)
                        .foregroundStyle(isOn ? AppTheme.accentSoft : .secondary)
                        .textCase(.uppercase)
                }
            }
        }
        .tint(AppTheme.accent)
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            AppTheme.accent.opacity(isOn ? 0.40 : 0.16),
                            Color.black.opacity(0.90)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .overlay {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(
                    AppTheme.accent.opacity(isOn ? (isPulsing ? 1.0 : 0.55) : 0.34),
                    lineWidth: isOn ? 1.4 : 1
                )
        }
        .shadow(
            color: AppTheme.accent.opacity(isOn ? (isPulsing ? 0.72 : 0.34) : 0.10),
            radius: isOn ? (isPulsing ? 18 : 9) : 4
        )
        .animation(.spring(response: 0.28, dampingFraction: 0.72), value: isOn)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
        }
        .disabled(disabled)
    }
}

// MARK: - FreeFireArtwork
private struct FreeFireArtwork: View {
    let game: FreeFireGame
    let size: CGFloat

    var body: some View {
        Group {
            if game == .capCut, let logoURL = URL(string: game.logoURL) {
                AsyncImage(url: logoURL) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        fallbackArtwork
                    }
                }
            } else if let image = UIImage(named: game.artworkName) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                fallbackArtwork
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.2, style: .continuous))
    }

    private var fallbackArtwork: some View {
        Image(systemName: game == .capCut ? "crown.fill" : "gamecontroller.fill")
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppTheme.accent)
    }
}

// MARK: - PatchActivityOverlay

/// Floating loader shown in the middle of the screen while a patch is being
/// applied or restored. Text-free so it works the same for every patch.
struct PatchActivityOverlay: View {
    @Environment(\.appLanguage) private var language
    var title: String? = nil
    @State private var isSpinning = false
    @State private var isPulsing = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.18)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(AppTheme.accent.opacity(0.22), lineWidth: 3)
                        .frame(width: 82, height: 82)
                    Circle()
                        .trim(from: 0.04, to: 0.78)
                        .stroke(
                            AngularGradient(
                                colors: [AppTheme.accent, AppTheme.accentSoft, AppTheme.accent.opacity(0.12)],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                        )
                        .frame(width: 82, height: 82)
                        .rotationEffect(.degrees(isSpinning ? 360 : 0))
                    AppLogo(size: 56)
                        .scaleEffect(isPulsing ? 1.08 : 0.94)
                        .shadow(color: AppTheme.accent.opacity(0.95), radius: isPulsing ? 16 : 7)
                }
                if let title, !title.isEmpty {
                    Text(title)
                        .font(.caption.weight(.black).monospaced())
                        .tracking(0.8)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                }
                Text(language.text("patch.loading.status"))
                    .font(.caption2.weight(.black).monospaced())
                    .tracking(2.2)
                    .foregroundStyle(AppTheme.accentSoft)
                    .shadow(color: AppTheme.accent, radius: isPulsing ? 9 : 3)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 18)
            .frame(minWidth: 164)
            .redGlassPanel(radius: 20)
            .shadow(color: AppTheme.accent.opacity(0.58), radius: 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .allowsHitTesting(true)
        .transition(.opacity)
        .onAppear {
            withAnimation(.linear(duration: 0.95).repeatForever(autoreverses: false)) {
                isSpinning = true
            }
            withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
        }
    }
}
