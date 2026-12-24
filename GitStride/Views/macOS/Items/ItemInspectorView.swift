import SwiftUI

struct ItemDetailView: View {
    @Bindable var store: ProjectStore
    let reference: ItemInspectorReference
    let allowsOpeningNewWindow: Bool
    @Bindable var editingSession: ItemEditingSession
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openWindow) private var openWindow
    @State private var showsPreview = false
    @State private var editAfterLoading = false
    @State private var isInspectorPresented = true
    @State private var inspectorWidth: CGFloat = 300
    @State private var pendingInspectorWidthUpdate: Task<Void, Never>?
    @State private var isArchiving = false
    @State private var operationErrorMessage: String?

    private static let inspectorMinimumWidth: CGFloat = 260
    private static let inspectorMaximumWidth: CGFloat = 360

    private var item: ProjectItem? { store.item(for: reference) }
    private var isRefreshing: Bool { store.isRefreshingItem(reference) }
    private var canRequestEdit: Bool {
        guard let contentID = item?.contentId else { return false }
        return !isRefreshing && !isArchiving && !editingSession.isEditing && store.pendingContentEdits[contentID] == nil
    }
    private var canEdit: Bool { canRequestEdit && store.canEditItemContent(reference) }
    private var loadingReference: ItemInspectorReference? {
        guard canRequestEdit, let item else { return nil }
        switch store.itemDetailState(for: item) {
        case .idle, .loading: return reference
        case .loaded, .failed: return nil
        }
    }
    private var canArchive: Bool {
        item != nil && store.canEditProject(id: reference.projectID)
    }

    var body: some View {
        VStack(spacing: 0) {
            if let operationErrorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(operationErrorMessage)
                        .font(.callout)
                        .textSelection(.enabled)
                    Spacer()
                    Button("Dismiss", systemImage: "xmark") {
                        self.operationErrorMessage = nil
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.orange.opacity(0.12))
            }

            Group {
                if item != nil, store.project(id: reference.projectID) != nil {
                    if editingSession.reference == reference {
                        ItemContentEditorView(session: editingSession, showsPreview: $showsPreview).id(reference)
                    } else {
                        ItemDescriptionView(store: store, reference: reference)
                    }
                } else {
                    ContentUnavailableView("Item Unavailable", systemImage: "archivebox")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .frame(
            minWidth: allowsOpeningNewWindow ? nil : 560,
            minHeight: 520
        )
        .navigationTitle(item?.displayTitle ?? String(localized: "Item"))
        .background(WorkspaceKeyHandler(handle: handleDetailShortcut))
        .onExitCommand(perform: exitCommand)
        .toolbar {
            if editingSession.reference == reference {
                ToolbarItem(placement: .principal) {
                    Toggle("Preview", isOn: $showsPreview)
                        .toggleStyle(.button)
                        .keyboardShortcut("p", modifiers: .command)
                        .help(Text("Preview") + Text(" (⌘P)"))
                }
            }

            ToolbarItemGroup(placement: .secondaryAction) {
                Button("Refresh Item", systemImage: "arrow.clockwise", action: refreshItem)
                    .labelStyle(.iconOnly)
                    .help("Refresh Item")
                    .disabled(isRefreshing || isArchiving || editingSession.isEditing)

                if itemURL != nil {
                    Button(action: openInGitHub) {
                        Label(openInGitHubTitle, systemImage: "arrow.up.right.square")
                    }
                    .labelStyle(.iconOnly)
                    .help(openInGitHubTitle)
                }
                if allowsOpeningNewWindow {
                    Button("Open in New Window", systemImage: "macwindow", action: openInNewWindow)
                        .labelStyle(.iconOnly)
                        .help("Open in New Window")
                }
                if isRefreshing {
                    ProgressView().controlSize(.small)
                        .accessibilityLabel("Refreshing item")
                }
            }

            if canArchive {
                ToolbarGroupBoundary(placement: .secondaryAction)
                ToolbarItemGroup(placement: .secondaryAction) {
                    Button(role: .destructive, action: archiveItem) {
                        Label("Archive from Project", systemImage: "archivebox")
                    }
                    .labelStyle(.iconOnly)
                    .help("Archive from Project")
                    .disabled(isRefreshing || isArchiving || editingSession.isEditing)

                    if isArchiving {
                        ProgressView().controlSize(.small)
                            .accessibilityLabel("Archiving item")
                    }
                }
            }

            if editingSession.reference == reference {
                ToolbarItem(placement: .primaryAction) {
                    Button("Cancel") { editingSession.finishBeforeLeaving(in: store) }
                }
                ToolbarGroupBoundary(placement: .primaryAction)
                ToolbarItem(placement: .primaryAction) {
                    Button("Save") { editingSession.save(in: store) }
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut("s", modifiers: .command)
                        .disabled(!editingSession.canSave)
                }
            } else {
                ToolbarItem(placement: .primaryAction) {
                    Button("Edit", systemImage: "pencil", action: editItem)
                        .labelStyle(.iconOnly)
                        .disabled(!canEdit)
                        .help("Edit title and description")
                }
            }

            ToolbarItem(placement: .primaryAction) {
                inspectorToggle
            }
        }
        .inspector(isPresented: $isInspectorPresented) {
            ItemPropertiesView(
                store: store,
                reference: reference
            )
            .id(reference)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { width in
                scheduleInspectorWidthUpdate(width)
            }
            .inspectorColumnWidth(
                min: Self.inspectorMinimumWidth,
                ideal: inspectorWidth,
                max: Self.inspectorMaximumWidth
            )
        }
        .projectUsage(store: store, projectIDs: [reference.projectID])
        .focusedValue(\.itemCommandScope, true)
        .focusedSceneValue(\.workspaceCommandContext, commandContext)
        .task(id: item.map { "\($0.contentId ?? ""):\($0.updatedAt ?? "")" }) {
            guard let item,
                  item.contentId.flatMap({ store.pendingContentEdits[$0] }) == nil else { return }
            await store.loadItemDetail(for: item)
        }
        .onChange(of: loadingReference) { previous, _ in
            guard editAfterLoading else { return }
            editAfterLoading = false
            if previous == reference { editItem() }
        }
        .onChange(of: editingSession.reference) { _, _ in
            showsPreview = false
        }
        .onDisappear {
            editAfterLoading = false
            pendingInspectorWidthUpdate?.cancel()
        }
    }

    private var inspectorToggle: some View {
        Button(
            isInspectorPresented ? String(localized: "Hide Inspector") : String(localized: "Show Inspector"),
            systemImage: "sidebar.right", action: toggleInspector
        )
        .labelStyle(.iconOnly)
        .help(isInspectorPresented ? String(localized: "Hide Inspector") : String(localized: "Show Inspector"))
    }

    private var itemURL: URL? {
        item?.url.flatMap(URL.init(string:))
    }

    private var openInGitHubTitle: String {
        switch item?.contentType {
        case .issue: String(localized: "Open Issue")
        case .pullRequest: String(localized: "Open Pull Request")
        case .draftIssue: String(localized: "Open Draft Item")
        case .redacted, .none: String(localized: "Open in GitHub")
        }
    }

    private var commandContext: WorkspaceCommandContext {
        WorkspaceCommandContext(
            itemReference: reference,
            refresh: .init(
                id: "refresh-item",
                title: String(localized: "Refresh Item"),
                isEnabled: isRefreshing == false && isArchiving == false && !editingSession.isEditing,
                keywords: "r refresh reload 刷新", shortcut: .refresh, symbol: "arrow.clockwise", group: .itemActions, perform: refreshItem
            ),
            editItem: .init(
                id: "edit-item",
                title: String(localized: "Edit Item…"),
                isEnabled: canEdit,
                keywords: "edit 编辑", shortcut: .edit, symbol: "pencil", group: .itemActions, perform: editItem
            ),
            toggleInspector: .init(
                id: "toggle-item-inspector",
                title: isInspectorPresented ? String(localized: "Hide Inspector") : String(localized: "Show Inspector"),
                keywords: "inspector 检查器", shortcut: .inspector, symbol: "sidebar.right", group: .itemActions, perform: toggleInspector
            ),
            openInGitHub: itemURL.map { _ in
                .init(
                    id: "open-item-in-github",
                    title: openInGitHubTitle,
                    keywords: "github 打开条目", symbol: "arrow.up.right.square", group: .itemActions, perform: openInGitHub
                )
            }
        )
    }

    private func openInGitHub() {
        guard let itemURL else { return }
        NSWorkspace.shared.open(itemURL)
    }

    private func openInNewWindow() {
        openWindow(id: "item-detail", value: reference)
    }

    private var exitCommand: (() -> Void)? {
        if editingSession.reference == reference {
            return {
                guard (NSApp.keyWindow?.firstResponder as? NSTextInputClient)?.hasMarkedText() != true else { return }
                editingSession.finishBeforeLeaving(in: store)
            }
        }
        return allowsOpeningNewWindow && !editingSession.isEditing ? { dismiss() } : nil
    }

    // Text editors handle Escape through onExitCommand. Reading and preview can have no focused view.
    private func handleDetailShortcut(_ event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])
        if modifiers.isEmpty, event.keyCode == 53, let exitCommand {
            if !event.isARepeat { exitCommand() }
            return true
        }
        guard modifiers == .command, event.charactersIgnoringModifiers?.lowercased() == "e" else { return false }
        if loadingReference != nil {
            editAfterLoading = true
            return true
        }
        guard canEdit else { return false }
        editItem()
        return true
    }

    private func editItem() {
        guard canEdit, let item,
              case .loaded(let detail) = store.itemDetailState(for: item) else { return }
        editingSession.begin(reference, detail: detail)
    }

    private func refreshItem() {
        guard !editingSession.isEditing else { return }
        operationErrorMessage = nil
        Task {
            do {
                try await store.refreshItem(reference)
            } catch is CancellationError {
                return
            } catch {
                operationErrorMessage = String(localized: "Item refresh failed: \(error.localizedDescription)")
            }
        }
    }

    private func toggleInspector() {
        pendingInspectorWidthUpdate?.cancel()
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            isInspectorPresented.toggle()
        }
    }

    private func scheduleInspectorWidthUpdate(_ width: CGFloat) {
        guard isInspectorPresented,
              Self.inspectorMinimumWidth...Self.inspectorMaximumWidth ~= width else { return }

        pendingInspectorWidthUpdate?.cancel()
        pendingInspectorWidthUpdate = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            guard Task.isCancelled == false, isInspectorPresented else { return }
            inspectorWidth = width
        }
    }

    private func archiveItem() {
        guard let item, isArchiving == false else { return }
        isArchiving = true
        operationErrorMessage = nil
        Task {
            do {
                try await store.archiveItem(item, in: reference.projectID)
                dismiss()
            } catch is CancellationError {
            } catch {
                operationErrorMessage = error.localizedDescription
            }
            isArchiving = false
        }
    }
}

/// Each detached detail window keeps its own unsaved draft.
struct ItemDetailWindowView: View {
    let store: ProjectStore
    let reference: ItemInspectorReference
    @State private var editingSession = ItemEditingSession()

    var body: some View {
        ItemDetailView(store: store, reference: reference, allowsOpeningNewWindow: false,
                       editingSession: editingSession)
            .background(ItemEditWindowCloseGuard(session: editingSession, store: store))
    }
}
