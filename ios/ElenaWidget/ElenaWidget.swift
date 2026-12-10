// SPEC-326 — Widget de Elena: ayuno y metas básicas del día sin abrir la app.
// Cuatro tamaños (iOS 16): pantalla de bloqueo rectangular y circular, y
// pequeño (también en StandBy) y mediano de inicio.
//
// El tiempo de ayuno lo cuenta el propio widget (`Text(start, style: .timer)`):
// siempre está al día aunque la app no se abra. Todo lo demás son horas que
// escribió la app y que aquí solo se comparan con el reloj.

import SwiftUI
import WidgetKit

// MARK: - Entrada de la línea de tiempo

struct ElenaEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
    let hideOnLock: Bool
}

// MARK: - Proveedor

struct ElenaProvider: TimelineProvider {
    /// Datos de ejemplo para la galería y el marcador de posición: un ayuno
    /// de 16 h con 13 h 20 min y 1 de 4 metas, con un avance de ejemplo (V4,
    /// sin estimado). No son datos de nadie.
    private func sampleEntry(now: Date = Date()) -> ElenaEntry {
        let start = now.addingTimeInterval(-(13 * 3600 + 20 * 60))
        let snapshot = WidgetSnapshot(
            kind: .fasting,
            fastStart: start,
            fastTarget: start.addingTimeInterval(16 * 3600),
            windowEnd: start.addingTimeInterval(24 * 3600),
            closeDay: start.addingTimeInterval(24.5 * 3600),
            stale: start.addingTimeInterval(50 * 3600),
            metasValidUntil: start.addingTimeInterval(24.5 * 3600),
            goals: WidgetGoals(sleep: true, water: false, exercise: false, meals: false),
            progress: WidgetProgress(
                sleep: WidgetPillarAmount(cur: 480, goal: 480),
                water: WidgetPillarAmount(cur: 1250, goal: 2500),
                exercise: WidgetPillarAmount(cur: 10, goal: 20),
                meals: WidgetPillarAmount(cur: 0, goal: 2))
        )
        return ElenaEntry(date: now, snapshot: snapshot, hideOnLock: false)
    }

    private func currentEntry(now: Date = Date()) -> ElenaEntry {
        return ElenaEntry(
            date: now,
            snapshot: WidgetSnapshot.decode(WidgetStorage.readSnapshotJSON()),
            hideOnLock: WidgetStorage.hideOnLock
        )
    }

    func placeholder(in context: Context) -> ElenaEntry { sampleEntry() }

    func getSnapshot(in context: Context, completion: @escaping (ElenaEntry) -> Void) {
        completion(context.isPreview ? sampleEntry() : currentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ElenaEntry>) -> Void) {
        let now = Date()
        let current = currentEntry(now: now)
        let snapshot = current.snapshot
        // Una entrada ahora y una en cada instante de cambio: meta del ayuno
        // (E2), "Cierra tu día" (E4), metas vencidas y datos vencidos (E7), más
        // cada hora de ayuno para las horas y el anillo del circular.
        let dates = Array(
            Set([now] + snapshot.changeDates(after: now) + snapshot.hourlyDates(after: now))
        ).sorted()
        let entries = dates.map {
            ElenaEntry(date: $0, snapshot: snapshot, hideOnLock: current.hideOnLock)
        }
        // Sin recarga propia: la app escribe y pide redibujar cuando algo cambia.
        completion(Timeline(entries: entries, policy: .never))
    }
}

// MARK: - Widget

struct ElenaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetStorage.widgetKind, provider: ElenaProvider()) { entry in
            ElenaWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Elena")
        .description("Tu ayuno y tus metas de hoy, sin abrir la app.")
        .supportedFamilies([
            .accessoryRectangular, .accessoryCircular, .systemSmall, .systemMedium,
        ])
    }
}

@main
struct ElenaWidgetBundle: WidgetBundle {
    var body: some Widget {
        ElenaWidget()
    }
}
