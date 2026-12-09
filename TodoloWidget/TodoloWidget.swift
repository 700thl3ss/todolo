import AppIntents
import SwiftUI
import WidgetKit

struct TodoloEntry: TimelineEntry {
    let date: Date
    let list: TodoList
}

struct TodoloTimelineProvider: AppIntentTimelineProvider {
    typealias Entry = TodoloEntry
    typealias Intent = ListWidgetConfigIntent

    func placeholder(in context: Context) -> TodoloEntry {
        TodoloEntry(date: Date(), list: Self.sampleList)
    }

    func snapshot(for configuration: ListWidgetConfigIntent, in context: Context) async -> TodoloEntry {
        TodoloEntry(date: Date(), list: resolveList(for: configuration))
    }

    func timeline(for configuration: ListWidgetConfigIntent, in context: Context) async -> Timeline<TodoloEntry> {
        let entry = TodoloEntry(date: Date(), list: resolveList(for: configuration))
        // Refresh periodically for "Today / Overdue" labels; task toggles trigger immediate reloads via WidgetCenter.
        let nextRefresh = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
        return Timeline(entries: [entry], policy: .after(nextRefresh))
    }

    private func resolveList(for configuration: ListWidgetConfigIntent) -> TodoList {
        let lists = SharedStore.shared.loadLists()
        if let requestedID = configuration.list?.id,
           let matched = lists.first(where: { $0.id.uuidString == requestedID }) {
            return matched
        }
        return lists.first ?? Self.sampleList
    }

    private static var sampleList: TodoList {
        TodoList(
            name: "Today",
            iconName: "sun.max.fill",
            items: [
                TodoItem(title: "Review notes"),
                TodoItem(title: "Buy groceries", priority: .medium),
                TodoItem(title: "Workout", isCompleted: true)
            ],
            style: ThemePreset.midnightIndigo.style
        )
    }
}

struct TodoloWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodoloEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryRectangular:
                lockScreenView
                    .containerBackground(.clear, for: .widget)
            default:
                WidgetCardView(
                    list: entry.list,
                    size: WidgetCardSize(family: family),
                    isInteractiveWidget: true
                )
                .containerBackground(for: .widget) {
                    WidgetBackgroundView(style: entry.list.style)
                }
            }
        }
        .widgetURL(TodoloDeepLink.listURL(id: entry.list.id))
    }

    private var lockScreenView: some View {
        let activeItems = entry.list.orderedItems(forWidget: true).filter { !$0.isCompleted }
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Image(systemName: entry.list.iconName)
                    .font(.caption2.bold())
                Text(entry.list.name)
                    .font(.caption.bold())
                    .lineLimit(1)
                Spacer(minLength: 2)
                Text("\(entry.list.remainingCount)")
                    .font(.caption2.weight(.semibold))
                    .monospacedDigit()
            }

            if activeItems.isEmpty {
                Text("All done!")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(activeItems.prefix(2)) { item in
                    HStack(spacing: 4) {
                        Image(systemName: entry.list.style.checkboxStyle.uncheckedSymbol)
                            .font(.system(size: 9))
                        Text(item.title)
                            .font(.caption2)
                            .lineLimit(1)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

struct TodoloListWidget: Widget {
    let kind: String = "TodoloListWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: ListWidgetConfigIntent.self,
            provider: TodoloTimelineProvider()
        ) { entry in
            TodoloWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Todolo List")
        .description("Interactive customizable to-do list widget. Long-press and tap Edit Widget to pick a list.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular])
        .contentMarginsDisabled()
    }
}

@main
struct TodoloWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodoloListWidget()
    }
}
