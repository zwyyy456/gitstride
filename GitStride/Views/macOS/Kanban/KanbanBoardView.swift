import SwiftUI

extension ProjectLayout {
    var symbol: String {
        switch self {
        case .board: "rectangle.split.3x1"
        case .table: "tablecells"
        case .roadmap: "calendar.day.timeline.left"
        }
    }
}

// Arrow navigation stays on the surface, including when the destination is offscreen.
// Tab and schedule drags can focus their controls directly.
enum ProjectNavigationFocus: Hashable {
    case surface
    case item(String)
    case schedule(String)

    func itemID(cursor: String?) -> String? {
        switch self {
        case .surface: cursor
        case .item(let id), .schedule(let id): id
        }
    }
}

extension View {
    func projectNavigationFocus(_ focus: FocusState<ProjectNavigationFocus?>.Binding,
                                currentItemID: Binding<String?>, ids: [String],
                                projectID: String, request: Binding<ProjectFocusRequest?>) -> some View {
        background {
            Color.clear.contentShape(Rectangle()).onTapGesture {
                currentItemID.wrappedValue = nil
            }
        }
        .focusable()
        .focusEffectDisabled()
        .focused(focus, equals: .surface)
        .handleProjectFocus(request, projectID: projectID) { currentItemID.wrappedValue = $0.target(in: ids) }
    }

    func handleProjectFocus(_ request: Binding<ProjectFocusRequest?>, projectID: String,
                            apply: @escaping @MainActor (ProjectFocusRequest) -> Void) -> some View {
        let pending = request.wrappedValue
        return task(id: pending) {
            guard !Task.isCancelled, let pending, pending.projectID == projectID,
                  pending == request.wrappedValue else { return }
            request.wrappedValue = nil
            guard !KeyboardInput.isEditingText, NSApp.keyWindow?.attachedSheet == nil,
                  NSApp.keyWindow?.sheetParent == nil else { return }
            apply(pending)
        }
    }
}

struct KanbanBoardView: View {
    @Bindable var store: ProjectStore
    @Bindable var myWorkStore: MyWorkStore
    @Environment(\.openSettings) private var openSettings
    let toggleFollowing: (Project) async -> Void
    let showItemDetail: (ItemInspectorReference) -> Void
    @Binding var focusRequest: ProjectFocusRequest?
    @Binding var searchText: String
    @Binding var isSelecting: Bool
    private var workPreferences = ProjectWorkPreferences()
    @State private var workFilter = ProjectWorkFilter()
    @State private var selectedViewID: String?
    @State private var showsSaveView = false
    @State private var viewName = ""
    @State private var addItemPresentation: AddItemPresentation?
    @State private var collapsedTableGroups: Set<ProjectTableRow.ID> = []
    @State private var keyboardCursor: String?
    @FocusState private var navigationFocus: ProjectNavigationFocus?
    @State private var showsRoadmapOptions = false
    @State private var searchPresented = false
    @State private var selectedItemIDs: Set<String> = []
    @State private var isBulkWorking = false
    @State private var operationErrorMessage: String?

    private struct AddItemPresentation: Identifiable {
        let id = UUID()
        let projectID: String
        let quickEntry: String?
    }

    init(store: ProjectStore, myWorkStore: MyWorkStore,
         toggleFollowing: @escaping (Project) async -> Void,
         showItemDetail: @escaping (ItemInspectorReference) -> Void,
         focusRequest: Binding<ProjectFocusRequest?>,
         searchText: Binding<String>, isSelecting: Binding<Bool>) {
        self.store = store
        self.myWorkStore = myWorkStore
        self.toggleFollowing = toggleFollowing
        self.showItemDetail = showItemDetail
        _focusRequest = focusRequest
        _searchText = searchText
        _isSelecting = isSelecting
    }

    private var currentItemID: Binding<String?> {
        Binding(get: { navigationFocus?.itemID(cursor: keyboardCursor) }, set: { id in
            keyboardCursor = id
            if navigationFocus != .surface { navigationFocus = .surface }
        })
    }

    private func layoutSelection(_ current: ProjectLayout) -> Binding<ProjectLayout> {
        Binding(get: { current }, set: { layout in
            guard current != layout, let id = store.selectedProjectId else { return }
            do {
                try workPreferences.setLayout(layout, projectID: id, viewID: selectedViewID)
                focusRequest = .surface(id)
            } catch { report(error) }
        })
    }

    private var canEditSelectedProject: Bool {
        store.canEditSelectedProject
    }

    private var isQuickCreating: Bool { searchText.hasPrefix(">") }
    private var itemSearchText: String { isQuickCreating ? "" : searchText }

    private var showsProjectEditingActions: Bool {
        hasProjectContent && store.selectedProject?.viewerCanUpdate == true
    }

    private var hasProjectContent: Bool {
        switch store.selectedProjectContentState {
        case .content, .empty:
            true
        case .none, .loading, .failed:
            false
        }
    }

    private var isRefreshing: Bool {
        switch store.selectedProjectContentState {
        case .loading:
            true
        case .content(_, let isRefreshing, _), .empty(_, let isRefreshing, _):
            isRefreshing
        case .none, .failed:
            false
        }
    }

    var body: some View {
        let project = store.selectedProject
        let savedViews = workPreferences.views.filter { $0.projectID == project?.id }
        let layout = savedViews.first(where: { $0.id == selectedViewID })?.layout
            ?? project.map { workPreferences.layout(projectID: $0.id) } ?? .board
        let controls = project.map { workControls($0, savedViews: savedViews) }
        projectSurface(controls, layout: layout)
            .navigationTitle(project?.title ?? String(localized: "Projects"))
            .toolbar {
                kanbanToolbar(controls, layout: layout)
            }
            .focusedSceneValue(\.workspaceCommandContext, commandContext(layout: layout))
            .sheet(item: $addItemPresentation) { presentation in
                AddProjectItemView(store: store, projectID: presentation.projectID, initialQuickEntry: presentation.quickEntry)
            }
            .onChange(of: store.selectedProjectId) { _, _ in
                keyboardCursor = nil
                searchText = ""
                workFilter = ProjectWorkFilter()
                selectedViewID = nil
                isSelecting = false
                selectedItemIDs.removeAll()
            }
            .sheet(isPresented: $showsSaveView) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Save Work View").font(.headline)
                    TextField("View name", text: $viewName)
                    Text("Saves filters, layout, sorting, and visible fields on this Mac. Search text is temporary. GitHub views are unchanged.")
                        .font(.callout).foregroundStyle(.secondary)
                    HStack {
                        Spacer()
                        Button("Cancel") { showsSaveView = false }.keyboardShortcut(.cancelAction)
                        Button("Save") { saveCurrentView(layout: layout) }
                            .keyboardShortcut(.defaultAction)
                            .disabled(viewName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }.padding(24).frame(width: 420)
            }
            .onChange(of: tablePreferenceID) { _, _ in collapsedTableGroups.removeAll() }
            .onChange(of: workFilter) { _, _ in selectedItemIDs.removeAll() }
            .onChange(of: searchText) { _, _ in selectedItemIDs.removeAll() }
            .onChange(of: layout) { _, _ in
                selectedItemIDs.removeAll()
                keyboardCursor = nil
            }
            .onChange(of: navigationFocus) { _, focus in
                if focus != .surface { keyboardCursor = nil }
            }
            .onChange(of: isSelecting) { _, isSelecting in
                if isSelecting == false {
                    selectedItemIDs.removeAll()
                }
            }
            .task {
                if store.projects.isEmpty {
                    await store.loadProjects()
                }
            }
    }

    private func projectSurface(_ controls: ProjectWorkControls?, layout: ProjectLayout) -> some View {
        boardSurface(controls, layout: layout).searchable(
            text: $searchText,
            isPresented: $searchPresented,
            placement: .toolbar,
            prompt: "Search title, #number, or @assignee"
        )
        .onSubmit(of: .search, submitQuickCreate)
        .onExitCommand(perform: isQuickCreating ? { searchText = "" } : nil)
    }

    private func boardSurface(_ controls: ProjectWorkControls?, layout: ProjectLayout) -> some View {
        VStack(spacing: 0) {
            OperationErrorBanner(
                message: operationErrorMessage ?? store.operationErrorMessage,
                dismiss: dismissOperationError
            )
            PendingItemFailureBanner(store: store)
            if isQuickCreating {
                Text(canEditSelectedProject
                     ? String(localized: "Press Return to review the new item. Press Esc to cancel.")
                     : String(localized: "This project is read-only."))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            }

            if let controls { controls }
            if store.isLoading && store.projects.isEmpty {
                loadingView
            } else if let error = store.error {
                errorView(error)
            } else if let controls {
                selectedProjectContent(controls, layout: layout)
            } else {
                emptyView
            }
        }
        .frame(minHeight: 560)
    }

    private var projectActions: some ToolbarContent {
        ToolbarItemGroup(placement: .secondaryAction) {
            Button(action: refresh) {
                Label {
                    Text("Refresh Project")
                } icon: {
                    ZStack {
                        Image(systemName: "arrow.clockwise")
                            .opacity(isRefreshing ? 0 : 1)

                        if isRefreshing {
                            ProgressView()
                                .controlSize(.small)
                                .accessibilityHidden(true)
                        }
                    }
                    .frame(width: 16, height: 16)
                }
            }
            .labelStyle(.iconOnly)
            .disabled(isRefreshing)
            .help(refreshHelp)
            .accessibilityValue(isRefreshing ? String(localized: "Refreshing") : "")

            if let project = store.selectedProject {
                if projectURL != nil {
                    Button("Open Project in GitHub", systemImage: "arrow.up.right.square", action: openProjectInGitHub)
                        .labelStyle(.iconOnly)
                        .help("Open Project in GitHub")
                }
                Button(myWorkStore.isFollowing(project.id) ? String(localized: "Unfollow Project") : String(localized: "Follow Project"),
                       systemImage: myWorkStore.isFollowing(project.id) ? "briefcase.fill" : "briefcase",
                       action: toggleFollowingProject)
                    .labelStyle(.iconOnly)
                    .help(myWorkStore.isFollowing(project.id) ? String(localized: "Unfollow Project") : String(localized: "Follow Project"))
            }
        }
    }

    @ToolbarContentBuilder
    private func kanbanToolbar(_ controls: ProjectWorkControls?, layout: ProjectLayout) -> some ToolbarContent {
        if #available(macOS 26.1, *) {
            projectActions.visibilityPriority(.low)
        } else {
            projectActions
        }

        if let controls {
            ToolbarGroupBoundary(placement: .secondaryAction)
            ToolbarItem(placement: .secondaryAction) {
                Picker("Project Layout", selection: layoutSelection(layout)) {
                    ForEach(ProjectLayout.allCases, id: \.self) { layout in
                        Image(systemName: layout.symbol)
                            .accessibilityLabel(layout.title)
                            .help(layout.title)
                            .tag(layout)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .accessibilityLabel("Project Layout")
            }
            ToolbarGroupBoundary(placement: .secondaryAction)
            ToolbarItemGroup(placement: .secondaryAction) {
                viewControls(controls, layout: layout)
            }
        }

        if isSelecting {
            ToolbarItem(placement: .status) {
                Text("\(selectedItemIDs.count) Selected")
                    .foregroundStyle(.secondary)
            }
            ToolbarItemGroup(placement: .primaryAction) {
                Menu("Move To", systemImage: "arrow.right") {
                    ForEach(store.selectedProject?.statusOptions ?? []) { status in
                        Button(status.name) { moveSelection(to: status) }
                    }
                }
                .labelStyle(.iconOnly)
                .help("Move To")
                .disabled(selectedItemIDs.isEmpty || isBulkWorking || !canEditSelectedProject)

                Button(role: .destructive) {
                    archiveSelection()
                } label: {
                    Label("Archive", systemImage: "archivebox")
                }
                .labelStyle(.iconOnly)
                .help("Archive")
                .disabled(selectedItemIDs.isEmpty || isBulkWorking || !canEditSelectedProject)
            }
        } else if showsProjectEditingActions {
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Select Multiple Items", systemImage: "checkmark.circle", action: toggleSelectionMode)
                    .labelStyle(.iconOnly)
                    .disabled(!canEditSelectedProject)
                    .help("Select Multiple Items")
                Button("Add Item", systemImage: "plus", action: showAddItem)
                    .labelStyle(.iconOnly)
                    .disabled(canEditSelectedProject == false)
                    .help("Add Item")
            }
        }

        if isSelecting {
            ToolbarGroupBoundary(placement: .primaryAction)
            ToolbarItem(placement: .primaryAction) {
                Button("Done", action: toggleSelectionMode)
                    .keyboardShortcut(.cancelAction)
            }
        }
        if #available(macOS 26.0, *), !isSelecting {
            ToolbarSpacer(.flexible)
            DefaultToolbarItem(kind: .search)
        }
    }

    @ViewBuilder
    private func viewControls(_ controls: ProjectWorkControls, layout: ProjectLayout) -> some View {
        let project = controls.project
        Menu {
            controls.filterMenuContents
        } label: {
            Label("Filter", systemImage: workFilter.isActive
                  ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                .foregroundStyle(workFilter.isActive ? Color.accentColor : Color.primary)
        }
        .menuIndicator(.hidden)
        .labelStyle(.iconOnly)
        .help("Filter items")
        .accessibilityValue(workFilter.isActive ? String(localized: "Filters active") : String(localized: "No filters"))

        Group {
            switch layout {
            case .board:
                BoardDisplayOptions(project: project, preferenceID: tablePreferenceID,
                                    visibleStatusIDs: visibleStatusBinding(project))
            case .table:
                TableDisplayOptions(project: project, preferenceID: tablePreferenceID,
                                    collapsedGroups: $collapsedTableGroups)
            case .roadmap:
                Button("Roadmap Options", systemImage: "slider.horizontal.3") { showsRoadmapOptions = true }
                    .disabled(!hasProjectContent)
                    .help("Roadmap Options")
            }
        }
        .id(tablePreferenceID)
        .menuIndicator(.hidden)
        .labelStyle(.iconOnly)

        Menu("Saved Views", systemImage: selectedViewID == nil ? "bookmark" : "bookmark.fill") {
            controls.savedViewMenuContents
        }
        .menuIndicator(.hidden)
        .labelStyle(.iconOnly)
        .help("Saved Views")
    }

    private var selectedSavedView: SavedProjectWorkView? {
        workPreferences.views.first { $0.id == selectedViewID && $0.projectID == store.selectedProjectId }
    }

    private var tablePreferenceID: String {
        let projectID = store.selectedProjectId ?? ""
        return ProjectDisplayPreferences(projectID: projectID, viewID: selectedViewID).id
    }

    private func workControls(_ project: Project, savedViews: [SavedProjectWorkView]) -> ProjectWorkControls {
        ProjectWorkControls(
            project: project, items: project.items,
            matchingItems: filteredItems(for: project.items),
            currentUserLogin: store.currentUserLogin,
            savedViews: savedViews, selectedViewID: selectedViewID,
            filter: $workFilter,
            searchText: Binding(get: { itemSearchText }, set: { searchText = $0 }),
            selectView: selectWorkView,
            saveView: { viewName = selectedSavedView?.name ?? ""; showsSaveView = true },
            updateView: updateCurrentView, deleteView: deleteCurrentView
        )
    }

    private func visibleStatuses(in project: Project) -> [StatusOption] {
        workPreferences.visibleStatuses(in: project, viewID: selectedViewID)
    }

    private func visibleStatusBinding(_ project: Project) -> Binding<Set<String>> {
        Binding(get: { Set(visibleStatuses(in: project).map(\.id)) }, set: { ids in
            do {
                try workPreferences.setHiddenStatuses(
                    Set(project.statusOptions.map(\.id)).subtracting(ids), in: project, viewID: selectedViewID
                )
            } catch { report(error) }
        })
    }

    private func selectWorkView(_ view: SavedProjectWorkView?) {
        selectedViewID = view?.id
        workFilter = view?.filter ?? ProjectWorkFilter()
        searchText = ""
        selectedItemIDs.removeAll()
    }

    private func saveCurrentView(layout: ProjectLayout) {
        guard let projectID = store.selectedProjectId else { return }
        let view = SavedProjectWorkView(projectID: projectID,
            name: viewName.trimmingCharacters(in: .whitespacesAndNewlines),
            filter: workFilter, layout: layout,
            hiddenStatusIDs: Set(store.selectedProject?.statusOptions.map(\.id) ?? []).subtracting(
                store.selectedProject.map { Set(visibleStatuses(in: $0).map(\.id)) } ?? []))
        do {
            try workPreferences.save(view, copyingDisplayFrom: tablePreferenceID)
            selectedViewID = view.id
            showsSaveView = false
        } catch { report(error) }
    }

    private func updateCurrentView() {
        guard let selectedViewID else { return }
        do { try workPreferences.setFilter(workFilter, viewID: selectedViewID) }
        catch { report(error) }
    }

    private func deleteCurrentView() {
        guard let selectedViewID else { return }
        do {
            try workPreferences.delete(viewID: selectedViewID)
            selectWorkView(nil)
        } catch { report(error) }
    }

    private var projectURL: URL? {
        guard let url = store.selectedProject?.url, url.isEmpty == false else { return nil }
        return URL(string: url)
    }

    private var refreshHelp: String {
        guard let lastUpdated = store.lastUpdated else { return String(localized: "Refresh Project") }
        let updated = lastUpdated.formatted(.relative(presentation: .named))
        return String(localized: "Refresh Project — Updated \(updated)")
    }

    private func commandContext(layout: ProjectLayout) -> WorkspaceCommandContext {
        let commandItemID = ItemKeyboardNavigation.commandTarget(
            in: layout, selection: selectedItemIDs, isSelecting: isSelecting,
            focusedID: currentItemID.wrappedValue
        )
        var context = WorkspaceCommandContext(
            projectID: store.selectedProjectId,
            find: .init(id: "find", title: WorkspaceShortcut.find.title, shortcut: .find,
                        symbol: "magnifyingglass", perform: { searchPresented = true }),
            itemReference: commandItemID.flatMap { id in
                store.selectedProject.map { ItemInspectorReference(projectID: $0.id, itemID: id) }
            },
            refresh: .init(
                id: "refresh-project",
                title: String(localized: "Refresh Project"),
                isEnabled: isRefreshing == false && isSelecting == false,
                keywords: "r refresh reload 刷新", shortcut: .refresh, symbol: "arrow.clockwise", perform: refresh
            )
        )

        if store.selectedProject != nil { context.projectLayout = layoutSelection(layout) }

        context.toggleSelection = showsProjectEditingActions
            ? .init(
                id: "toggle-selection",
                title: isSelecting ? String(localized: "Done Selecting") : String(localized: "Select Items"),
                isEnabled: isSelecting || canEditSelectedProject,
                keywords: "select 选择", symbol: "checkmark.circle", perform: toggleSelectionMode
            )
            : nil

        if isSelecting {
            let canWork = !selectedItemIDs.isEmpty && !isBulkWorking && canEditSelectedProject
            context.moveSelection = (store.selectedProject?.statusOptions ?? []).map { status in
                .init(
                    id: "move-selection-\(status.id)",
                    title: status.name,
                    isEnabled: canWork,
                    symbol: "arrow.right.circle", group: .itemActions, perform: { moveSelection(to: status) }
                )
            }
            context.archiveSelection = .init(
                id: "archive-selection",
                title: String(localized: "Archive Selected Items"),
                isEnabled: canWork,
                keywords: "archive 归档", isDestructive: true, symbol: "archivebox", group: .itemActions, perform: archiveSelection
            )
            return context
        }

        if showsProjectEditingActions {
            context.addItem = .init(
                id: "add-item",
                title: String(localized: "Add Item…"),
                isEnabled: canEditSelectedProject,
                keywords: "add create 新增 添加", shortcut: .createItem, symbol: "plus", perform: showAddItem
            )
        }

        if let project = store.selectedProject {
            let isFollowing = myWorkStore.isFollowing(project.id)
            context.toggleFollowing = .init(
                id: "toggle-following",
                title: isFollowing
                    ? String(localized: "Unfollow \(project.title)")
                    : String(localized: "Follow \(project.title)"),
                keywords: "follow 关注 我的工作", symbol: "briefcase", perform: toggleFollowingProject
            )
        }

        if projectURL != nil {
            context.openInGitHub = .init(
                id: "open-project-in-github",
                title: String(localized: "Open Project in GitHub"),
                keywords: "github 打开项目", symbol: "arrow.up.right.square", perform: openProjectInGitHub
            )
        }

        return context
    }

    private func showAddItem() {
        guard let projectID = store.selectedProjectId else { return }
        addItemPresentation = AddItemPresentation(projectID: projectID, quickEntry: nil)
    }

    private func submitQuickCreate() {
        guard isQuickCreating, canEditSelectedProject else { return }
        guard let projectID = store.selectedProjectId else { return }
        addItemPresentation = AddItemPresentation(projectID: projectID, quickEntry: searchText)
        searchText = ""
    }

    private func toggleSelectionMode() {
        isSelecting.toggle()
        if isSelecting {
        } else {
            selectedItemIDs.removeAll()
        }
    }

    private func toggleFollowingProject() {
        guard let project = store.selectedProject else { return }
        Task { await toggleFollowing(project) }
    }

    private func refresh() {
        guard isRefreshing == false else { return }
        Task { await store.refresh() }
    }

    private func openProjectInGitHub() {
        guard let projectURL else { return }
        NSWorkspace.shared.open(projectURL)
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
            Text("Loading project...")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func errorView(_ error: Error) -> some View {
        if let error = error as? GitHubError,
           [.ghCLINotFound, .notAuthenticated, .missingProjectScope, .accountChanged, .insufficientPermissions].contains(error) {
            ContentUnavailableView {
                Label("Connect to GitHub", systemImage: "person.crop.circle")
            } description: {
                Text(error.localizedDescription)
            } actions: {
                Button("Open GitHub Settings") {
                    UserDefaults.standard.set("github", forKey: "selectedSettingsPane")
                    openSettings()
                }
                .buttonStyle(.borderedProminent)
            }
        } else {
            VStack(spacing: 16) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.orange)

                Text(error.localizedDescription)
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 400)

                Button("Try Again") {
                    Task { await store.loadProjects() }
                }
                .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var emptyView: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.split.3x1")
                .font(.system(size: 40))
                .foregroundStyle(.tertiary)

            Text("Select a project to view its items")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)

            NewProjectButton()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func selectedProjectContent(_ controls: ProjectWorkControls, layout: ProjectLayout) -> some View {
        switch store.selectedProjectContentState {
        case .none:
            emptyView
        case .loading:
            loadingView
        case .content(let project, _, _):
            if layout == .table {
                ProjectTableView(
                    project: project,
                    items: controls.matchingItems,
                    store: store,
                    preferenceID: tablePreferenceID,
                    workControls: controls,
                    collapsedGroups: $collapsedTableGroups,
                    isSelecting: $isSelecting,
                    selectedItemIDs: $selectedItemIDs,
                    focusRequest: $focusRequest,
                    showItemDetail: showItemDetail,
                    reportError: report
                )
                .id(tablePreferenceID)
            } else if layout == .roadmap {
                roadmapContent(controls)
            } else {
                boardContent(controls)
            }
        case .empty(let project, _, _):
            if layout == .roadmap { roadmapContent(controls) }
            else { emptyProjectView(project) }
        case .failed(let project, let message):
            projectErrorView(project, message: message)
        }
    }

    private func roadmapContent(_ controls: ProjectWorkControls) -> some View {
        ProjectRoadmapView(
            project: controls.project, items: controls.matchingItems, store: store,
            preferenceID: tablePreferenceID, isSelecting: $isSelecting,
            selectedItemIDs: $selectedItemIDs, currentItemID: currentItemID,
            navigationFocus: $navigationFocus, focusRequest: $focusRequest,
            showsOptions: $showsRoadmapOptions,
            showItemDetail: showItemDetail,
            clearFilters: controls.clearFilters, reportError: report
        )
        .id(tablePreferenceID)
    }

    private func emptyProjectView(_ project: Project) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 36))
                .foregroundStyle(.tertiary)
            Text("\(project.title) has no items")
                .font(.headline)
            Button("Add Item", action: showAddItem).disabled(!project.viewerCanUpdate)
            Text("Items added to this GitHub Project will appear here.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func projectErrorView(_ project: Project, message: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 40))
                .foregroundStyle(.orange)
            Text("Couldn’t load \(project.title)")
                .font(.headline)
            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 400)
            Button("Try Again") {
                Task { await store.loadProjectDetails(id: project.id) }
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func filteredItems(for items: [ProjectItem]) -> [ProjectItem] {
        let filtered = workFilter.isActive ? workFilter.apply(to: items, currentUserLogin: store.currentUserLogin) : items
        return itemSearchText.isEmpty ? filtered : filtered.matching(itemSearchText, currentUserLogin: store.currentUserLogin)
    }

    private func boardContent(_ controls: ProjectWorkControls) -> some View {
        KanbanColumnsView(
            store: store, project: controls.project, items: controls.matchingItems,
            statuses: visibleStatuses(in: controls.project), preferenceID: tablePreferenceID,
            emptyMessage: workFilter.isActive || !itemSearchText.isEmpty ? String(localized: "No matching items") : String(localized: "No items"),
            isSelecting: $isSelecting, selectedItemIDs: $selectedItemIDs, currentItemID: currentItemID,
            navigationFocus: $navigationFocus, focusRequest: $focusRequest,
            showInspector: showItemDetail, reportError: report
        )
    }

    private var selectedItems: [ProjectItem] {
        store.selectedProject?.items.filter { selectedItemIDs.contains($0.id) } ?? []
    }

    private func moveSelection(to status: StatusOption) {
        let items = selectedItems
        guard !items.isEmpty, !isBulkWorking, canEditSelectedProject, let projectID = store.selectedProjectId else { return }
        isBulkWorking = true
        operationErrorMessage = nil
        Task {
            do {
                let references = items.map { ItemInspectorReference(projectID: projectID, itemID: $0.id) }
                try await store.performBatch(.moveToStatus(status.name), on: references) { reference in
                    selectedItemIDs.remove(reference.itemID)
                }
            } catch {
                let remaining = items.filter { selectedItemIDs.contains($0.id) }.count
                let completed = items.count - remaining
                operationErrorMessage = String(localized: "\(completed) completed; \(remaining) remaining. \(error.localizedDescription)")
            }
            isBulkWorking = false
        }
    }

    private func archiveSelection() {
        let items = selectedItems
        guard !items.isEmpty, !isBulkWorking, canEditSelectedProject, let projectID = store.selectedProjectId else { return }
        isBulkWorking = true
        operationErrorMessage = nil
        Task {
            do {
                let references = items.map { ItemInspectorReference(projectID: projectID, itemID: $0.id) }
                try await store.performBatch(.archive, on: references) { reference in
                    selectedItemIDs.remove(reference.itemID)
                }
            } catch {
                let remaining = items.filter { selectedItemIDs.contains($0.id) }.count
                let completed = items.count - remaining
                operationErrorMessage = String(localized: "\(completed) completed; \(remaining) remaining. \(error.localizedDescription)")
            }
            isBulkWorking = false
        }
    }

    private func report(_ error: Error) {
        guard (error is CancellationError) == false else { return }
        operationErrorMessage = error.localizedDescription
    }

    private func dismissOperationError() {
        if operationErrorMessage != nil {
            operationErrorMessage = nil
        } else {
            store.clearOperationError()
        }
    }
}

// MARK: - Kanban Column
