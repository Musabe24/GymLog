import Foundation
import SwiftUI
import GymLogCore

struct EntryEditor: View {
    @ObservedObject var store: TrainingStore
    let kind: ExerciseKind
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var savedExercise: UUID?
    @State private var name = ""
    @State private var first = ""
    @State private var second = ""
    @State private var incline = ""
    @State private var error: String?
    @State private var didPrefill = false

    private var available: [Exercise] {
        store.log.exercises.filter { $0.kind == kind }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
    private var exerciseName: String {
        available.first { $0.id == savedExercise }?.name ?? name
    }
    private var previous: [TrainingEntry] {
        guard let exercise = store.log.exercise(named: exerciseName, kind: kind) else { return [] }
        return store.log.previousEntries(for: exercise.id)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Übung oder Gerät") {
                    if !available.isEmpty {
                        Picker("Übung", selection: Binding(get: { savedExercise }, set: { selected in
                            if savedExercise != selected { first = ""; second = ""; incline = "" }
                            savedExercise = selected
                        })) {
                            Text("Neu eingeben").tag(nil as UUID?)
                            ForEach(available) { Text($0.name).tag(Optional($0.id)) }
                        }
                    }
                    if savedExercise == nil {
                        TextField(kind == .strength ? "Z. B. Beinpresse" : "Z. B. Laufband 1", text: $name)
                            .textInputAutocapitalization(.sentences)
                            .accessibilityLabel("Name der Übung oder des Geräts")
                    }
                }
                if !previous.isEmpty {
                    Section {
                        ForEach(previous) { entry in
                            Button {
                                fill(entry.measurement)
                            } label: {
                                Label(entry.measurement.summary, systemImage: "arrow.down.to.line")
                                    .accessibilityHint("Werte aus dem letzten Training übernehmen")
                            }
                        }
                    } header: {
                        Text("Letztes Training")
                    } footer: {
                        Text("Tippe auf einen Eintrag, um die Werte zu übernehmen und anzupassen.")
                    }
                }

                Section(kind == .strength ? "Satz" : "Lauf") {
                    if kind == .strength {
                        numberField("Gewicht (kg)", text: $first)
                        numberField("Wiederholungen", text: $second, integer: true)
                    } else {
                        numberField("Dauer (min)", text: $first)
                        numberField("Distanz (km)", text: $second)
                        numberField("Steigung (%), optional", text: $incline)
                    }
                }
            }
            .onAppear {
                guard !didPrefill else { return }
                didPrefill = true
                // Repeated sets are common, even in the first ever session.
                if kind == .strength, let last = store.log.activeWorkout?.entries.last,
                   last.measurement.kind == .strength {
                    savedExercise = last.exerciseID
                    fill(last.measurement)
                }
            }
            .navigationTitle(kind == .strength ? "Satz eintragen" : "Lauf eintragen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Speichern", action: save).bold() }
            }
            .alert("Eintrag nicht gespeichert", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK", role: .cancel) {}
            } message: { Text(error ?? "") }
        }
    }

    private func numberField(_ label: String, text: Binding<String>, integer: Bool = false) -> some View {
        TextField(label, text: text)
            .keyboardType(integer ? .numberPad : .decimalPad)
            .accessibilityLabel(label)
    }

    private func fill(_ value: GymLogCore.Measurement) {
        func display(_ value: Double) -> String {
            value.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...6)))
        }
        switch value {
        case let .strength(kg, reps):
            first = display(kg); second = String(reps)
        case let .treadmill(minutes, km, grade):
            first = display(minutes); second = display(km); incline = grade.map(display) ?? ""
        }
    }

    private func save() {
        do {
            let value: GymLogCore.Measurement
            if kind == .strength {
                guard let kg = decimal(first), let reps = Int(second.trimmingCharacters(in: .whitespacesAndNewlines)) else {
                    throw TrainingError.invalidStrength
                }
                value = .strength(kg: kg, reps: reps)
            } else {
                let grade = decimal(incline)
                guard let minutes = decimal(first), let km = decimal(second),
                      incline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || grade != nil else {
                    throw TrainingError.invalidTreadmill
                }
                value = .treadmill(minutes: minutes, km: km, incline: grade)
            }
            try store.change { try $0.record(named: exerciseName, measurement: value) }
            dismiss()
        } catch { self.error = error.localizedDescription }
    }

    private func decimal(_ raw: String) -> Double? {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard value.range(of: #"^[0-9]+(\.[0-9]+)?$"#, options: .regularExpression) != nil else { return nil }
        return Double(value)
    }
}
