import SwiftUI

struct ListDetailView: View {
    @EnvironmentObject private var viewModel: TodoloViewModel
    let listID: UUID

    @State private var newTaskTitle = ""
    @State private var newTaskPriority: TaskPriority = .none
    @State private var newTaskHasDueDate = false
    @State private var newTaskDueDate = Date()

    @State private var showingCustomizer = false
    @State private var editingTask: TodoItem?
    @State private var showWidgetPreviewBanner = true
    @FocusState private var isQuickAddFocused: Bool

    private var currentList: TodoList? {
        viewModel.list(for: listID)
    }

    var body: some View {
        Group {
            if let list = currentList {
                VStack(spacing: 0) {
                    List {
                        if showWidgetPreviewBanner {
                            Section {
                                VStack(spacing: 10) {
                                    WidgetCardView(
                                        list: list,
                                        size: .medium,
                                        isInteractiveWidget: false,
                                        onPreviewToggle: { taskID in
                                            withAnimation(.snappy(duration: 0.2)) {
                                                viewModel.toggleTask(in: listID, taskID: taskID)
                                            }
                                        }
                                    )
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 164)
                                    .background(WidgetBackgroundView(style: list.style))
                                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                                    .shadow(color: .black.opacity(0.12), radius: 10, x: 0, y: 5)

                                    HStack {
                                        Text("Live Widget Preview")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                        Spacer()
                                        Button {
                                            showingCustomizer = true
                                        } label: {
                                            Label("Customize", systemImage: "paintbrush.fill")
                                                .font(.caption.weight(.semibold))
                                        }
                                        .buttonStyle(.bordered)
                                        .controlSize(.mini)
                                    }
                                }
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                                .listRowBackground(Color.clear)
                            }
                        }

                        Section {
                            if list.items.isEmpty {
                                VStack(spacing: 8) {
                                    Image(systemName: "checkmark.circle")
                                        .font(.system(size: 30))
                                        .foregroundStyle(.secondary)
                                    Text("No tasks yet")
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(.secondary)
                                    Text("Type below to add your first task.")
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 24)
                                .listRowBackground(Color.clear)
                            } else {
                                let ordered = list.orderedItems(forWidget: false)
                                ForEach(ordered) { item in
                                    taskRow(item, style: list.style)
                                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                            Button(role: .destructive) {
                                                withAnimation {
                                                    viewModel.deleteTask(in: listID, taskID: item.id)
                                                }
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                        }
                                        .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                            Button {
                                                withAnimation {
                                                    viewModel.toggleTask(in: listID, taskID: item.id)
                                                }
                                            } label: {
                                                Label(
                                                    item.isCompleted ? "Undo" : "Done",
                                                    systemImage: item.isCompleted ? "arrow.uturn.backward" : "checkmark"
                                                )
                                            }
                                            .tint(list.style.accentColor)
                                        }
                                }
                                .onMove { source, destination in
                                    if !list.style.moveCompletedToBottom {
                                        viewModel.moveTasks(in: listID, from: source, to: destination)
                                    } else {
                                        reorderWithDisplayedIndices(list: list, ordered: ordered, from: source, to: destination)
                                    }
                                }
                            }
                        } header: {
                            HStack {
                                Text("Tasks (\(list.remainingCount) remaining)")
                                Spacer()
                                if list.completedCount > 0 {
                                    Button("Clear Done") {
                                        withAnimation {
                                            viewModel.clearCompleted(in: listID)
                                        }
                                    }
                                    .font(.caption.weight(.semibold))
                                    .textCase(nil)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)

                    quickAddBar(accentColor: list.style.accentColor)
                }
                .navigationTitle(list.name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showingCustomizer = true
                        } label: {
                            Image(systemName: "paintbrush.fill")
                        }
                    }

                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button {
                                withAnimation { showWidgetPreviewBanner.toggle() }
                            } label: {
                                Label(
                                    showWidgetPreviewBanner ? "Hide Preview" : "Show Preview",
                                    systemImage: showWidgetPreviewBanner ? "eye.slash" : "eye"
                                )
                            }

                            Button {
                                viewModel.updateStyle(for: listID) { $0.hideCompletedInWidget.toggle() }
                            } label: {
                                Label(
                                    list.style.hideCompletedInWidget ? "Show Done on Widget" : "Hide Done on Widget",
                                    systemImage: "checkmark.circle"
                                )
                            }

                            if list.completedCount > 0 {
                                Button(role: .destructive) {
                                    withAnimation { viewModel.clearCompleted(in: listID) }
                                } label: {
                                    Label("Clear Completed", systemImage: "trash")
                                }
                            }

                            Divider()

                            Button {
                                viewModel.forceRefreshWidgets()
                            } label: {
                                Label("Refresh Widget", systemImage: "arrow.clockwise")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
                    }
                }
                .sheet(isPresented: $showingCustomizer) {
                    WidgetCustomizerView(listID: listID)
                }
                .sheet(item: $editingTask) { task in
                    TaskEditorSheet(task: task, accentColor: list.style.accentColor) { updated in
                        viewModel.updateTask(in: listID, task: updated)
                    } onDelete: {
                        viewModel.deleteTask(in: listID, taskID: task.id)
                    }
                }
                .onAppear {
                    if viewModel.focusQuickAddForListID == listID {
                        viewModel.focusQuickAddForListID = nil
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            isQuickAddFocused = true
                        }
                    }
                }
            } else {
                ContentUnavailableView("List Deleted", systemImage: "trash")
            }
        }
    }

    @ViewBuilder
    private func taskRow(_ item: TodoItem, style: WidgetStyle) -> some View {
        HStack(spacing: 12) {
            Button {
                withAnimation(.snappy(duration: 0.2)) {
                    viewModel.toggleTask(in: listID, taskID: item.id)
                }
            } label: {
                Image(systemName: item.isCompleted ? style.checkboxStyle.checkedSymbol : style.checkboxStyle.uncheckedSymbol)
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(item.isCompleted ? style.accentColor : style.accentColor.opacity(0.8))
            }
            .buttonStyle(.plain)

            Button {
                editingTask = item
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        if item.priority != .none && !item.isCompleted {
                            Circle()
                                .fill(item.priority.tintColor)
                                .frame(width: 7, height: 7)
                        }

                        Text(item.title)
                            .font(.body)
                            .foregroundStyle(item.isCompleted ? .secondary : .primary)
                            .strikethrough(item.isCompleted && style.strikethroughCompleted)
                            .multilineTextAlignment(.leading)
                    }

                    if !item.notes.isEmpty || item.shortDueLabel != nil {
                        HStack(spacing: 8) {
                            if let due = item.shortDueLabel {
                                Label(due, systemImage: "calendar")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(item.isOverdue ? .red : .secondary)
                            }
                            if !item.notes.isEmpty {
                                Text(item.notes)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private func quickAddBar(accentColor: Color) -> some View {
        VStack(spacing: 8) {
            Divider()

            if newTaskHasDueDate {
                HStack {
                    DatePicker("Due", selection: $newTaskDueDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .labelsHidden()
                    Spacer()
                    Button("Clear Date") {
                        newTaskHasDueDate = false
                    }
                    .font(.caption)
                }
                .padding(.horizontal, 16)
            }

            HStack(spacing: 10) {
                Menu {
                    Picker("Priority", selection: $newTaskPriority) {
                        ForEach(TaskPriority.allCases) { p in
                            Text(p.label).tag(p)
                        }
                    }
                } label: {
                    Image(systemName: newTaskPriority == .none ? "flag" : "flag.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(newTaskPriority == .none ? .secondary : newTaskPriority.tintColor)
                        .frame(width: 32, height: 32)
                        .background(Color(.tertiarySystemFill), in: Circle())
                }

                Button {
                    withAnimation { newTaskHasDueDate.toggle() }
                } label: {
                    Image(systemName: newTaskHasDueDate ? "calendar.badge.checkmark" : "calendar")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(newTaskHasDueDate ? accentColor : .secondary)
                        .frame(width: 32, height: 32)
                        .background(Color(.tertiarySystemFill), in: Circle())
                }

                TextField("Add a task...", text: $newTaskTitle)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .focused($isQuickAddFocused)
                    .submitLabel(.done)
                    .onSubmit(submitQuickAdd)

                Button(action: submitQuickAdd) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.secondary.opacity(0.4) : accentColor)
                }
                .disabled(newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 10)
        }
        .background(.ultraThinMaterial)
    }

    private func submitQuickAdd() {
        let title = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        withAnimation(.snappy(duration: 0.2)) {
            viewModel.addTask(
                to: listID,
                title: title,
                priority: newTaskPriority,
                dueDate: newTaskHasDueDate ? newTaskDueDate : nil
            )
        }
        newTaskTitle = ""
        newTaskPriority = .none
        newTaskHasDueDate = false
    }

    private func reorderWithDisplayedIndices(list: TodoList, ordered: [TodoItem], from source: IndexSet, to destination: Int) {
        var reordered = ordered
        reordered.move(fromOffsets: source, toOffset: destination)
        var updated = list
        updated.items = reordered
        viewModel.updateList(updated)
    }
}

struct TaskEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var draft: TodoItem
    @State private var hasDueDate: Bool
    @State private var dueDate: Date
    let accentColor: Color
    let onSave: (TodoItem) -> Void
    let onDelete: () -> Void

    init(task: TodoItem, accentColor: Color, onSave: @escaping (TodoItem) -> Void, onDelete: @escaping () -> Void) {
        _draft = State(initialValue: task)
        _hasDueDate = State(initialValue: task.dueDate != nil)
        _dueDate = State(initialValue: task.dueDate ?? Date())
        self.accentColor = accentColor
        self.onSave = onSave
        self.onDelete = onDelete
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Task") {
                    TextField("Task title", text: $draft.title, axis: .vertical)
                        .lineLimit(1...4)
                    Toggle("Completed", isOn: $draft.isCompleted)
                        .tint(accentColor)
                }

                Section("Details") {
                    Picker("Priority", selection: $draft.priority) {
                        ForEach(TaskPriority.allCases) { p in
                            Text(p.label).tag(p)
                        }
                    }

                    Toggle("Due Date", isOn: $hasDueDate.animation())
                        .tint(accentColor)

                    if hasDueDate {
                        DatePicker("Date", selection: $dueDate, displayedComponents: .date)
                    }
                }

                Section("Notes") {
                    TextField("Optional notes...", text: $draft.notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section {
                    Button(role: .destructive) {
                        onDelete()
                        dismiss()
                    } label: {
                        Label("Delete Task", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Edit Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        draft.title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
                        draft.dueDate = hasDueDate ? dueDate : nil
                        if !draft.title.isEmpty {
                            onSave(draft)
                        }
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
