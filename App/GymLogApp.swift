import Foundation
import SwiftUI
import GymLogCore

@main
struct GymLogApp: App {
    @StateObject private var store = TrainingStore()
    var body: some Scene {
        WindowGroup {
            TabView {
                TrainingView(store: store)
                    .tabItem { Label("Training", systemImage: "dumbbell.fill") }
                ProgressViewScreen(store: store)
                    .tabItem { Label("Fortschritt", systemImage: "chart.xyaxis.line") }
            }
            .tint(GymStyle.accent)
            .preferredColorScheme(.dark)
        }
    }
}

enum GymStyle {
    static let accent = Color(red: 0.80, green: 0.98, blue: 0.42)
    static let background = Color(red: 0.055, green: 0.07, blue: 0.07)
    static let panel = Color(red: 0.10, green: 0.12, blue: 0.12)
}

@MainActor
final class TrainingStore: ObservableObject {
    @Published private(set) var log = TrainingLog()
    @Published private(set) var loadError: String?
    private let file: LogFile

    init() {
        file = LogFile(url: URL.applicationSupportDirectory
            .appendingPathComponent("GymLog", isDirectory: true)
            .appendingPathComponent("training-v1.json"))
        reload()
    }

    func reload() {
        do {
            log = try file.load()
            loadError = nil
        } catch {
            loadError = "Die Trainingsdaten lassen sich nicht lesen. Die Datei wurde nicht überschrieben."
        }
    }

    func change(_ update: (inout TrainingLog) throws -> Void) throws {
        if loadError != nil { throw StorageUnavailable() }
        var copy = log
        try update(&copy)
        try file.save(copy)
        log = copy
    }

    private struct StorageUnavailable: LocalizedError {
        var errorDescription: String? { "Speichern ist nicht möglich, solange die Trainingsdaten nicht geladen sind." }
    }
}

struct TrainingView: View {
    @ObservedObject var store: TrainingStore
    @State private var entryKind: ExerciseKind?
    @State private var error: String?
    @State private var finished = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("TRAININGSLOG", systemImage: "bolt.fill")
                            .font(.caption.weight(.bold)).tracking(3).foregroundStyle(GymStyle.accent)
                        Text("Dein nächster Satz.")
                            .font(.largeTitle.bold()).fontDesign(.rounded)
                            .accessibilityAddTraits(.isHeader)
                        Text("\(store.log.trainingCountThisWeek()) Trainings diese Woche")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 16)
                }.listRowBackground(GymStyle.panel)

                if let loadError = store.loadError {
                    Section {
                        Text(loadError)
                        Button("Erneut versuchen", action: store.reload)
                    }
                } else if let workout = store.log.activeWorkout {
                    Section("Aktives Training") {
                        Button { entryKind = .strength } label: { Label("Satz eintragen", systemImage: ExerciseKind.strength.icon) }
                        Button { entryKind = .treadmill } label: { Label("Laufband eintragen", systemImage: ExerciseKind.treadmill.icon) }
                    }
                    Section("Heute erfasst") {
                        if workout.entries.isEmpty { Text("Noch keine Einträge").foregroundStyle(.secondary) }
                        ForEach(workout.entries) { entry in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(store.log.exercises.first { $0.id == entry.exerciseID }?.name ?? "Übung").font(.headline)
                                Text(entry.measurement.summary).foregroundStyle(.secondary)
                            }
                            .swipeActions {
                                Button(role: .destructive) {
                                    change { $0.removeEntry(entry.id) }
                                } label: { Label("Entfernen", systemImage: "trash") }
                            }
                        }
                    }
                    Section {
                        if workout.entries.isEmpty {
                            Button("Leeres Training verwerfen", role: .destructive) { change { $0.discardEmptyWorkout() } }
                        } else {
                            Button {
                                do { try store.change { try $0.finish() }; finished = true }
                                catch { self.error = error.localizedDescription }
                            } label: { Label("Training abschließen", systemImage: "checkmark.circle.fill") }
                        }
                    }
                } else {
                    Section {
                        Button { change { $0.start() } } label: {
                            Label("Training starten", systemImage: "plus.circle.fill").font(.headline)
                        }
                        if finished { Label("Training gespeichert. Gut gemacht!", systemImage: "checkmark.seal") }
                    }
                }
            }
            .navigationTitle("GymLog")
            .scrollContentBackground(.hidden)
            .background(GymStyle.background)
            .sheet(item: $entryKind) { EntryEditor(store: store, kind: $0) }
            .alert("Training", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(error ?? "") }
        }
    }

    private func change(_ edit: (inout TrainingLog) throws -> Void) {
        do { try store.change(edit); finished = false }
        catch { self.error = error.localizedDescription }
    }
}
