import AppIntents
import Foundation
import WidgetKit

struct TodoListEntity: AppEntity, Identifiable, Hashable {
    var id: String
    var name: String
    var iconName: String

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "To-Do List"
    static var defaultQuery = TodoListEntityQuery()

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            image: .init(systemName: iconName)
        )
    }

    init(id: String, name: String, iconName: String = "checklist") {
        self.id = id
        self.name = name
        self.iconName = iconName
    }

    init(list: TodoList) {
        self.id = list.id.uuidString
        self.name = list.name
        self.iconName = list.iconName
    }
}

struct TodoListEntityQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [TodoListEntity] {
        let lists = SharedStore.shared.loadLists()
        let map = Dictionary(uniqueKeysWithValues: lists.map { ($0.id.uuidString, $0) })
        return identifiers.compactMap { map[$0] }.map(TodoListEntity.init(list:))
    }

    func suggestedEntities() async throws -> [TodoListEntity] {
        SharedStore.shared.loadLists().map(TodoListEntity.init(list:))
    }

    func defaultResult() async -> TodoListEntity? {
        SharedStore.shared.loadLists().first.map(TodoListEntity.init(list:))
    }
}

struct ListWidgetConfigIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Select List"
    static var description = IntentDescription("Choose which Todolo list this widget displays.")

    @Parameter(title: "List")
    var list: TodoListEntity?

    init() {}

    init(list: TodoListEntity?) {
        self.list = list
    }
}

struct ToggleTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Toggle Task"
    static var description = IntentDescription("Marks a task as completed or incomplete directly from the widget.")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "List ID")
    var listID: String

    @Parameter(title: "Task ID")
    var taskID: String

    init() {
        self.listID = ""
        self.taskID = ""
    }

    init(listID: UUID, taskID: UUID) {
        self.listID = listID.uuidString
        self.taskID = taskID.uuidString
    }

    func perform() async throws -> some IntentResult {
        if let lID = UUID(uuidString: listID),
           let tID = UUID(uuidString: taskID) {
            SharedStore.shared.toggleTask(listID: lID, taskID: tID)
        }
        return .result()
    }
}

enum TodoloDeepLink {
    static func listURL(id: UUID) -> URL {
        URL(string: "todolo://list/\(id.uuidString)")!
    }

    static func quickAddURL(id: UUID) -> URL {
        URL(string: "todolo://add/\(id.uuidString)")!
    }
}
