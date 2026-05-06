import WidgetKit
import SwiftUI

// §11 — placeholder; deeper polish in Phase H.
@main
struct VaultWidgetBundle: WidgetBundle {
    var body: some Widget {
        VaultWidget()
    }
}

struct VaultWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "VaultWidget", provider: VaultWidgetProvider()) { entry in
            VaultWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) { SharedTheme.background }
        }
        .configurationDisplayName("Vault")
        .description("Your monthly budget at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct VaultWidgetEntry: TimelineEntry {
    let date: Date
    let payload: SnapshotPayload?
}

struct VaultWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> VaultWidgetEntry {
        VaultWidgetEntry(date: .now, payload: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (VaultWidgetEntry) -> Void) {
        completion(VaultWidgetEntry(date: .now, payload: readPayload()))
    }

    // §11.4 — static; only refreshed when the main app reloads timelines.
    func getTimeline(in context: Context, completion: @escaping (Timeline<VaultWidgetEntry>) -> Void) {
        completion(Timeline(entries: [VaultWidgetEntry(date: .now, payload: readPayload())], policy: .never))
    }

    private func readPayload() -> SnapshotPayload? {
        guard let defaults = UserDefaults(suiteName: SnapshotPayload.appGroup) else { return nil }
        return SnapshotPayload.read(from: defaults)
    }
}
