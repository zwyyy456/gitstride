import SwiftUI

struct MainWorkspaceView: View {
    @Bindable var model: GitStrideModel
    @Environment(\.openSettings) private var openSettings
    @Binding var requestedItemReference: ItemInspectorReference?
    @Binding var requestedContentEdit: ItemContentEditRequest?
    @Binding var requestsProjectBoard: Bool
    @Binding var requestsCommandPalette: Bool
    @Binding var requestedMyWorkFilter: MyWorkFilter?
    @State private var editingSession = ItemEditingSession()
    @State private var destination: Destination = .project
    @State private var detailPath: [ItemInspectorReference] = []
    @State private var projectFocusRequest: ProjectFocusRequest?
    @FocusState private var sidebarFocused: Bool
    @State private var projectSearchText = ""
    @State private var isSelectingProjectItems = false

    private enum Destination: Hashable {
        case project
        case myWork(MyWorkFilter)
    }

    private enum SidebarSelection: Hashable {
        case project(String)
        case myWork(MyWorkFilter)
    }

    private var sidebarSelection: Binding<SidebarSelection?> {
        Binding(
            get: {
                switch destination {
                case .project:
                    model.projectStore.selectedProjectId.map(SidebarSelection.project)
                case .myWork(let filter):
                    .myWork(filter)
                }
            },
            set: { selection in
                navigate {
                    switch selection {
                    case .project(let id):
                        guard let project = model.projectStore.project(id: id) else { return }
                        destination = .project
                        detailPath = []
                        projectFocusRequest = nil
                        Task { await model.projectStore.selectProject(project) }
                    case .myWork(let filter):
                        destination = .myWork(filter)
                    case nil:
                        break
                    }
                }
            }
        )
    }

    var body: some View {
        NavigationSplitView {
            List(selection: sidebarSelection) {
                Section("Owner") {
                    Picker("Owner", selection: Binding(
                        get: { model.projectStore.selectedOwnerId },
                        set: { id in
                            guard let owner = model.projectStore.owners.first(where: { $0.id == id }) else { return }
                            navigate {
                                destination = .project
                                detailPath = []
                                Task { await model.projectStore.selectOwner(owner) }
                            }
                        }
                    )) {
                        if model.projectStore.selectedOwnerId == nil {
                            Text("Select an owner").tag(String?.none)
                        }
                        ForEach(model.projectStore.owners) { owner in
                            Label(owner.login, systemImage: owner.kind == .organization ? "building.2" : "person")
                                .tag(Optional(owner.id))
                        }
                    }
                    .pickerStyle(.menu)
                    .labelsHidden()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(1)
                    .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                    .help(model.projectStore.selectedOwner?.login ?? String(localized: "Select owner"))
                    .disabled(model.projectStore.owners.isEmpty)
                }

                Section {
                    ForEach(model.projectStore.projects.filter { $0.owner.id == model.projectStore.selectedOwnerId }) { project in
                        HStack(spacing: 8) {
                            ProjectIcon(projectID: project.id)
                            Text(project.title)
                        }
                            .accessibilityElement(children: .combine)
                            .lineLimit(1)
                            .help(project.title)
                            .tag(SidebarSelection.project(project.id))
                            .contextMenu {
                                ProjectManagementMenu(model: model, projectID: project.id)
                            }
                    }
                    if model.projectStore.isLoading == false {
                        if let error = model.projectStore.error {
                            Text(error.localizedDescription).font(.caption).foregroundStyle(.secondary)
                            if let error = error as? GitHubError,
                               [.ghCLINotFound, .notAuthenticated, .missingProjectScope, .accountChanged, .insufficientPermissions].contains(error) {
                                Button("Open GitHub Settings") {
                                    UserDefaults.standard.set("github", forKey: "selectedSettingsPane")
                                    openSettings()
                                }
                            } else {
                                Button("Retry") { Task { await model.projectStore.loadProjects() } }
                            }
                        } else if model.projectStore.projects.isEmpty {
                            Text("No projects").foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    HStack {
                        Text("Projects")
                        Spacer()
                        Group {
                            if model.projectStore.isLoading {
                                ProgressView()
                                    .controlSize(.mini)
                                    .help("Loading projects…")
                                    .accessibilityLabel("Loading projects")
                            } else {
                                RefreshProjectsButton(store: model.projectStore)
                                    .labelStyle(.iconOnly)
                                    .buttonStyle(.borderless)
                            }
                        }
                        .frame(width: 16, height: 16)
                        NewProjectButton()
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                            .help("New Project")
                    }
                }

                Section("My Work") {
                    ForEach(MyWorkFilter.personalCases) { filter in
                        Label(filter.title, systemImage: filter.icon)
                            .tag(SidebarSelection.myWork(filter))
                    }
                }

                Section {
                    ForEach(model.myWorkStore.filters) { filter in
                        Label(filter.title, systemImage: filter.icon)
                            .tag(SidebarSelection.myWork(filter))
                            .contextMenu {
                                Button("Move Up", systemImage: "arrow.up") {
                                    moveFilterUp(filter)
                                }
                                .disabled(model.myWorkStore.filters.first == filter)

                                Button("Move Down", systemImage: "arrow.down") {
                                    moveFilterDown(filter)
                                }
                                .disabled(model.myWorkStore.filters.last == filter)

                                Divider()

                                Button("Hide from Sidebar", systemImage: "eye.slash") {
                                    hideFilter(filter)
                                }
                                .disabled(model.myWorkStore.filters.count == 1)
                            }
                    }
                    .onMove { offsets, destination in
                        model.myWorkStore.moveFilters(
                            fromOffsets: offsets,
                            toOffset: destination
                        )
                    }
                } header: {
                    HStack {
                        Text("Followed Projects")
                        Spacer()
                        Menu {
                            filterVisibilityControls
                        } label: {
                            Label("Configure Followed Projects", systemImage: "ellipsis.circle")
                                .labelStyle(.iconOnly)
                        }
                        .menuStyle(.borderlessButton)
                        .menuIndicator(.hidden)
                        .fixedSize()
                        .help("Configure Followed Project views")
                    }
                    .contextMenu {
                        filterVisibilityControls
                    }
                }
            }
            .focused($sidebarFocused)
            .modifier(SidebarKeyboardNavigation(isFocused: sidebarFocused) {
                guard destination == .project, detailPath.isEmpty,
                      let id = model.projectStore.selectedProjectId else { return false }
                projectFocusRequest = .first(id)
                return true
            })
            .navigationSplitViewColumnWidth(min: 220, ideal: 250, max: 320)
        } detail: {
            NavigationStack(path: Binding(
                get: { detailPath },
                set: { path in
                    navigate {
                        if destination == .project, path.isEmpty, let item = detailPath.last,
                           item.projectID == model.projectStore.selectedProjectId {
                            projectFocusRequest = .restore(item)
                        }
                        detailPath = path
                    }
                }
            )) {
                Group {
                    switch destination {
                    case .project:
                        KanbanBoardView(
                            store: model.projectStore,
                            myWorkStore: model.myWorkStore,
                            toggleFollowing: { await model.toggleFollowing($0) },
                            showItemDetail: showItemDetail,
                            focusRequest: $projectFocusRequest,
                            searchText: $projectSearchText,
                            isSelecting: $isSelectingProjectItems
                        )
                    case .myWork(let filter):
                        if filter.isPersonal {
                            PersonalWorkView(store: model.projectStore, filter: filter)
                        } else {
                            MyWorkView(
                                model: model,
                                filter: filter,
                                showItemDetail: showItemDetail
                            ) {
                                destination = .project
                            }
                        }
                    }
                }
                .navigationDestination(for: ItemInspectorReference.self) { reference in
                    ItemDetailView(
                        store: model.projectStore,
                        reference: reference,
                        allowsOpeningNewWindow: true,
                        editingSession: editingSession
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .projectUsage(store: model.projectStore,
                      projectIDs: Set(model.projectStore.selectedProjectId.map { [$0] } ?? []),
                      refresh: destination == .project)
        .frame(minWidth: 860, minHeight: 600)
        .commandPalette(store: model.projectStore, navigation: CommandPaletteNavigation(
            openProject: { id in
                guard let project = model.projectStore.project(id: id) else { return }
                navigate {
                    destination = .project
                    detailPath = []
                    Task { await model.openProject(project) }
                }
            },
            openItem: showItemDetail,
            openMyWork: { filter in navigate { destination = .myWork(filter) } },
            editItem: { reference, detail in
                navigate {
                    detailPath = [reference]
                    editingSession.begin(reference, detail: detail)
                }
            }
        ), requested: $requestsCommandPalette)
        .background(ItemEditWindowCloseGuard(session: editingSession, store: model.projectStore))
        .onChange(of: requestedMyWorkFilter, initial: true) { _, filter in
            guard let filter else { return }
            navigate { destination = .myWork(filter) }
            requestedMyWorkFilter = nil
        }
        .task {
            if model.projectStore.projects.isEmpty {
                await model.projectStore.loadProjects()
            }
            await model.activateMyWork(accountLogin: model.projectStore.currentUserLogin)
            if model.myWorkStore.followedProjects.isEmpty == false {
                await model.refreshFollowedProjects()
            }
        }
        .onChange(of: model.projectStore.selectedProjectId) { _, id in
            if projectFocusRequest?.projectID != id { projectFocusRequest = nil }
            if destination == .project {
                navigate { detailPath = [] }
            }
        }
        .onChange(of: model.projectStore.currentUserLogin) { _, login in
            Task { await model.activateMyWork(accountLogin: login) }
        }
        .onChange(of: destination) { _, destination in
            detailPath = []
            guard destination != .project else { return }
            projectFocusRequest = nil
            projectSearchText = ""
            isSelectingProjectItems = false
        }
        .onChange(of: requestsProjectBoard, initial: true) { _, requested in
            guard requested else { return }
            navigate {
                destination = .project
                detailPath = []
            }
            requestsProjectBoard = false
        }
        .onChange(of: requestedContentEdit, initial: true) { _, request in
            guard let request else { return }
            navigate {
                detailPath = [request.reference]
                editingSession.begin(request.reference, detail: request.detail)
            }
            requestedContentEdit = nil
        }
        .onChange(of: requestedItemReference, initial: true) { _, reference in
            guard let reference else { return }
            showItemDetail(reference)
            requestedItemReference = nil
        }
    }

    @ViewBuilder
    private var filterVisibilityControls: some View {
        ForEach(MyWorkFilter.followedCases) { filter in
            Toggle(
                filter.title,
                isOn: Binding(
                    get: { model.myWorkStore.filters.contains(filter) },
                    set: { setFilterVisible(filter, visible: $0) }
                )
            )
            .disabled(
                model.myWorkStore.filters.count == 1
                    && model.myWorkStore.filters.contains(filter)
            )
        }
    }

    private func moveFilterUp(_ filter: MyWorkFilter) {
        model.myWorkStore.moveFilter(filter, offset: -1)
    }

    private func moveFilterDown(_ filter: MyWorkFilter) {
        model.myWorkStore.moveFilter(filter, offset: 1)
    }

    private func hideFilter(_ filter: MyWorkFilter) {
        setFilterVisible(filter, visible: false)
    }

    private func navigate(_ action: () -> Void) {
        guard editingSession.finishBeforeLeaving(in: model.projectStore) else { return }
        action()
    }

    private func showItemDetail(_ reference: ItemInspectorReference) {
        navigate { detailPath = [reference] }
    }

    private func setFilterVisible(_ filter: MyWorkFilter, visible: Bool) {
        if !visible, destination == .myWork(filter),
           !editingSession.finishBeforeLeaving(in: model.projectStore) { return }
        model.myWorkStore.setFilterVisible(filter, visible: visible)
        if visible == false,
           model.myWorkStore.filters.contains(filter) == false,
           destination == .myWork(filter) {
            destination = .project
        }
    }
}
