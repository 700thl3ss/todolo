import Foundation
import SwiftUI

enum TaskPriority: Int, Codable, CaseIterable, Identifiable, Hashable {
    case none = 0
    case low = 1
    case medium = 2
    case high = 3

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .none: return "None"
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        }
    }

    var tintColor: Color {
        switch self {
        case .none: return .clear
        case .low: return Color(hex: "#38BDF8")
        case .medium: return Color(hex: "#F59E0B")
        case .high: return Color(hex: "#EF4444")
        }
    }
}

struct TodoItem: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var title: String
    var isCompleted: Bool
    var priority: TaskPriority
    var notes: String
    var dueDate: Date?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        isCompleted: Bool = false,
        priority: TaskPriority = .none,
        notes: String = "",
        dueDate: Date? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.isCompleted = isCompleted
        self.priority = priority
        self.notes = notes
        self.dueDate = dueDate
        self.createdAt = createdAt
    }

    var shortDueLabel: String? {
        guard let dueDate else { return nil }
        let cal = Calendar.current
        if cal.isDateInToday(dueDate) { return "Today" }
        if cal.isDateInTomorrow(dueDate) { return "Tomorrow" }
        if cal.isDateInYesterday(dueDate) { return "Yesterday" }
        let fmt = DateFormatter()
        fmt.dateFormat = "MMM d"
        return fmt.string(from: dueDate)
    }

    var isOverdue: Bool {
        guard let dueDate, !isCompleted else { return false }
        return Calendar.current.startOfDay(for: dueDate) < Calendar.current.startOfDay(for: Date())
    }
}

enum BackgroundStyle: String, Codable, CaseIterable, Identifiable, Hashable {
    case solid
    case gradient
    case photo

    var id: String { rawValue }

    var label: String {
        switch self {
        case .solid: return "Solid"
        case .gradient: return "Gradient"
        case .photo: return "Photo"
        }
    }
}

enum GradientDirection: String, Codable, CaseIterable, Identifiable, Hashable {
    case topToBottom
    case leadingToTrailing
    case topLeadingToBottomTrailing
    case bottomLeadingToTopTrailing

    var id: String { rawValue }

    var label: String {
        switch self {
        case .topToBottom: return "Vertical"
        case .leadingToTrailing: return "Horizontal"
        case .topLeadingToBottomTrailing: return "Diagonal ↘"
        case .bottomLeadingToTopTrailing: return "Diagonal ↗"
        }
    }

    var startPoint: UnitPoint {
        switch self {
        case .topToBottom: return .top
        case .leadingToTrailing: return .leading
        case .topLeadingToBottomTrailing: return .topLeading
        case .bottomLeadingToTopTrailing: return .bottomLeading
        }
    }

    var endPoint: UnitPoint {
        switch self {
        case .topToBottom: return .bottom
        case .leadingToTrailing: return .trailing
        case .topLeadingToBottomTrailing: return .bottomTrailing
        case .bottomLeadingToTopTrailing: return .topTrailing
        }
    }
}

enum FontFamilyOption: String, Codable, CaseIterable, Identifiable, Hashable {
    case system
    case rounded
    case serif
    case monospaced

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "Sans"
        case .rounded: return "Rounded"
        case .serif: return "Serif"
        case .monospaced: return "Mono"
        }
    }

    var design: Font.Design {
        switch self {
        case .system: return .default
        case .rounded: return .rounded
        case .serif: return .serif
        case .monospaced: return .monospaced
        }
    }
}

enum FontWeightOption: String, Codable, CaseIterable, Identifiable, Hashable {
    case regular
    case medium
    case semibold
    case bold

    var id: String { rawValue }

    var label: String {
        switch self {
        case .regular: return "Regular"
        case .medium: return "Medium"
        case .semibold: return "Semibold"
        case .bold: return "Bold"
        }
    }

    var weight: Font.Weight {
        switch self {
        case .regular: return .regular
        case .medium: return .medium
        case .semibold: return .semibold
        case .bold: return .bold
        }
    }
}

enum TextAlignOption: String, Codable, CaseIterable, Identifiable, Hashable {
    case leading
    case center
    case trailing

    var id: String { rawValue }

    var label: String {
        switch self {
        case .leading: return "Left"
        case .center: return "Center"
        case .trailing: return "Right"
        }
    }

    var icon: String {
        switch self {
        case .leading: return "text.alignleft"
        case .center: return "text.aligncenter"
        case .trailing: return "text.alignright"
        }
    }

    var horizontalAlignment: HorizontalAlignment {
        switch self {
        case .leading: return .leading
        case .center: return .center
        case .trailing: return .trailing
        }
    }

    var frameAlignment: Alignment {
        switch self {
        case .leading: return .leading
        case .center: return .center
        case .trailing: return .trailing
        }
    }

    var textAlignment: TextAlignment {
        switch self {
        case .leading: return .leading
        case .center: return .center
        case .trailing: return .trailing
        }
    }
}

enum CheckboxStyleOption: String, Codable, CaseIterable, Identifiable, Hashable {
    case circle
    case roundedSquare
    case square
    case diamond
    case heart
    case star
    case bullet

    var id: String { rawValue }

    var label: String {
        switch self {
        case .circle: return "Circle"
        case .roundedSquare: return "Rounded"
        case .square: return "Square"
        case .diamond: return "Diamond"
        case .heart: return "Heart"
        case .star: return "Star"
        case .bullet: return "Bullet"
        }
    }

    var uncheckedSymbol: String {
        switch self {
        case .circle: return "circle"
        case .roundedSquare: return "app"
        case .square: return "square"
        case .diamond: return "diamond"
        case .heart: return "heart"
        case .star: return "star"
        case .bullet: return "smallcircle.filled.circle"
        }
    }

    var checkedSymbol: String {
        switch self {
        case .circle: return "checkmark.circle.fill"
        case .roundedSquare: return "checkmark.square.fill"
        case .square: return "checkmark.square.fill"
        case .diamond: return "diamond.fill"
        case .heart: return "heart.fill"
        case .star: return "star.fill"
        case .bullet: return "checkmark.circle.fill"
        }
    }
}

enum RowDensity: String, Codable, CaseIterable, Identifiable, Hashable {
    case compact
    case comfortable
    case cozy

    var id: String { rawValue }

    var label: String {
        switch self {
        case .compact: return "Compact"
        case .comfortable: return "Normal"
        case .cozy: return "Cozy"
        }
    }

    var rowSpacing: CGFloat {
        switch self {
        case .compact: return 4
        case .comfortable: return 7
        case .cozy: return 11
        }
    }

    var contentPadding: CGFloat {
        switch self {
        case .compact: return 11
        case .comfortable: return 14
        case .cozy: return 17
        }
    }
}

struct WidgetStyle: Codable, Equatable, Hashable {
    var backgroundStyle: BackgroundStyle
    var backgroundHex: String
    var gradientEndHex: String
    var gradientDirection: GradientDirection
    var photoFilename: String?
    var photoOverlayOpacity: Double
    var photoOverlayDark: Bool

    var textHex: String
    var completedTextHex: String
    var accentHex: String
    var dividerHex: String

    var fontFamily: FontFamilyOption
    var fontWeight: FontWeightOption
    var fontSize: Double
    var titleFontSize: Double
    var alignment: TextAlignOption

    var checkboxStyle: CheckboxStyleOption
    var density: RowDensity

    var showHeader: Bool
    var showIcon: Bool
    var showCounter: Bool
    var showProgressBar: Bool
    var showDividers: Bool
    var strikethroughCompleted: Bool
    var hideCompletedInWidget: Bool
    var moveCompletedToBottom: Bool

    static let `default` = ThemePreset.midnightIndigo.style

    var backgroundColor: Color { Color(hex: backgroundHex) }
    var gradientEndColor: Color { Color(hex: gradientEndHex) }
    var textColor: Color { Color(hex: textHex) }
    var completedTextColor: Color { Color(hex: completedTextHex) }
    var accentColor: Color { Color(hex: accentHex) }
    var dividerColor: Color { Color(hex: dividerHex) }

    func itemFont(scale: Double = 1.0) -> Font {
        .system(size: max(10, fontSize * scale), weight: fontWeight.weight, design: fontFamily.design)
    }

    func titleFont(scale: Double = 1.0) -> Font {
        .system(size: max(11, titleFontSize * scale), weight: .bold, design: fontFamily.design)
    }
}

struct TodoList: Identifiable, Codable, Equatable, Hashable {
    var id: UUID
    var name: String
    var iconName: String
    var items: [TodoItem]
    var style: WidgetStyle
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        iconName: String = "checklist",
        items: [TodoItem] = [],
        style: WidgetStyle = .default,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.items = items
        self.style = style
        self.createdAt = createdAt
    }

    var completedCount: Int {
        items.filter(\.isCompleted).count
    }

    var remainingCount: Int {
        items.count - completedCount
    }

    var progress: Double {
        guard !items.isEmpty else { return 0 }
        return Double(completedCount) / Double(items.count)
    }

    func orderedItems(forWidget: Bool) -> [TodoItem] {
        var result = items
        if forWidget && style.hideCompletedInWidget {
            result = result.filter { !$0.isCompleted }
        }
        if style.moveCompletedToBottom {
            let active = result.filter { !$0.isCompleted }
            let done = result.filter { $0.isCompleted }
            return active + done
        }
        return result
    }
}

struct TodoloDocument: Codable {
    var version: Int = 1
    var lists: [TodoList]
    var updatedAt: Date = Date()
}

enum ListIconCatalog {
    static let all: [String] = [
        "checklist", "sun.max.fill", "moon.stars.fill", "star.fill",
        "cart.fill", "bag.fill", "briefcase.fill", "book.fill",
        "graduationcap.fill", "dumbbell.fill", "heart.fill", "bolt.fill",
        "flame.fill", "leaf.fill", "house.fill", "calendar",
        "clock.fill", "bell.fill", "flag.fill", "bookmark.fill",
        "sparkles", "lightbulb.fill", "laptopcomputer", "gamecontroller.fill",
        "music.note", "airplane", "car.fill", "fork.knife",
        "cup.and.saucer.fill", "pill.fill", "dollarsign.circle.fill", "gift.fill"
    ]
}
