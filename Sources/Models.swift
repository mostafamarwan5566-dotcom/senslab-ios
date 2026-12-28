import CoreGraphics
import Foundation

enum Scope: String, CaseIterable, Identifiable, Codable {
    case tpp, fpp, redDot, x2, x3, x4, x6, x8

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tpp: return "بدون منظار TPP"
        case .fpp: return "بدون منظار FPP"
        case .redDot: return "Red Dot / Holo / حديدي"
        case .x2: return "منظار 2x"
        case .x3: return "منظار 3x"
        case .x4: return "منظار 4x"
        case .x6: return "منظار 6x"
        case .x8: return "منظار 8x"
        }
    }

    var shortTitle: String {
        switch self {
        case .tpp: return "TPP"
        case .fpp: return "FPP"
        case .redDot: return "Red Dot"
        case .x2: return "2x"
        case .x3: return "3x"
        case .x4: return "4x"
        case .x6: return "6x"
        case .x8: return "8x"
        }
    }

    var icon: String {
        switch self {
        case .tpp, .fpp: return "figure.stand"
        case .redDot: return "dot.scope"
        case .x2, .x3: return "scope"
        case .x4, .x6, .x8: return "binoculars.fill"
        }
    }

    /// How strongly the calibration multiplier applies to this scope. Higher zooms
    /// need less sensitivity change so the scope stays controllable.
    var weight: Double {
        switch self {
        case .tpp, .fpp, .redDot: return 1.0
        case .x2: return 0.92
        case .x3: return 0.85
        case .x4: return 0.80
        case .x6: return 0.72
        case .x8: return 0.66
        }
    }

    var defaultSens: Int {
        switch self {
        case .tpp: return 98
        case .fpp: return 90
        case .redDot: return 50
        case .x2: return 35
        case .x3: return 28
        case .x4: return 22
        case .x6: return 16
        case .x8: return 12
        }
    }
}

struct SensSettings: Codable, Equatable {
    var tpp: Int = 98
    var fpp: Int = 90
    var redDot: Int = 50
    var x2: Int = 35
    var x3: Int = 28
    var x4: Int = 22
    var x6: Int = 16
    var x8: Int = 12
    var adsEnabled: Bool = true
    var boostEnabled: Bool = true
    var boostPercent: Double = 10
    /// Scopes the user wants to calibrate (others are left untouched).
    var selectedScopes: [String] = Scope.allCases.map { $0.rawValue }
    /// Gameplay settings copied from PUBG Mobile.
    var cameraMode: String = "tpp"
    var gyroEnabled: Bool = true
    var gyroAdsEnabled: Bool = true
    var gyroSensitivity: Int = 300
    var gyroAdsSensitivity: Int = 280
    var gyroInvertYaw: Bool = false
    var gyroInvertPitch: Bool = false
    var horizontalSwipeAcceleration: Bool = false
    var aimAssistEnabled: Bool = true

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        tpp = try container.decodeIfPresent(Int.self, forKey: .tpp) ?? 98
        fpp = try container.decodeIfPresent(Int.self, forKey: .fpp) ?? 90
        redDot = try container.decodeIfPresent(Int.self, forKey: .redDot) ?? 50
        x2 = try container.decodeIfPresent(Int.self, forKey: .x2) ?? 35
        x3 = try container.decodeIfPresent(Int.self, forKey: .x3) ?? 28
        x4 = try container.decodeIfPresent(Int.self, forKey: .x4) ?? 22
        x6 = try container.decodeIfPresent(Int.self, forKey: .x6) ?? 16
        x8 = try container.decodeIfPresent(Int.self, forKey: .x8) ?? 12
        adsEnabled = try container.decodeIfPresent(Bool.self, forKey: .adsEnabled) ?? true
        boostEnabled = try container.decodeIfPresent(Bool.self, forKey: .boostEnabled) ?? true
        boostPercent = try container.decodeIfPresent(Double.self, forKey: .boostPercent) ?? 10
        let camera = try container.decodeIfPresent(String.self, forKey: .cameraMode) ?? "tpp"
        cameraMode = (camera == "fpp") ? "fpp" : "tpp"
        gyroEnabled = try container.decodeIfPresent(Bool.self, forKey: .gyroEnabled) ?? true
        gyroAdsEnabled = try container.decodeIfPresent(Bool.self, forKey: .gyroAdsEnabled) ?? true
        gyroSensitivity = max(0, min(400, try container.decodeIfPresent(Int.self, forKey: .gyroSensitivity) ?? 300))
        gyroAdsSensitivity = max(0, min(400, try container.decodeIfPresent(Int.self, forKey: .gyroAdsSensitivity) ?? 280))
        gyroInvertYaw = try container.decodeIfPresent(Bool.self, forKey: .gyroInvertYaw) ?? false
        gyroInvertPitch = try container.decodeIfPresent(Bool.self, forKey: .gyroInvertPitch) ?? false
        horizontalSwipeAcceleration = try container.decodeIfPresent(Bool.self, forKey: .horizontalSwipeAcceleration) ?? false
        aimAssistEnabled = try container.decodeIfPresent(Bool.self, forKey: .aimAssistEnabled) ?? true
        if let stored = try container.decodeIfPresent([String].self, forKey: .selectedScopes) {
            let valid = stored.filter { Scope(rawValue: $0) != nil }
            selectedScopes = valid.isEmpty ? Scope.allCases.map { $0.rawValue } : valid
        } else {
            selectedScopes = Scope.allCases.map { $0.rawValue }
        }
    }

    func value(for scope: Scope) -> Int {
        switch scope {
        case .tpp: return tpp
        case .fpp: return fpp
        case .redDot: return redDot
        case .x2: return x2
        case .x3: return x3
        case .x4: return x4
        case .x6: return x6
        case .x8: return x8
        }
    }

    mutating func set(_ newValue: Int, for scope: Scope) {
        let clamped = max(1, min(300, newValue))
        switch scope {
        case .tpp: tpp = clamped
        case .fpp: fpp = clamped
        case .redDot: redDot = clamped
        case .x2: x2 = clamped
        case .x3: x3 = clamped
        case .x4: x4 = clamped
        case .x6: x6 = clamped
        case .x8: x8 = clamped
        }
    }

    var activeScopes: [Scope] {
        let active = Scope.allCases.filter { selectedScopes.contains($0.rawValue) }
        return active.isEmpty ? Scope.allCases : active
    }

    mutating func toggleScope(_ scope: Scope) {
        var set = Set(selectedScopes)
        if set.contains(scope.rawValue) {
            // Keep at least one scope selected.
            guard set.count > 1 else { return }
            set.remove(scope.rawValue)
        } else {
            set.insert(scope.rawValue)
        }
        selectedScopes = Scope.allCases.filter { set.contains($0.rawValue) }.map { $0.rawValue }
    }

    mutating func selectAllScopes() {
        selectedScopes = Scope.allCases.map { $0.rawValue }
    }

    var activeScopesTitle: String {
        activeScopes.map { $0.shortTitle }.joined(separator: " • ")
    }

    var cameraModeTitle: String {
        cameraMode == "fpp" ? "FPP (من عين اللاعب)" : "TPP (من ورا اللاعب)"
    }

    var gyroSummary: String {
        if !gyroEnabled { return "الجيروسكوب مقفول" }
        var text = "جيروسكوب ON • \(gyroSensitivity)"
        if gyroAdsEnabled {
            text += " • ADS \(gyroAdsSensitivity)"
        } else {
            text += " • ADS Gyro مقفول"
        }
        return text
    }

    /// Degrees of aim rotation per degree of phone rotation while testing.
    private func baseGyroFactor(sens: Double) -> Double {
        0.60 + (sens / 400.0) * 1.40
    }

    func gyroFactorForTest() -> Double {
        guard gyroEnabled else { return 0 }
        let zoomScopes: Set<String> = [Scope.x2.rawValue, Scope.x3.rawValue, Scope.x4.rawValue, Scope.x6.rawValue, Scope.x8.rawValue]
        let scopes = activeScopes
        let hasZoom = scopes.contains { zoomScopes.contains($0.rawValue) }
        let hasHip = scopes.contains { $0 == .tpp || $0 == .fpp || $0 == .redDot }
        if hasZoom && !hasHip {
            let sens = gyroAdsEnabled ? gyroAdsSensitivity : gyroSensitivity
            return baseGyroFactor(sens: Double(sens))
        }
        if hasZoom && hasHip {
            let camFactor = baseGyroFactor(sens: Double(gyroSensitivity))
            guard gyroAdsEnabled else { return camFactor }
            return (camFactor + baseGyroFactor(sens: Double(gyroAdsSensitivity))) / 2.0
        }
        return baseGyroFactor(sens: Double(gyroSensitivity))
    }
}

struct SensPreset: Codable, Identifiable, Equatable {
    let id: UUID
    var name: String
    var date: Date
    var settings: SensSettings

    init(id: UUID = UUID(), name: String, date: Date = Date(), settings: SensSettings) {
        self.id = id
        self.name = name
        self.date = date
        self.settings = settings
    }
}

/// Damage model for the calibration target (matches PUBG-style feedback:
/// the target stays in place with 100 HP, body shots take it down in 3 hits
/// and a headshot kills instantly).
enum TargetHealth {
    static let maxHP: Double = 100
    static let bodyDamage: Double = 34
    static let headDamage: Double = 100

    static func damage(headshot: Bool) -> Double {
        headshot ? headDamage : bodyDamage
    }

    /// Returns remaining HP, the damage actually shown on screen (capped at
    /// the remaining HP so the last hit never displays more than the target had)
    /// and whether this hit killed the target.
    static func apply(headshot: Bool, to hp: Double) -> (remaining: Double, dealt: Double, killed: Bool) {
        let current = max(0, hp)
        let dealt = min(damage(headshot: headshot), current)
        let remaining = max(0, current - dealt)
        return (remaining, dealt, remaining <= 0.001)
    }
}

struct CalibrationTrial: Identifiable, Codable {
    let id: UUID
    let levelIndex: Int
    let multiplier: Double
    let timeMs: Double
    let errorDeg: Double
    let hit: Bool

    init(levelIndex: Int, multiplier: Double, timeMs: Double, errorDeg: Double, hit: Bool) {
        self.id = UUID()
        self.levelIndex = levelIndex
        self.multiplier = multiplier
        self.timeMs = timeMs
        self.errorDeg = errorDeg
        self.hit = hit
    }
}

struct LevelPerformance: Identifiable, Codable {
    let id: UUID
    let levelIndex: Int
    let multiplier: Double
    let hits: Int
    let shots: Int
    let avgTimeMs: Double
    let avgErrorDeg: Double
    let score: Double

    var speedLabel: String {
        if multiplier > 0.08 { return "أسرع \(Int((exp(multiplier) - 1) * 100))%" }
        if multiplier < -0.08 { return "أبطأ \(Int((1 - exp(multiplier)) * 100))%" }
        return "زي الحالية"
    }
}

struct ScopeRecommendation: Identifiable, Codable {
    let id: UUID
    let scopeRaw: String
    let scopeTitle: String
    let current: Int
    let recommended: Int
    let changePercent: Double
    let note: String

    var scope: Scope { Scope(rawValue: scopeRaw) ?? .tpp }
}

struct CalibrationResult: Codable {
    let date: Date
    let levels: [LevelPerformance]
    let xStar: Double
    let totalX: Double
    let confidence: Double
    let successChance: Double
    let verdict: String
    let headline: String
    let advice: [String]
    let recommendations: [ScopeRecommendation]
    let boostPercent: Double
    let boostEnabled: Bool
    let totalHits: Int
    let totalShots: Int
    let calibratedScopes: [String]?
}

struct Weapon: Identifiable, Hashable {
    let id: String
    let name: String
    let category: String
    let ammo: String
    let rpm: Int
    let magazine: Int
    let vertical: Double
    let horizontal: Double
    let seed: Double
    let note: String

    var interval: Double { 60.0 / Double(max(rpm, 1)) }

    /// Deterministic recoil pattern in degrees: x = lateral drift (+right),
    /// y = upward climb (+up), one point per shot. Tuned per weapon family
    /// from PUBG Mobile measured gameplay values (standing, no attachments).
    func pattern(count: Int? = nil) -> [CGPoint] {
        let total = count ?? magazine
        var points: [CGPoint] = []
        points.reserveCapacity(total)
        var x: Double = 0
        var y: Double = 0
        for index in 0..<total {
            let t = Double(index)
            // First shots kick a bit harder, then settle into a steady climb.
            let burst = index == 0 ? 0.86 : (index == 1 ? 0.94 : 1.0)
            let climb = vertical * burst * (1.0 + 0.10 * sin(t * 0.62 + seed))
            y += climb
            let ramp = min(1.0, 0.30 + t * 0.085)
            let sway = horizontal * (0.62 * sin(t * 1.07 + seed) + 0.38 * sin(t * 2.31 + seed * 1.9)) * ramp
            x += sway
            points.append(CGPoint(x: x, y: y))
        }
        return points
    }

    var recoilPerSecond: Double { vertical * Double(rpm) / 60.0 }
}

enum WeaponLibrary {
    static let categories: [String] = ["AR", "SMG", "LMG", "DMR", "SR", "SG"]

    static let all: [Weapon] = [
        // Assault rifles
        Weapon(id: "m416", name: "M416", category: "AR", ammo: "5.56", rpm: 690, magazine: 30, vertical: 0.46, horizontal: 0.34, seed: 1.3, note: "بندقية هجومية متوازنة وثابتة"),
        Weapon(id: "akm", name: "AKM", category: "AR", ammo: "7.62", rpm: 600, magazine: 30, vertical: 0.65, horizontal: 0.62, seed: 2.1, note: "بندقية 7.62 بريكول قوي وهزة جانبية"),
        Weapon(id: "m762", name: "Beryl M762", category: "AR", ammo: "7.62", rpm: 680, magazine: 30, vertical: 0.72, horizontal: 0.58, seed: 3.4, note: "أعلى بريكول في فئة الـAR"),
        Weapon(id: "scar", name: "SCAR-L", category: "AR", ammo: "5.56", rpm: 620, magazine: 30, vertical: 0.39, horizontal: 0.30, seed: 4.2, note: "أهدى بندقية AR تقريبًا"),
        Weapon(id: "m16a4", name: "M16A4", category: "AR", ammo: "5.56", rpm: 800, magazine: 30, vertical: 0.44, horizontal: 0.28, seed: 4.8, note: "رشقات 3 طلقات/أوتو — قصير وسريع"),
        Weapon(id: "mk47", name: "Mk47 Mutant", category: "AR", ammo: "7.62", rpm: 600, magazine: 30, vertical: 0.50, horizontal: 0.40, seed: 5.1, note: "7.62 برشقات دقيقة"),
        Weapon(id: "groza", name: "Groza", category: "AR", ammo: "7.62", rpm: 700, magazine: 30, vertical: 0.62, horizontal: 0.48, seed: 6.1, note: "بندقية airdrop سريعة وضربتها قوية"),
        Weapon(id: "aug", name: "AUG A3", category: "AR", ammo: "5.56", rpm: 680, magazine: 30, vertical: 0.41, horizontal: 0.31, seed: 7.3, note: "5.56 ثابتة وسريعة"),
        Weapon(id: "qbz", name: "QBZ-95", category: "AR", ammo: "5.56", rpm: 650, magazine: 30, vertical: 0.42, horizontal: 0.32, seed: 8.4, note: "بديل M416 في سانهوك"),
        Weapon(id: "g36c", name: "G36C", category: "AR", ammo: "5.56", rpm: 660, magazine: 30, vertical: 0.41, horizontal: 0.30, seed: 8.9, note: "بندقية فيكيندي — خفيفة وسريعة"),
        Weapon(id: "ace32", name: "ACE32", category: "AR", ammo: "7.62", rpm: 650, magazine: 30, vertical: 0.50, horizontal: 0.44, seed: 9.6, note: "7.62 أسلس من البيريل"),
        Weapon(id: "famas", name: "FAMAS", category: "AR", ammo: "5.56", rpm: 900, magazine: 25, vertical: 0.46, horizontal: 0.40, seed: 10.2, note: "سريعة جدًا (900 RPM) ومخزن 25"),
        Weapon(id: "m7", name: "M7", category: "AR", ammo: "6.8", rpm: 660, magazine: 30, vertical: 0.56, horizontal: 0.46, seed: 11.1, note: "بندقية هجومية حديثة — بريكول متوسط لمتوسط وعالي"),
        Weapon(id: "asval", name: "AS Val", category: "AR", ammo: "9mm", rpm: 780, magazine: 20, vertical: 0.50, horizontal: 0.38, seed: 12.0, note: "رشق سريع صامت — 780 RPM"),
        Weapon(id: "honeybadger", name: "Honey Badger", category: "AR", ammo: "7.62", rpm: 650, magazine: 25, vertical: 0.44, horizontal: 0.36, seed: 12.9, note: "7.62 مدمج الهادئ"),
        // SMGs
        Weapon(id: "ump45", name: "UMP45", category: "SMG", ammo: ".45", rpm: 670, magazine: 25, vertical: 0.38, horizontal: 0.30, seed: 5.0, note: "SMG سهلة التحكم"),
        Weapon(id: "uzi", name: "Micro UZI", category: "SMG", ammo: "9mm", rpm: 1100, magazine: 25, vertical: 0.30, horizontal: 0.42, seed: 5.8, note: "سريعة جدًا — مخزن صغير"),
        Weapon(id: "vector", name: "Vector", category: "SMG", ammo: ".45", rpm: 1050, magazine: 19, vertical: 0.27, horizontal: 0.30, seed: 6.6, note: "أعلى RPM في الـSMG — بريكول بسيط"),
        Weapon(id: "mp5k", name: "MP5K", category: "SMG", ammo: "9mm", rpm: 850, magazine: 30, vertical: 0.36, horizontal: 0.30, seed: 7.4, note: "دقيقة في القريب"),
        Weapon(id: "bizon", name: "PP-19 Bizon", category: "SMG", ammo: "9mm", rpm: 700, magazine: 53, vertical: 0.34, horizontal: 0.28, seed: 8.1, note: "مخزن كبير 53 طلقة"),
        Weapon(id: "thompson", name: "Thompson", category: "SMG", ammo: ".45", rpm: 700, magazine: 30, vertical: 0.42, horizontal: 0.38, seed: 8.8, note: "ثابتة بس أبطأ شوية"),
        Weapon(id: "p90", name: "P90", category: "SMG", ammo: "5.7", rpm: 900, magazine: 50, vertical: 0.34, horizontal: 0.34, seed: 9.5, note: "50 طلقة وسرعة عالية"),
        Weapon(id: "js9", name: "JS9", category: "SMG", ammo: "9mm", rpm: 800, magazine: 30, vertical: 0.35, horizontal: 0.30, seed: 10.2, note: "SMG للـclose range"),
        Weapon(id: "tommy", name: "Tommy Gun", category: "SMG", ammo: ".45", rpm: 700, magazine: 30, vertical: 0.44, horizontal: 0.36, seed: 10.9, note: "نسخة كلاسيكية من Thompson"),
        // LMGs
        Weapon(id: "dp28", name: "DP-28", category: "LMG", ammo: "7.62", rpm: 540, magazine: 47, vertical: 0.57, horizontal: 0.50, seed: 6.0, note: "رش طويل ثابت نسبيًا"),
        Weapon(id: "m249", name: "M249", category: "LMG", ammo: "5.56", rpm: 700, magazine: 75, vertical: 0.50, horizontal: 0.52, seed: 10.4, note: "مخزن 75 طلقة"),
        Weapon(id: "mg3", name: "MG3", category: "LMG", ammo: "7.62", rpm: 990, magazine: 75, vertical: 0.46, horizontal: 0.46, seed: 11.3, note: "أسرع LMG — 990 RPM"),
        Weapon(id: "pkm", name: "PKM", category: "LMG", ammo: "7.62", rpm: 650, magazine: 100, vertical: 0.52, horizontal: 0.50, seed: 12.2, note: "مخزن 100 طلقة"),
        // DMRs
        Weapon(id: "mini14", name: "Mini14", category: "DMR", ammo: "5.56", rpm: 180, magazine: 20, vertical: 0.45, horizontal: 0.30, seed: 13.0, note: "DMR سريعة ودقيقة"),
        Weapon(id: "sks", name: "SKS", category: "DMR", ammo: "7.62", rpm: 150, magazine: 10, vertical: 0.52, horizontal: 0.40, seed: 13.7, note: "DMR كلاسيكية"),
        Weapon(id: "slr", name: "SLR", category: "DMR", ammo: "7.62", rpm: 120, magazine: 10, vertical: 0.64, horizontal: 0.42, seed: 14.4, note: "بريكول أقوى وضرب أعلى"),
        Weapon(id: "mk14", name: "Mk14 EBR", category: "DMR", ammo: "7.62", rpm: 180, magazine: 10, vertical: 0.70, horizontal: 0.46, seed: 15.1, note: "airdrop DMR — أوتو قوي"),
        Weapon(id: "vss", name: "VSS", category: "DMR", ammo: "9mm", rpm: 120, magazine: 10, vertical: 0.42, horizontal: 0.26, seed: 15.8, note: "قناص صامت أوتو"),
        Weapon(id: "qbu", name: "QBU", category: "DMR", ammo: "5.56", rpm: 150, magazine: 10, vertical: 0.50, horizontal: 0.32, seed: 16.5, note: "DMR سانهوك بثبات جيد"),
        Weapon(id: "mk12", name: "Mk12", category: "DMR", ammo: "5.56", rpm: 140, magazine: 20, vertical: 0.42, horizontal: 0.28, seed: 17.2, note: "DMR دقيقة بمخزن 20"),
        Weapon(id: "dragunov", name: "Dragunov", category: "DMR", ammo: "7.62", rpm: 130, magazine: 10, vertical: 0.58, horizontal: 0.36, seed: 17.9, note: "قناص نصف أوتو"),
        // Sniper rifles
        Weapon(id: "kar98k", name: "Kar98k", category: "SR", ammo: "7.62", rpm: 40, magazine: 5, vertical: 1.00, horizontal: 0.20, seed: 18.4, note: "قناص يدوي كلاسيكي"),
        Weapon(id: "m24", name: "M24", category: "SR", ammo: "7.62", rpm: 35, magazine: 5, vertical: 1.10, horizontal: 0.22, seed: 19.1, note: "قناص يدوي دقيق"),
        Weapon(id: "awm", name: "AWM", category: "SR", ammo: ".300", rpm: 25, magazine: 5, vertical: 1.30, horizontal: 0.24, seed: 19.8, note: "أقوى قناص — airdrop"),
        Weapon(id: "win94", name: "Win94", category: "SR", ammo: ".45", rpm: 60, magazine: 5, vertical: 0.90, horizontal: 0.18, seed: 20.5, note: "قناص بدون منظار"),
        Weapon(id: "mosin", name: "Mosin-Nagant", category: "SR", ammo: "7.62", rpm: 38, magazine: 5, vertical: 1.05, horizontal: 0.20, seed: 21.2, note: "قناص بديل Kar98k"),
        // Shotguns
        Weapon(id: "s12k", name: "S12K", category: "SG", ammo: "12G", rpm: 240, magazine: 5, vertical: 0.95, horizontal: 0.36, seed: 22.0, note: "شوزن أوتو سريع — مخزن 5"),
        Weapon(id: "s686", name: "S686", category: "SG", ammo: "12G", rpm: 360, magazine: 2, vertical: 1.15, horizontal: 0.30, seed: 22.7, note: "طلقتين متتاليتين"),
        Weapon(id: "s1897", name: "S1897", category: "SG", ammo: "12G", rpm: 75, magazine: 5, vertical: 1.10, horizontal: 0.34, seed: 23.4, note: "شوزن pomp — طلقة قوية"),
        Weapon(id: "dbs", name: "DBS", category: "SG", ammo: "12G", rpm: 100, magazine: 2, vertical: 1.20, horizontal: 0.32, seed: 24.1, note: "شوزن airdrop بطلقتين"),
        Weapon(id: "ns2000", name: "NS2000", category: "SG", ammo: "12G", rpm: 85, magazine: 5, vertical: 1.05, horizontal: 0.34, seed: 24.8, note: "شوزن pump سريع نسبيًا"),
    ]

    static func weapons(in category: String) -> [Weapon] {
        guard category != "الكل" else { return all }
        return all.filter { $0.category == category }
    }

    static func index(of id: String) -> Int {
        all.firstIndex { $0.id == id } ?? 0
    }
}
