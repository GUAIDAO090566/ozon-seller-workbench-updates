import WidgetKit
import SwiftUI

struct Entry: TimelineEntry { let date: Date; let soc: Double?; let range: Double?; let charging: Bool }

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now, soc: 80, range: 404, charging: false) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        Task { completion(await fetch()) }
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        Task {
            let e = await fetch()
            completion(Timeline(entries: [e], policy: .after(Date().addingTimeInterval(15 * 60))))
        }
    }
    func fetch() async -> Entry {
        let c = try? await CarAPI.fetch()
        return Entry(date: .now, soc: c?.soc, range: c?.range_km, charging: c?.charging ?? false)
    }
}

struct WidgetView: View {
    var entry: Entry
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(entry.charging ? "深蓝 S07 · 充电中" : "深蓝 S07").font(.caption).foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(entry.soc.map { "\(Int($0))" } ?? "--").font(.system(size: 44, weight: .bold))
                Text("%").foregroundStyle(.secondary)
            }
            Text("续航 \(entry.range.map { "\(Int($0))" } ?? "--") km").font(.subheadline)
            ProgressView(value: (entry.soc ?? 0) / 100).tint(.green)
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

@main
struct DeepalWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DeepalWidget", provider: Provider()) { entry in
            if #available(iOS 17.0, *) {
                WidgetView(entry: entry).containerBackground(.white, for: .widget)
            } else { WidgetView(entry: entry).padding() }
        }
        .configurationDisplayName("深蓝电量")
        .description("电量与续航")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
