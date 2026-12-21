import Charts
import SwiftUI
import GymLogCore

struct ProgressViewScreen: View {
    @ObservedObject var store: TrainingStore

    var body: some View {
        NavigationStack {
            List {
                if let loadError = store.loadError {
                    Text(loadError)
                } else if store.log.workouts.isEmpty {
                    ContentUnavailableView(
                        "Dein Fortschritt beginnt hier",
                        systemImage: "chart.line.uptrend.xyaxis",
                        description: Text("Schließe dein erstes Training ab. Danach findest du hier deine Werte wieder.")
                    )
                } else {
                    Section("Entwicklung pro Übung") {
                        ForEach(store.log.exercises.filter { !store.log.progress(for: $0).isEmpty }) { exercise in
                            NavigationLink {
                                ExerciseHistory(log: store.log, exercise: exercise)
                            } label: {
                                Label(exercise.name, systemImage: exercise.kind.icon)
                            }
                        }
                    }
                    Section("Abgeschlossene Trainings") {
                        ForEach(store.log.workouts) { workout in
                            NavigationLink {
                                List(workout.entries) { entry in
                                    VStack(alignment: .leading) {
                                        Text(store.log.exercises.first { $0.id == entry.exerciseID }?.name ?? "Übung").font(.headline)
                                        Text(entry.measurement.summary).foregroundStyle(.secondary)
                                    }
                                }
                                .navigationTitle(workout.startedAt.formatted(date: .abbreviated, time: .omitted))
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(workout.startedAt.formatted(date: .abbreviated, time: .shortened))
                                    Text("\(workout.entries.count) Einträge").foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(GymStyle.background)
            .navigationTitle("Fortschritt")
        }
    }
}

private struct ExerciseHistory: View {
    let log: TrainingLog
    let exercise: Exercise
    private var points: [ProgressPoint] { log.progress(for: exercise) }
    private var unit: String { exercise.kind == .strength ? "kg" : "km" }

    var body: some View {
        List {
            Section(exercise.kind == .strength ? "Höchstes Gewicht je Training" : "Gesamtdistanz je Training") {
                if let last = points.last {
                    LabeledContent("Zuletzt", value: "\(last.value.formatted(.number.precision(.fractionLength(0...2)))) \(unit)")
                }
                Chart(points) { point in
                    LineMark(x: .value("Datum", point.date), y: .value(unit, point.value))
                        .foregroundStyle(GymStyle.accent)
                    PointMark(x: .value("Datum", point.date), y: .value(unit, point.value))
                        .foregroundStyle(GymStyle.accent)
                }
                .chartYAxisLabel(unit)
                .frame(height: 175)
                if points.count == 1 { Text("Ab dem zweiten Training siehst du einen Verlauf.").foregroundStyle(.secondary) }
            }
            Section("Frühere Einträge") {
                ForEach(log.workouts) { workout in
                    let entries = workout.entries.filter { $0.exerciseID == exercise.id }
                    if !entries.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(workout.startedAt.formatted(date: .abbreviated, time: .omitted)).font(.headline)
                            ForEach(entries) { Text($0.measurement.summary).foregroundStyle(.secondary) }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle(exercise.name)
    }
}
