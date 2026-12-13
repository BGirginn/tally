import ActivityKit
import SwiftUI
import WidgetKit

struct Shortcuts: TimelineProvider {
    struct Entry: TimelineEntry { let date = Date() }
    func placeholder(in context: Context) -> Entry { Entry() }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry())
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        completion(Timeline(entries: [Entry()], policy: .never))
    }
}

struct TallyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TallyActions", provider: Shortcuts()) { _ in
            let turkish = Locale.current.language.languageCode?.identifier == "tr"
            let links = HStack(spacing: 20) {
                Link("Tally +1", destination: URL(string: "tally://widget/increment")!)
                Link(turkish ? "Başlat" : "Start", destination: URL(string: "tally://widget/start")!)
                Link(turkish ? "Bitir" : "Finish", destination: URL(string: "tally://widget/finish")!)
            }.font(.headline).minimumScaleFactor(0.7)
            if #available(iOSApplicationExtension 17, *) {
                links.containerBackground(Color(hex: "C8F53C").opacity(0.16), for: .widget)
            } else {
                links
            }
        }
        .configurationDisplayName("Tally")
        .supportedFamilies([.systemMedium])
    }
}

struct TallyActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimerAttributes.self) { context in
            let accent = Color(hex: context.state.accentHex)
            HStack(spacing: 12) {
                Image(systemName: "timer")
                    .font(.title3.weight(.semibold))
                    .foregroundColor(accent)
                    .frame(width: 34, height: 34)
                    .background(accent.opacity(0.18))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.state.trackerName)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Text("Tally")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(context.state.start, style: .timer)
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
                    .foregroundColor(accent)
            }
            .padding()
            .privacySensitive()
        } dynamicIsland: { context in
            let accent = Color(hex: context.state.accentHex)
            let turkish = Locale.current.language.languageCode?.identifier == "tr"
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(accent)
                            .frame(width: 8, height: 8)
                        Text(context.state.trackerName)
                            .font(.headline)
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.start, style: .timer)
                        .font(.title2.weight(.bold))
                        .monospacedDigit()
                        .foregroundColor(accent)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text(turkish ? "Odak oturumu aktif" : "Focus session active")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("Tally")
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(accent)
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Circle()
                        .fill(accent)
                        .frame(width: 7, height: 7)
                    Text(context.state.trackerName)
                        .font(.caption2.weight(.semibold))
                        .lineLimit(1)
                        .frame(maxWidth: 64, alignment: .leading)
                }
            } compactTrailing: {
                Text(context.state.start, style: .timer)
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundColor(accent)
                    .frame(width: 48, alignment: .trailing)
            } minimal: {
                Image(systemName: "timer")
                    .foregroundColor(accent)
            }
        }
    }
}

private extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }
}

@main
struct TallyWidgets: WidgetBundle {
    var body: some Widget {
        TallyWidget()
        TallyActivity()
    }
}
