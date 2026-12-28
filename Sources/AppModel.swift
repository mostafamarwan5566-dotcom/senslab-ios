import Combine
import Foundation
import SwiftUI

enum AppScreen {
    case home, test, range, result
}

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    @Published var screen: AppScreen = .home
    @Published var settings = SensSettings() {
        didSet { if !isLoading { saveSettings() } }
    }
    @Published var result: CalibrationResult? {
        didSet { if !isLoading { saveResult() } }
    }
    @Published var lastTrials: [CalibrationTrial] = []
    @Published var presets: [SensPreset] = [] {
        didSet { if !isLoading { savePresets() } }
    }
    @Published var lastSavedAt: Date? = UserDefaults.standard.object(forKey: "senslab.lastSavedAt") as? Date

    private let defaults = UserDefaults.standard
    private var isLoading = true

    private enum Keys {
        static let settings = "senslab.settings.v1"
        static let result = "senslab.result.v1"
        static let presets = "senslab.presets.v1"
    }

    private init() {
        load()
        isLoading = false
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "senslab.debugTest") {
            if let camera = UserDefaults.standard.string(forKey: "senslab.debugCamera") {
                settings.cameraMode = camera
            }
            screen = .test
        } else if UserDefaults.standard.bool(forKey: "senslab.debugRange") {
            if let camera = UserDefaults.standard.string(forKey: "senslab.debugCamera") {
                settings.cameraMode = camera
            }
            screen = .range
        }
        #endif
    }

    private func load() {
        if let data = defaults.data(forKey: Keys.settings),
           let decoded = try? JSONDecoder().decode(SensSettings.self, from: data) {
            settings = decoded
        }
        if let data = defaults.data(forKey: Keys.result),
           let decoded = try? JSONDecoder().decode(CalibrationResult.self, from: data) {
            result = decoded
        }
        if let data = defaults.data(forKey: Keys.presets),
           let decoded = try? JSONDecoder().decode([SensPreset].self, from: data) {
            presets = decoded
        }
    }

    func saveSettings() {
        let now = Date()
        if let data = try? JSONEncoder().encode(settings) {
            defaults.set(data, forKey: Keys.settings)
            lastSavedAt = now
            defaults.set(now, forKey: "senslab.lastSavedAt")
        }
    }

    private func savePresets() {
        if let data = try? JSONEncoder().encode(presets) {
            defaults.set(data, forKey: Keys.presets)
        }
    }

    /// Saves the current numbers/settings as a named preset. Passing an empty
    /// name generates a timestamped one. Replaces a preset with the same name.
    @discardableResult
    func savePreset(named rawName: String) -> SensPreset {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = trimmed.isEmpty ? "إعدادات \(Date().formatted(date: .omitted, time: .shortened))" : String(trimmed.prefix(40))
        let preset = SensPreset(name: name, settings: settings)
        if let index = presets.firstIndex(where: { $0.name == name }) {
            presets[index] = preset
        } else {
            presets.insert(preset, at: 0)
        }
        let now = Date()
        lastSavedAt = now
        defaults.set(now, forKey: "senslab.lastSavedAt")
        return preset
    }

    func applyPreset(_ preset: SensPreset) {
        settings = preset.settings
    }

    func deletePreset(_ preset: SensPreset) {
        presets.removeAll { $0.id == preset.id }
    }

    private func saveResult() {
        if let result = result, let data = try? JSONEncoder().encode(result) {
            defaults.set(data, forKey: Keys.result)
        } else {
            defaults.removeObject(forKey: Keys.result)
        }
    }

    @discardableResult
    func finishTest(trials: [CalibrationTrial]) -> CalibrationResult {
        lastTrials = trials
        let newResult = CalibrationEngine.analyze(trials: trials, settings: settings)
        result = newResult
        return newResult
    }

    func applyRecommendationAsCurrent() {
        guard let result = result else { return }
        for item in result.recommendations {
            if let scope = Scope(rawValue: item.scopeRaw) {
                settings.set(item.recommended, for: scope)
            }
        }
    }

    func resetSettings() {
        settings = SensSettings()
    }

    func clearResult() {
        result = nil
    }
}
