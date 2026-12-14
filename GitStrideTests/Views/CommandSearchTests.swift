import Foundation
import Testing

@testable import GitStride

struct CommandSearchTests {
    @Test func commandMatchingRanksTitlesBeforeAliasesAndSupportsLocalizedTerms() {
        #expect(CommandSearch.rank("  REFRESH  ", title: "Refresh") == 0)
        #expect(CommandSearch.rank("refresh", title: "Refresh Project") == 1)
        #expect(CommandSearch.rank("project", title: "Refresh Project") == 2)
        #expect(CommandSearch.rank("刷新", title: "Refresh", keywords: "刷新 reload") == 3)
        #expect(CommandSearch.rank("status move", title: "Change Status", keywords: "move") == 3)
        #expect(CommandSearch.rank("missing", title: "Refresh") == nil)
        #expect(CommandSearch.rank("r", title: "刷新当前项目", keywords: "r refresh reload") == 0)
        #expect(CommandSearch.rank("r", title: "刷新项目目录", keywords: "refresh reload") == 3)
    }

    @Test(arguments: [ProjectLayout.board, .roadmap])
    func itemCommandsRequireVisibleKeyboardFocus(_ layout: ProjectLayout) {
        #expect(ItemKeyboardNavigation.commandTarget(in: layout, selection: [], isSelecting: false,
                                                       focusedID: "a") == "a")
        #expect(ItemKeyboardNavigation.commandTarget(in: layout, selection: [], isSelecting: false,
                                                       focusedID: nil) == nil)
        #expect(ItemKeyboardNavigation.commandTarget(in: layout, selection: ["a"], isSelecting: true,
                                                       focusedID: "a") == nil)
    }

    @Test func tableCommandsFollowTheSelectedRowAndStopWhenCleared() {
        #expect(ItemKeyboardNavigation.commandTarget(in: .table, selection: ["b"], isSelecting: false,
                                                       focusedID: nil) == "b")
        #expect(ItemKeyboardNavigation.commandTarget(in: .table, selection: [], isSelecting: false,
                                                       focusedID: nil) == nil)
    }

    @Test func projectFocusUsesVisibleOrderAndRestoresTheOpenedItemOnlyWhileVisible() {
        let visible = ["a", "b", "c"]
        let opened = ItemInspectorReference(projectID: "project", itemID: "b")
        #expect(ProjectFocusRequest.first("project").target(in: visible) == "a")
        #expect(ProjectFocusRequest.first("project").target(in: []) == nil)
        #expect(ProjectFocusRequest.restore(opened).target(in: visible) == "b")
        #expect(ProjectFocusRequest.restore(opened).target(in: ["a", "c"]) == nil)
    }

    @Test func boardArrowsEnterAtTheOuterEdgesThenStayInTheFocusedColumn() {
        let columns = [[], ["a", "b"], [], ["c", "d"], []]
        #expect(ItemKeyboardNavigation.vertical(from: nil, columns: columns, offset: 1) == "a")
        #expect(ItemKeyboardNavigation.vertical(from: nil, columns: columns, offset: -1) == "d")
        #expect(ItemKeyboardNavigation.vertical(from: "d", columns: columns, offset: -1) == "c")
        #expect(ItemKeyboardNavigation.vertical(from: "c", columns: columns, offset: -1) == "c")
        #expect(ItemKeyboardNavigation.vertical(from: nil, columns: [[], []], offset: 1) == nil)
    }

    @Test func boardNavigationSkipsEmptyColumnsAndClampsRowAndColumnEdges() {
        let columns = [["a", "b", "c"], [], ["d"], ["e", "f"]]
        #expect(ItemKeyboardNavigation.horizontal(from: "c", columns: columns, offset: 1) == "d")
        #expect(ItemKeyboardNavigation.horizontal(from: "f", columns: columns, offset: -1) == "d")
        #expect(ItemKeyboardNavigation.horizontal(from: "a", columns: columns, offset: -1) == "a")
        #expect(ItemKeyboardNavigation.horizontal(from: nil, columns: [[], []], offset: 1) == nil)
    }

    @Test func navigationKeepsIdentityAcrossRefreshAndUsesANeighborAfterRemoval() {
        #expect(ItemKeyboardNavigation.next(from: nil, in: ["a", "b"], offset: 1) == "a")
        #expect(ItemKeyboardNavigation.next(from: nil, in: ["a", "b"], offset: -1) == "b")
        #expect(ItemKeyboardNavigation.next(from: "b", in: ["a", "b"], offset: 1) == "b")
        #expect(ItemKeyboardNavigation.reconciled("b", old: ["a", "b", "c"], new: ["c", "b"]) == "b")
        #expect(ItemKeyboardNavigation.reconciled("b", old: ["a", "b", "c"], new: ["a", "c"]) == "c")
        #expect(ItemKeyboardNavigation.reconciled("b", old: ["a", "b"], new: []) == nil)
        #expect(ItemKeyboardNavigation.reconciled(nil, old: ["a"], new: ["b"]) == nil)
    }
    @Test func rangeSelectionShrinksAcrossAnchorAndPreservesOtherSelections() {
        var range = ItemRangeSelection()
        let ids = ["a", "b", "c", "d", "e"]
        let first = range.extend(from: "b", to: "c", in: ids, selected: ["b", "e"])
        #expect(first == ["b", "c", "e"])
        let back = range.extend(from: "c", to: "b", in: ids, selected: first)
        #expect(back == ["b", "e"])
        #expect(range.extend(from: "b", to: "a", in: ids, selected: back) == ["a", "b", "e"])
        range.reset()
        #expect(range.extend(from: nil, to: "d", in: ids, selected: []) == ["d"])
    }

    @Test func rangeSelectionReanchorsAfterFocusOrVisibleItemsChange() {
        var range = ItemRangeSelection()
        _ = range.extend(from: "a", to: "b", in: ["a", "b", "c"], selected: [])
        #expect(range.extend(from: "c", to: "b", in: ["a", "b", "c"], selected: []) == ["b", "c"])
        #expect(range.extend(from: "b", to: "d", in: ["b", "d"], selected: ["a"]) == ["b", "d"])
    }
}
