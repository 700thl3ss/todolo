import AppIntents
import SwiftUI
import WidgetKit

enum WidgetCardSize: String, CaseIterable, Identifiable {
    case small
    case medium
    case large

    var id: String { rawValue }

    var label: String {
        switch self {
        case .small: return "Small"
        case .medium: return "Medium"
        case .large: return "Large"
        }
    }

    var previewSize: CGSize {
        switch self {
        case .small: return CGSize(width: 168, height: 168)
        case .medium: return CGSize(width: 344, height: 168)
        case .large: return CGSize(width: 344, height: 356)
        }
    }

    init(family: WidgetFamily) {
        switch family {
        case .systemSmall: self = .small
        case .systemMedium: self = .medium
        case .systemLarge, .systemExtraLarge: self = .large
        default: self = .medium
        }
    }
}

struct WidgetBackgroundView: View {
    let style: WidgetStyle

    var body: some View {
        ZStack {
            switch style.backgroundStyle {
            case .solid:
                style.backgroundColor

            case .gradient:
                LinearGradient(
                    colors: [style.backgroundColor, style.gradientEndColor],
                    startPoint: style.gradientDirection.startPoint,
                    endPoint: style.gradientDirection.endPoint
                )

            case .photo:
                if let uiImage = SharedStore.shared.loadBackgroundImage(named: style.photoFilename) {
                    GeometryReader { geo in
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }
                    (style.photoOverlayDark ? Color.black : Color.white)
                        .opacity(style.photoOverlayOpacity)
                } else {
                    LinearGradient(
                        colors: [style.backgroundColor, style.gradientEndColor],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            }
        }
    }
}

struct WidgetCardView: View {
    let list: TodoList
    let size: WidgetCardSize
    var isInteractiveWidget: Bool = true
    var onPreviewToggle: ((UUID) -> Void)? = nil

    private var style: WidgetStyle { list.style }

    private var visibleItems: [TodoItem] {
        list.orderedItems(forWidget: true)
    }

    private var maxVisibleRows: Int {
        let headerCost: Double = style.showHeader ? (style.showProgressBar ? 34 : 26) : 0
        let availableHeight: Double
        switch size {
        case .small, .medium:
            availableHeight = 148 - (Double(style.density.contentPadding) * 2) - headerCost
        case .large:
            availableHeight = 336 - (Double(style.density.contentPadding) * 2) - headerCost
        }
        let rowHeight = max(18, style.fontSize * 1.38) + Double(style.density.rowSpacing) + (style.showDividers ? 2 : 0)
        return max(2, Int(floor(availableHeight / rowHeight)))
    }

    var body: some View {
        let itemsToShow = Array(visibleItems.prefix(maxVisibleRows))
        let overflowCount = max(0, visibleItems.count - itemsToShow.count)

        VStack(alignment: style.alignment.horizontalAlignment, spacing: style.density.rowSpacing) {
            if style.showHeader {
                headerView
            }

            if itemsToShow.isEmpty {
                emptyStateView
            } else {
                VStack(alignment: style.alignment.horizontalAlignment, spacing: style.density.rowSpacing) {
                    ForEach(Array(itemsToShow.enumerated()), id: \.element.id) { index, item in
                        taskRow(item)
                        if style.showDividers && index < itemsToShow.count - 1 {
                            Rectangle()
                                .fill(style.dividerColor.opacity(0.65))
                                .frame(height: 0.75)
                        }
                    }
                }
            }

            Spacer(minLength: 0)

            if overflowCount > 0 {
                HStack {
                    if style.alignment == .center || style.alignment == .trailing {
                        Spacer(minLength: 0)
                    }
                    Text("+\(overflowCount) more")
                        .font(.system(size: max(10, style.fontSize - 2.5), weight: .semibold, design: style.fontFamily.design))
                        .foregroundStyle(style.completedTextColor)
                    if style.alignment == .center || style.alignment == .leading {
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .padding(style.density.contentPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private var headerView: some View {
        VStack(alignment: style.alignment.horizontalAlignment, spacing: 5) {
            HStack(spacing: 6) {
                if style.alignment == .center || style.alignment == .trailing {
                    Spacer(minLength: 0)
                }

                if style.showIcon {
                    Image(systemName: list.iconName)
                        .font(.system(size: max(11, style.titleFontSize - 1), weight: .bold))
                        .foregroundStyle(style.accentColor)
                }

                Text(list.name)
                    .font(style.titleFont(scale: size == .small ? 0.92 : 1.0))
                    .foregroundStyle(style.textColor)
                    .lineLimit(1)

                if style.alignment == .leading {
                    Spacer(minLength: 4)
                }

                if style.showCounter {
                    Text("\(list.completedCount)/\(list.items.count)")
                        .font(.system(size: max(10, style.titleFontSize - 4), weight: .semibold, design: style.fontFamily.design))
                        .foregroundStyle(style.completedTextColor)
                        .monospacedDigit()
                }

                if isInteractiveWidget && size != .small {
                    Link(destination: TodoloDeepLink.quickAddURL(id: list.id)) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: max(14, style.titleFontSize)))
                            .foregroundStyle(style.accentColor)
                    }
                }

                if style.alignment == .center {
                    Spacer(minLength: 0)
                }
            }

            if style.showProgressBar {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(style.dividerColor.opacity(0.55))
                        Capsule()
                            .fill(style.accentColor)
                            .frame(width: max(0, geo.size.width * list.progress))
                    }
                }
                .frame(height: 3.5)
            }
        }
        .padding(.bottom, 2)
    }

    @ViewBuilder
    private func taskRow(_ item: TodoItem) -> some View {
        let iconSize = max(13, style.fontSize + 1.5)
        let rowContent = HStack(alignment: .center, spacing: 7) {
            if style.alignment == .trailing {
                Spacer(minLength: 0)
                taskTextStack(item)
                checkboxGlyph(item, size: iconSize)
            } else {
                if style.alignment == .center {
                    Spacer(minLength: 0)
                }
                checkboxGlyph(item, size: iconSize)
                taskTextStack(item)
                if style.alignment == .center {
                    Spacer(minLength: 0)
                } else {
                    Spacer(minLength: 0)
                }
            }

            if size != .small, let dueLabel = item.shortDueLabel {
                Text(dueLabel)
                    .font(.system(size: max(9, style.fontSize - 3.5), weight: .semibold, design: style.fontFamily.design))
                    .foregroundStyle(item.isOverdue ? Color(hex: "#EF4444") : style.completedTextColor)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1.5)
                    .background(
                        Capsule()
                            .fill((item.isOverdue ? Color(hex: "#EF4444") : style.dividerColor).opacity(0.22))
                    )
            }
        }
        .contentShape(Rectangle())

        if isInteractiveWidget {
            Button(intent: ToggleTaskIntent(listID: list.id, taskID: item.id)) {
                rowContent
            }
            .buttonStyle(.plain)
        } else {
            Button {
                onPreviewToggle?(item.id)
            } label: {
                rowContent
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func checkboxGlyph(_ item: TodoItem, size: CGFloat) -> some View {
        Image(systemName: item.isCompleted ? style.checkboxStyle.checkedSymbol : style.checkboxStyle.uncheckedSymbol)
            .font(.system(size: size, weight: .semibold))
            .foregroundStyle(item.isCompleted ? style.accentColor : style.accentColor.opacity(0.85))
    }

    @ViewBuilder
    private func taskTextStack(_ item: TodoItem) -> some View {
        HStack(spacing: 4) {
            if item.priority != .none && !item.isCompleted {
                Circle()
                    .fill(item.priority.tintColor)
                    .frame(width: 5.5, height: 5.5)
            }

            Text(item.title)
                .font(style.itemFont(scale: size == .small ? 0.92 : 1.0))
                .foregroundStyle(item.isCompleted ? style.completedTextColor : style.textColor)
                .strikethrough(item.isCompleted && style.strikethroughCompleted, color: style.completedTextColor)
                .lineLimit(1)
                .multilineTextAlignment(style.alignment.textAlignment)
        }
    }

    @ViewBuilder
    private var emptyStateView: some View {
        VStack(spacing: 5) {
            Spacer(minLength: 0)
            Image(systemName: list.items.isEmpty ? "plus.circle" : "checkmark.seal.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(style.accentColor.opacity(0.9))
            Text(list.items.isEmpty ? "No tasks yet" : "All done!")
                .font(.system(size: max(11, style.fontSize - 1), weight: .semibold, design: style.fontFamily.design))
                .foregroundStyle(style.completedTextColor)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}
