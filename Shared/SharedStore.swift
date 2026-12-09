import Foundation
import UIKit
import WidgetKit

struct AppGroupResolution {
    let containerURL: URL
    let groupID: String?
    let source: String

    var isSharedContainer: Bool { groupID != nil }
}

enum AppGroupResolver {
    static let defaultGroupID = "group.com.todolo.app"

    static func resolve() -> AppGroupResolution {
        let fm = FileManager.default

        // 1. AltStore / SideStore rewritten ALTAppGroups in Info.plist
        if let altGroups = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] {
            for group in altGroups where !group.isEmpty {
                if let url = fm.containerURL(forSecurityApplicationGroupIdentifier: group) {
                    return AppGroupResolution(containerURL: url, groupID: group, source: "ALTAppGroups")
                }
            }
        }

        // 2. Embedded mobileprovision entitlements (handles Sideloadly / ESign / Feather / custom Team IDs)
        for group in groupsFromEmbeddedProvisioningProfile() {
            if let url = fm.containerURL(forSecurityApplicationGroupIdentifier: group) {
                return AppGroupResolution(containerURL: url, groupID: group, source: "Provisioning Profile")
            }
        }

        // 3. Default compiled App Group
        if let url = fm.containerURL(forSecurityApplicationGroupIdentifier: defaultGroupID) {
            return AppGroupResolution(containerURL: url, groupID: defaultGroupID, source: "Default Entitlement")
        }

        // 4. Local Documents fallback (e.g. simulator or stripped entitlements)
        let docs = fm.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        return AppGroupResolution(containerURL: docs, groupID: nil, source: "Local Fallback (Widget Sync Disabled)")
    }

    private static func groupsFromEmbeddedProvisioningProfile() -> [String] {
        guard let profileURL = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let rawData = try? Data(contentsOf: profileURL),
              let rawString = String(data: rawData, encoding: .isoLatin1),
              let startRange = rawString.range(of: "<plist"),
              let endRange = rawString.range(of: "</plist>") else {
            return []
        }

        let plistXML = String(rawString[startRange.lowerBound..<endRange.upperBound])
        guard let plistData = plistXML.data(using: .utf8),
              let plist = try? PropertyListSerialization.propertyList(from: plistData, options: [], format: nil) as? [String: Any],
              let entitlements = plist["Entitlements"] as? [String: Any],
              let groups = entitlements["com.apple.security.application-groups"] as? [String] else {
            return []
        }
        return groups
    }
}

final class SharedStore {
    static let shared = SharedStore()

    let resolution: AppGroupResolution
    private let dataURL: URL
    private let imagesDirectoryURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    private init() {
        let resolved = AppGroupResolver.resolve()
        self.resolution = resolved
        self.dataURL = resolved.containerURL.appendingPathComponent("todolo_data.json")
        self.imagesDirectoryURL = resolved.containerURL.appendingPathComponent("images", isDirectory: true)

        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        self.encoder = enc

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec

        try? FileManager.default.createDirectory(at: imagesDirectoryURL, withIntermediateDirectories: true)
    }

    func loadLists() -> [TodoList] {
        var loaded: [TodoList]?
        var coordError: NSError?
        let coordinator = NSFileCoordinator(filePresenter: nil)

        coordinator.coordinate(readingItemAt: dataURL, options: [], error: &coordError) { url in
            guard let data = try? Data(contentsOf: url),
                  let doc = try? self.decoder.decode(TodoloDocument.self, from: data) else {
                return
            }
            loaded = doc.lists
        }

        if let lists = loaded, !lists.isEmpty {
            return lists
        }

        if FileManager.default.fileExists(atPath: dataURL.path) {
            return loaded ?? []
        }

        let starter = Self.makeStarterLists()
        saveLists(starter, reloadWidgets: false)
        return starter
    }

    func saveLists(_ lists: [TodoList], reloadWidgets: Bool = true) {
        let doc = TodoloDocument(version: 1, lists: lists, updatedAt: Date())
        guard let data = try? encoder.encode(doc) else { return }

        var coordError: NSError?
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(writingItemAt: dataURL, options: .forReplacing, error: &coordError) { url in
            try? data.write(to: url, options: .atomic)
        }

        if reloadWidgets {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    @discardableResult
    func toggleTask(listID: UUID, taskID: UUID) -> [TodoList] {
        var lists = loadLists()
        guard let listIndex = lists.firstIndex(where: { $0.id == listID }),
              let taskIndex = lists[listIndex].items.firstIndex(where: { $0.id == taskID }) else {
            return lists
        }
        lists[listIndex].items[taskIndex].isCompleted.toggle()
        saveLists(lists, reloadWidgets: true)
        return lists
    }

    func exportJSONData() -> Data? {
        let doc = TodoloDocument(version: 1, lists: loadLists(), updatedAt: Date())
        return try? encoder.encode(doc)
    }

    func importJSONData(_ data: Data) throws -> [TodoList] {
        let doc = try decoder.decode(TodoloDocument.self, from: data)
        saveLists(doc.lists, reloadWidgets: true)
        return doc.lists
    }

    // MARK: - Background Photos (Stored inside shared App Group so Widgets can read them)

    func saveBackgroundImage(_ image: UIImage, for listID: UUID) -> String? {
        let resized = downscaleForWidget(image: image, maxDimension: 900)
        guard let jpegData = resized.jpegData(compressionQuality: 0.78) else { return nil }
        let filename = "\(listID.uuidString).jpg"
        let targetURL = imagesDirectoryURL.appendingPathComponent(filename)
        do {
            try FileManager.default.createDirectory(at: imagesDirectoryURL, withIntermediateDirectories: true)
            try jpegData.write(to: targetURL, options: .atomic)
            return filename
        } catch {
            return nil
        }
    }

    func loadBackgroundImage(named filename: String?) -> UIImage? {
        guard let filename, !filename.isEmpty else { return nil }
        let url = imagesDirectoryURL.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    func deleteBackgroundImage(named filename: String?) {
        guard let filename, !filename.isEmpty else { return }
        let url = imagesDirectoryURL.appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: url)
    }

    private func downscaleForWidget(image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        let longest = max(size.width, size.height)
        guard longest > maxDimension, longest > 0 else { return image }
        let scale = maxDimension / longest
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    private static func makeStarterLists() -> [TodoList] {
        [
            TodoList(
                name: "Today",
                iconName: "sun.max.fill",
                items: [
                    TodoItem(title: "Tap a circle on the widget to check it off", priority: .high),
                    TodoItem(title: "Long-press widget → Edit Widget to pick a list"),
                    TodoItem(title: "Customize colors, fonts & backgrounds", priority: .medium),
                    TodoItem(title: "Add a second widget for another list", isCompleted: true)
                ],
                style: ThemePreset.midnightIndigo.style
            ),
            TodoList(
                name: "Groceries",
                iconName: "cart.fill",
                items: [
                    TodoItem(title: "Eggs & Milk"),
                    TodoItem(title: "Avocados"),
                    TodoItem(title: "Matcha powder"),
                    TodoItem(title: "Sourdough bread", isCompleted: true)
                ],
                style: ThemePreset.matchaCream.style
            )
        ]
    }
}
