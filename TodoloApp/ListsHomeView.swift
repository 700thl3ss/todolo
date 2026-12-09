import SwiftUI

struct ListsHomeView: View {
    @EnvironmentObject private var viewModel: TodoloViewModel
    @State private var showingNewListSheet = false
    @State private var showingSettingsSheet = false
    @State private var customizingListID: UUID?

    private let columns = [
        GridItem(.adaptive(minimum: 162, maximum: 220), spacing: 14)
    ]

    var body: some View {
        NavigationStack(path: $viewModel.navigationPath) {
            Group {
                if viewModel.lists.isEmpty {
                    emptyHomeView
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(viewModel.lists) { list in
                                NavigationLink(value: list.id) {
                                    ListCardTile(list: list)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button {
                                        customizingListID = list.id
                                    } label: {
                                        Label("Customize Widget", systemImage: "paintbrush.fill")
                                    }

                                    Button {
                                        viewModel.duplicateList(id: list.id)
                                    } label: {
                                        Label("Duplicate", systemImage: "doc.on.doc")
                                    }

                                    Divider()

                                    Button(role: .destructive) {
                                        viewModel.deleteList(id: list.id)
                                    } label: {
                                        Label("Delete List", systemImage: "trash")
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        .padding(.bottom, 28)
                    }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Todolo")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSettingsSheet = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingNewListSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .navigationDestination(for: UUID.self) { listID in
                ListDetailView(listID: listID)
            }
            .sheet(isPresented: $showingNewListSheet) {
                NewListSheet()
            }
            .sheet(isPresented: $showingSettingsSheet) {
                SettingsView()
            }
            .sheet(item: Binding(
                get: { customizingListID.map { IdentifiableUUID(id: $0) } },
                set: { customizingListID = $0?.id }
            )) { item in
                WidgetCustomizerView(listID: item.id)
            }
        }
    }

    private var emptyHomeView: some View {
        ContentUnavailableView {
            Label("No Lists Yet", systemImage: "checklist")
        } description: {
            Text("Create a list to start adding tasks and custom Home Screen widgets.")
        } actions: {
            Button("Create List") {
                showingNewListSheet = true
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

struct IdentifiableUUID: Identifiable {
    let id: UUID
}

struct ListCardTile: View {
    let list: TodoList

    private var style: WidgetStyle { list.style }

    var body: some View {
        let previewItems = Array(list.orderedItems(forWidget: false).prefix(4))

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: list.iconName)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(style.accentColor)

                Text(list.name)
                    .font(style.titleFont(scale: 0.94))
                    .foregroundStyle(style.textColor)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Text("\(list.completedCount)/\(list.items.count)")
                    .font(.system(size: 11, weight: .semibold, design: style.fontFamily.design))
                    .foregroundStyle(style.completedTextColor)
                    .monospacedDigit()
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(style.dividerColor.opacity(0.5))
                    Capsule()
                        .fill(style.accentColor)
                        .frame(width: max(0, geo.size.width * list.progress))
                }
            }
            .frame(height: 3.5)

            if previewItems.isEmpty {
                Spacer(minLength: 4)
                Text("No tasks yet")
                    .font(.system(size: 12, weight: .medium, design: style.fontFamily.design))
                    .foregroundStyle(style.completedTextColor)
                Spacer(minLength: 4)
            } else {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(previewItems) { item in
                        HStack(spacing: 6) {
                            Image(systemName: item.isCompleted ? style.checkboxStyle.checkedSymbol : style.checkboxStyle.uncheckedSymbol)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(style.accentColor)
                            Text(item.title)
                                .font(.system(size: 12, weight: style.fontWeight.weight, design: style.fontFamily.design))
                                .foregroundStyle(item.isCompleted ? style.completedTextColor : style.textColor)
                                .strikethrough(item.isCompleted && style.strikethroughCompleted)
                                .lineLimit(1)
                        }
                    }
                }
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(height: 164, alignment: .topLeading)
        .background(WidgetBackgroundView(style: style))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
}

struct NewListSheet: View {
    @EnvironmentObject private var viewModel: TodoloViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var selectedIcon = "checklist"
    @State private var selectedPreset: ThemePreset = .midnightIndigo

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("e.g., Daily Goals, Study, Groceries", text: $name)
                        .submitLabel(.done)
                }

                Section("Theme Preset") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(ThemePreset.all) { preset in
                                Button {
                                    selectedPreset = preset
                                } label: {
                                    VStack(spacing: 5) {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(
                                                LinearGradient(
                                                    colors: [preset.style.backgroundColor, preset.style.gradientEndColor],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                            .frame(width: 58, height: 42)
                                            .overlay(
                                                Image(systemName: preset.style.checkboxStyle.checkedSymbol)
                                                    .font(.caption.bold())
                                                    .foregroundStyle(preset.style.accentColor)
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .strokeBorder(
                                                        selectedPreset.id == preset.id ? Color.accentColor : Color.primary.opacity(0.15),
                                                        lineWidth: selectedPreset.id == preset.id ? 2.5 : 1
                                                    )
                                            )
                                        Text(preset.name)
                                            .font(.caption2)
                                            .foregroundStyle(.primary)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(ListIconCatalog.all, id: \.self) { symbol in
                            Button {
                                selectedIcon = symbol
                            } label: {
                                Image(systemName: symbol)
                                    .font(.system(size: 17, weight: .semibold))
                                    .frame(width: 38, height: 38)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(selectedIcon == symbol ? selectedPreset.style.accentColor.opacity(0.22) : Color.secondary.opacity(0.1))
                                    )
                                    .foregroundStyle(selectedIcon == symbol ? selectedPreset.style.accentColor : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("New List")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let created = viewModel.addList(
                            name: name,
                            iconName: selectedIcon,
                            style: selectedPreset.style
                        )
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                            viewModel.navigationPath.append(created.id)
                        }
                    }
                    .fontWeight(.semibold)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
