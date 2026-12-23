import SwiftUI
import WidgetKit

/// Raccourci « Lecture de la Bible » : un toucher ouvre l'app sur le prochain passage.
/// Sans groupe d'apps, le widget ne lit pas les données de l'app : il n'affiche pas le passage.
struct ReadingEntry: TimelineEntry {
  let date: Date
}

struct ReadingProvider: TimelineProvider {
  func placeholder(in context: Context) -> ReadingEntry { ReadingEntry(date: Date()) }

  func getSnapshot(in context: Context, completion: @escaping (ReadingEntry) -> Void) {
    completion(ReadingEntry(date: Date()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<ReadingEntry>) -> Void) {
    completion(Timeline(entries: [ReadingEntry(date: Date())], policy: .never))
  }
}

struct ReadingWidgetView: View {
  private var french: Bool { Locale.preferredLanguages.first?.hasPrefix("fr") ?? false }

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Image(systemName: "book.fill").font(.title)
      Spacer(minLength: 0)
      Text(french ? "Lecture de la Bible" : "Bible reading").font(.headline)
      Text(french ? "Continuer" : "Continue").font(.caption).foregroundColor(.secondary)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .widgetURL(URL(string: "everary://widget/reading?homeWidget"))
  }
}

@main
struct ReadingWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "ReadingWidget", provider: ReadingProvider()) { _ in
      if #available(iOS 17.0, *) {
        ReadingWidgetView().containerBackground(.background, for: .widget)
      } else {
        ReadingWidgetView().padding()
      }
    }
    .configurationDisplayName("Everary")
    .description("Bible")
    .supportedFamilies([.systemSmall, .systemMedium])
  }
}
