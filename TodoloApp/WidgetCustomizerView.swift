import PhotosUI
import SwiftUI
import UIKit

struct WidgetCustomizerView: View {
    @EnvironmentObject private var viewModel: TodoloViewModel
    @Environment(\.dismiss) private var dismiss

    let listID: UUID

    @State private var previewSize: WidgetCardSize = .medium
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var showingApplyAllConfirmation = false

    private var list: TodoList? {
        viewModel.list(for: listID)
    }

    var body: some View {
        NavigationStack {
            if let currentList = list {
                VStack(spacing: 0) {
                    previewStage(for: currentList)

                    Form {
                        presetsSection(currentList: currentList)
                        backgroundSection(currentList: currentList)
                        colorsSection(currentList: currentList)
                        typographySection(currentList: currentList)
                        checkboxAndLayoutSection(currentList: currentList)
                        identitySection(currentList: currentList)

                        Section {
                            Button {
                                showingApplyAllConfirmation = true
                            } label: {
                                Label("Apply This Style to All Lists", systemImage: "square.on.square")
                            }
                        }
                    }
                }
                .navigationTitle("Customize Widget")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") {
                            viewModel.forceRefreshWidgets()
                            dismiss()
                        }
                        .fontWeight(.semibold)
                    }
                }
                .confirmationDialog(
                    "Apply this theme, font, and layout to every list?",
                    isPresented: $showingApplyAllConfirmation,
                    titleVisibility: .visible
                ) {
                    Button("Apply to All Lists") {
                        viewModel.applyStyleToAllLists(currentList.style)
                    }
                    Button("Cancel", role: .cancel) {}
                }
                .onChange(of: selectedPhotoItem) { _, newItem in
                    guard let newItem else { return }
                    Task {
                        if let data = try? await newItem.loadTransferable(type: Data.self),
                           let uiImage = UIImage(data: data) {
                            await MainActor.run {
                                viewModel.setBackgroundPhoto(uiImage, for: listID)
                            }
                        }
                    }
                }
            } else {
                ContentUnavailableView("List Not Found", systemImage: "exclamationmark.triangle")
            }
        }
    }

    @ViewBuilder
    private func previewStage(for currentList: TodoList) -> some View {
        VStack(spacing: 10) {
            Picker("Size", selection: $previewSize.animation(.snappy(duration: 0.22))) {
                ForEach(WidgetCardSize.allCases) { size in
                    Text(size.label).tag(size)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.top, 8)

            let targetSize = previewSize.previewSize
            let previewHeight = previewSize == .large ? min(targetSize.height, 250) : targetSize.height

            WidgetCardView(
                list: currentList,
                size: previewSize,
                isInteractiveWidget: false,
                onPreviewToggle: { taskID in
                    withAnimation(.snappy(duration: 0.2)) {
                        viewModel.toggleTask(in: listID, taskID: taskID)
                    }
                }
            )
            .frame(maxWidth: targetSize.width)
            .frame(height: previewHeight)
            .background(WidgetBackgroundView(style: currentList.style))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.16), radius: 14, x: 0, y: 6)
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

    @ViewBuilder
    private func presetsSection(currentList: TodoList) -> some View {
        Section("Themes") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(ThemePreset.all) { preset in
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                viewModel.updateStyle(for: listID) { style in
                                    let savedPhoto = style.photoFilename
                                    style = preset.style
                                    style.photoFilename = savedPhoto
                                }
                            }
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
                                    .frame(width: 60, height: 42)
                                    .overlay(
                                        VStack(alignment: .leading, spacing: 3) {
                                            HStack(spacing: 3) {
                                                Image(systemName: preset.style.checkboxStyle.checkedSymbol)
                                                    .font(.system(size: 8))
                                                    .foregroundStyle(preset.style.accentColor)
                                                Capsule()
                                                    .fill(preset.style.textColor.opacity(0.8))
                                                    .frame(width: 24, height: 3)
                                            }
                                            HStack(spacing: 3) {
                                                Image(systemName: preset.style.checkboxStyle.uncheckedSymbol)
                                                    .font(.system(size: 8))
                                                    .foregroundStyle(preset.style.accentColor)
                                                Capsule()
                                                    .fill(preset.style.textColor.opacity(0.45))
                                                    .frame(width: 18, height: 3)
                                            }
                                        }
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(Color.primary.opacity(0.14), lineWidth: 1)
                                    )

                                Text(preset.name)
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(.primary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    @ViewBuilder
    private func backgroundSection(currentList: TodoList) -> some View {
        Section("Background") {
            Picker("Style", selection: styleBinding(\.backgroundStyle)) {
                ForEach(BackgroundStyle.allCases) { option in
                    Text(option.label).tag(option)
                }
            }
            .pickerStyle(.segmented)

            switch currentList.style.backgroundStyle {
            case .solid:
                ColorPicker("Background Color", selection: hexColorBinding(\.backgroundHex), supportsOpacity: false)

            case .gradient:
                ColorPicker("Start Color", selection: hexColorBinding(\.backgroundHex), supportsOpacity: false)
                ColorPicker("End Color", selection: hexColorBinding(\.gradientEndHex), supportsOpacity: false)
                Picker("Direction", selection: styleBinding(\.gradientDirection)) {
                    ForEach(GradientDirection.allCases) { dir in
                        Text(dir.label).tag(dir)
                    }
                }

            case .photo:
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label(
                        currentList.style.photoFilename == nil ? "Choose Photo from Library" : "Change Background Photo",
                        systemImage: "photo.on.rectangle.angled"
                    )
                }

                Toggle("Dark Readability Tint", isOn: styleBinding(\.photoOverlayDark))

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Tint Opacity")
                        Spacer()
                        Text("\(Int(currentList.style.photoOverlayOpacity * 100))%")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    Slider(value: styleBinding(\.photoOverlayOpacity), in: 0.0...0.85, step: 0.05)
                }

                if currentList.style.photoFilename != nil {
                    Button(role: .destructive) {
                        viewModel.removeBackgroundPhoto(for: listID)
                    } label: {
                        Label("Remove Photo", systemImage: "trash")
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func colorsSection(currentList: TodoList) -> some View {
        Section("Colors") {
            ColorPicker("Accent & Checkboxes", selection: hexColorBinding(\.accentHex), supportsOpacity: false)
            ColorPicker("Task Text", selection: hexColorBinding(\.textHex), supportsOpacity: false)
            ColorPicker("Completed / Muted Text", selection: hexColorBinding(\.completedTextHex), supportsOpacity: false)
            ColorPicker("Dividers & Progress Track", selection: hexColorBinding(\.dividerHex), supportsOpacity: false)
        }
    }

    @ViewBuilder
    private func typographySection(currentList: TodoList) -> some View {
        Section("Typography & Alignment") {
            Picker("Font", selection: styleBinding(\.fontFamily)) {
                ForEach(FontFamilyOption.allCases) { opt in
                    Text(opt.label).tag(opt)
                }
            }
            .pickerStyle(.segmented)

            Picker("Weight", selection: styleBinding(\.fontWeight)) {
                ForEach(FontWeightOption.allCases) { opt in
                    Text(opt.label).tag(opt)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Task Font Size")
                    Spacer()
                    Text("\(Int(currentList.style.fontSize)) pt")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Slider(value: styleBinding(\.fontSize), in: 11...22, step: 1)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Header Font Size")
                    Spacer()
                    Text("\(Int(currentList.style.titleFontSize)) pt")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Slider(value: styleBinding(\.titleFontSize), in: 12...24, step: 1)
            }

            Picker("Alignment", selection: styleBinding(\.alignment)) {
                ForEach(TextAlignOption.allCases) { opt in
                    Image(systemName: opt.icon).tag(opt)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    @ViewBuilder
    private func checkboxAndLayoutSection(currentList: TodoList) -> some View {
        Section("Checkboxes & Layout") {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(CheckboxStyleOption.allCases) { option in
                        let selected = currentList.style.checkboxStyle == option
                        Button {
                            viewModel.updateStyle(for: listID) { $0.checkboxStyle = option }
                        } label: {
                            VStack(spacing: 4) {
                                Image(systemName: option.checkedSymbol)
                                    .font(.title3)
                                    .foregroundStyle(selected ? currentList.style.accentColor : .primary)
                                    .frame(width: 44, height: 36)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                                            .fill(selected ? currentList.style.accentColor.opacity(0.18) : Color.secondary.opacity(0.1))
                                    )
                                Text(option.label)
                                    .font(.caption2)
                                    .foregroundStyle(.primary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }

            Picker("Spacing", selection: styleBinding(\.density)) {
                ForEach(RowDensity.allCases) { d in
                    Text(d.label).tag(d)
                }
            }
            .pickerStyle(.segmented)

            Toggle("Show Title Header", isOn: styleBinding(\.showHeader))
            if currentList.style.showHeader {
                Toggle("Show List Icon", isOn: styleBinding(\.showIcon))
                Toggle("Show Task Counter", isOn: styleBinding(\.showCounter))
                Toggle("Show Progress Bar", isOn: styleBinding(\.showProgressBar))
            }
            Toggle("Show Row Dividers", isOn: styleBinding(\.showDividers))
            Toggle("Strikethrough Completed", isOn: styleBinding(\.strikethroughCompleted))
            Toggle("Move Completed to Bottom", isOn: styleBinding(\.moveCompletedToBottom))
            Toggle("Hide Completed on Widget", isOn: styleBinding(\.hideCompletedInWidget))
        }
    }

    @ViewBuilder
    private func identitySection(currentList: TodoList) -> some View {
        Section("List Name & Icon") {
            TextField("List name", text: Binding(
                get: { currentList.name },
                set: { newValue in
                    var copy = currentList
                    copy.name = newValue
                    viewModel.updateList(copy)
                }
            ))

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 10) {
                ForEach(ListIconCatalog.all, id: \.self) { symbol in
                    Button {
                        var copy = currentList
                        copy.iconName = symbol
                        viewModel.updateList(copy)
                    } label: {
                        Image(systemName: symbol)
                            .font(.system(size: 16, weight: .semibold))
                            .frame(width: 36, height: 36)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(currentList.iconName == symbol ? currentList.style.accentColor.opacity(0.22) : Color.secondary.opacity(0.1))
                            )
                            .foregroundStyle(currentList.iconName == symbol ? currentList.style.accentColor : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func styleBinding<T>(_ keyPath: WritableKeyPath<WidgetStyle, T>) -> Binding<T> {
        Binding(
            get: { viewModel.list(for: listID)?.style[keyPath: keyPath] ?? WidgetStyle.default[keyPath: keyPath] },
            set: { newValue in
                viewModel.updateStyle(for: listID) { $0[keyPath: keyPath] = newValue }
            }
        )
    }

    private func hexColorBinding(_ keyPath: WritableKeyPath<WidgetStyle, String>) -> Binding<Color> {
        Binding(
            get: { Color(hex: viewModel.list(for: listID)?.style[keyPath: keyPath] ?? "#4F46E5") },
            set: { newColor in
                viewModel.updateStyle(for: listID) { $0[keyPath: keyPath] = newColor.toHex() }
            }
        )
    }
}
