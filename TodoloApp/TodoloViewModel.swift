import Foundation
import SwiftUI
import UIKit
import WidgetKit

@MainActor
final class TodoloViewModel: ObservableObject {
    @Published var lists: [TodoList] = []
    @Published var navigationPath = NavigationPath()
    @Published var focusQuickAddForListID: UUID?

    init() {
        reloadFromDisk()
    }

    func reloadFromDisk() {
        lists = SharedStore.shared.loadLists()
    }

    func persist(reloadWidgets: Bool = true) {
        SharedStore.shared.saveLists(lists, reloadWidgets: reloadWidgets)
    }

    func list(for id: UUID) -> TodoList? {
        lists.first(where: { $0.id == id })
    }

    func index(for id: UUID) -> Int? {
        lists.firstIndex(where: { $0.id == id })
    }

    @discardableResult
    func addList(name: String, iconName: String, style: WidgetStyle) -> TodoList {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let newList = TodoList(
            name: trimmed.isEmpty ? "New List" : trimmed,
            iconName: iconName,
            items: [],
            style: style
        )
        lists.append(newList)
        persist()
        return newList
    }

    func duplicateList(id: UUID) {
        guard let original = list(for: id) else { return }
        var copyStyle = original.style
        if let photo = SharedStore.shared.loadBackgroundImage(named: original.style.photoFilename) {
            let newID = UUID()
            copyStyle.photoFilename = SharedStore.shared.saveBackgroundImage(photo, for: newID)
            let copy = TodoList(
                id: newID,
                name: "\(original.name) Copy",
                iconName: original.iconName,
                items: original.items.map {
                    TodoItem(title: $0.title, isCompleted: $0.isCompleted, priority: $0.priority, notes: $0.notes, dueDate: $0.dueDate)
                },
                style: copyStyle
            )
            lists.append(copy)
        } else {
            let copy = TodoList(
                name: "\(original.name) Copy",
                iconName: original.iconName,
                items: original.items.map {
                    TodoItem(title: $0.title, isCompleted: $0.isCompleted, priority: $0.priority, notes: $0.notes, dueDate: $0.dueDate)
                },
                style: copyStyle
            )
            lists.append(copy)
        }
        persist()
    }

    func deleteList(id: UUID) {
        guard let idx = index(for: id) else { return }
        SharedStore.shared.deleteBackgroundImage(named: lists[idx].style.photoFilename)
        lists.remove(at: idx)
        persist()
    }

    func moveLists(from source: IndexSet, to destination: Int) {
        lists.move(fromOffsets: source, toOffset: destination)
        persist()
    }

    func updateList(_ updated: TodoList) {
        guard let idx = index(for: updated.id) else { return }
        lists[idx] = updated
        persist()
    }

    func updateStyle(for listID: UUID, _ mutate: (inout WidgetStyle) -> Void) {
        guard let idx = index(for: listID) else { return }
        mutate(&lists[idx].style)
        persist()
    }

    func applyStyleToAllLists(_ sourceStyle: WidgetStyle) {
        for idx in lists.indices {
            let existingPhoto = lists[idx].style.photoFilename
            var copied = sourceStyle
            if sourceStyle.backgroundStyle != .photo {
                copied.photoFilename = existingPhoto
            } else if let srcImg = SharedStore.shared.loadBackgroundImage(named: sourceStyle.photoFilename) {
                copied.photoFilename = SharedStore.shared.saveBackgroundImage(srcImg, for: lists[idx].id)
            }
            lists[idx].style = copied
        }
        persist()
    }

    func setBackgroundPhoto(_ image: UIImage, for listID: UUID) {
        guard let idx = index(for: listID) else { return }
        if let filename = SharedStore.shared.saveBackgroundImage(image, for: listID) {
            lists[idx].style.photoFilename = filename
            lists[idx].style.backgroundStyle = .photo
            persist()
        }
    }

    func removeBackgroundPhoto(for listID: UUID) {
        guard let idx = index(for: listID) else { return }
        SharedStore.shared.deleteBackgroundImage(named: lists[idx].style.photoFilename)
        lists[idx].style.photoFilename = nil
        if lists[idx].style.backgroundStyle == .photo {
            lists[idx].style.backgroundStyle = .gradient
        }
        persist()
    }

    // MARK: - Task Operations

    func addTask(
        to listID: UUID,
        title: String,
        priority: TaskPriority = .none,
        dueDate: Date? = nil,
        notes: String = ""
    ) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let idx = index(for: listID) else { return }
        let newTask = TodoItem(title: trimmed, priority: priority, notes: notes, dueDate: dueDate)
        lists[idx].items.insert(newTask, at: 0)
        persist()
    }

    func toggleTask(in listID: UUID, taskID: UUID) {
        guard let lIdx = index(for: listID),
              let tIdx = lists[lIdx].items.firstIndex(where: { $0.id == taskID }) else { return }
        lists[lIdx].items[tIdx].isCompleted.toggle()
        persist()
    }

    func updateTask(in listID: UUID, task: TodoItem) {
        guard let lIdx = index(for: listID),
              let tIdx = lists[lIdx].items.firstIndex(where: { $0.id == task.id }) else { return }
        lists[lIdx].items[tIdx] = task
        persist()
    }

    func deleteTask(in listID: UUID, taskID: UUID) {
        guard let lIdx = index(for: listID) else { return }
        lists[lIdx].items.removeAll { $0.id == taskID }
        persist()
    }

    func moveTasks(in listID: UUID, from source: IndexSet, to destination: Int) {
        guard let lIdx = index(for: listID) else { return }
        lists[lIdx].items.move(fromOffsets: source, toOffset: destination)
        persist()
    }

    func clearCompleted(in listID: UUID) {
        guard let lIdx = index(for: listID) else { return }
        lists[lIdx].items.removeAll { $0.isCompleted }
        persist()
    }

    func forceRefreshWidgets() {
        persist(reloadWidgets: true)
    }

    func importBackup(data: Data) throws {
        lists = try SharedStore.shared.importJSONData(data)
    }

    // MARK: - Deep Linking from Widgets

    func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == "todolo" else { return }
        reloadFromDisk()

        let action = url.host?.lowercased() ?? ""
        let idString = url.pathComponents.dropFirst().first ?? ""
        guard let targetID = UUID(uuidString: idString),
              list(for: targetID) != nil else {
            return
        }

        navigationPath = NavigationPath()
        navigationPath.append(targetID)

        if action == "add" {
            focusQuickAddForListID = targetID
        }
    }
}
