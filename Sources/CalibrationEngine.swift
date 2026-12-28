import Foundation

enum CalibrationEngine {
    /// Log-speed offsets tried around the player's current sensitivity.
    static let levelOffsets: [Double] = [-0.35, 0.0, 0.35]
    static let targetsPerLevel = 6

    static func clamp(_ value: Double, _ low: Double, _ high: Double) -> Double {
        max(low, min(high, value))
    }

    static func performance(levelIndex: Int, multiplier: Double, trials: [CalibrationTrial]) -> LevelPerformance {
        let items = trials.filter { $0.levelIndex == levelIndex }
        let shots = max(items.count, 1)
        let hits = items.filter { $0.hit }.count
        let hitTimes = items.filter { $0.hit }.map { $0.timeMs }
        let averageTime = hitTimes.isEmpty
            ? (items.map { $0.timeMs }.reduce(0, +) / Double(shots))
            : (hitTimes.reduce(0, +) / Double(hitTimes.count))
        let averageError = items.map { $0.errorDeg }.reduce(0, +) / Double(shots)
        let accuracy = Double(hits) / Double(shots)
        let speed = 1000.0 / max(averageTime, 80.0)
        let precision = 1.0 / (1.0 + averageError / 7.0)
        let score = accuracy * speed * precision
        return LevelPerformance(
            id: UUID(),
            levelIndex: levelIndex,
            multiplier: multiplier,
            hits: hits,
            shots: shots,
            avgTimeMs: averageTime,
            avgErrorDeg: averageError,
            score: score
        )
    }

    /// Fits the calibration trials and produces per-scope numbers.
    static func analyze(trials: [CalibrationTrial], settings: SensSettings) -> CalibrationResult {
        let levels = levelOffsets.enumerated().map { index, offset in
            performance(levelIndex: index, multiplier: offset, trials: trials)
        }

        let x0 = levelOffsets[0]
        let x1 = levelOffsets[1]
        let x2 = levelOffsets[2]
        let s0 = levels[0].score
        let s1 = levels[1].score
        let s2 = levels[2].score

        let h = x1 - x0
        let scores = [s0, s1, s2]
        let maxScore = scores.max() ?? 0
        let minScore = scores.min() ?? 0
        let spread = maxScore > 1e-9 ? (maxScore - minScore) / maxScore : 0
        let bestIndex = scores.firstIndex(of: maxScore) ?? 1

        var xStar = 0.0
        if maxScore <= 1e-9 || spread < 0.02 {
            // Performance is effectively identical on every speed.
            xStar = 0.0
        } else if bestIndex == 1 {
            // Current speed is the best tested one: refine with the parabola vertex.
            let denominator = 2.0 * (s0 - 2.0 * s1 + s2)
            if denominator < -1e-9 {
                let vertex = h * (s0 - s2) / denominator
                xStar = clamp(vertex, -h, h)
            } else {
                xStar = 0.0
            }
        } else if bestIndex == 2 {
            // Higher speed won and the optimum may sit beyond the tested range.
            let gain = max(0, (s2 - s1) / max(s2, 1e-9))
            let extra = min(0.22, 0.10 + gain * 0.30)
            xStar = clamp(h + extra, 0.0, 0.55)
        } else {
            // Lower speed won.
            let gain = max(0, (s0 - s1) / max(s0, 1e-9))
            let extra = min(0.22, 0.10 + gain * 0.30)
            xStar = -clamp(h + extra, 0.0, 0.55)
        }
        if abs(xStar) < 0.06 {
            xStar = 0.0
        }

        let sortedScores = levels.map { $0.score }.sorted(by: >)
        let best = sortedScores.first ?? 0
        let second = sortedScores.dropFirst().first ?? 0
        let gap = best > 1e-9 ? (best - second) / best : 0.0
        let confidence = clamp(0.60 + gap * 2.4, 0.60, 0.98)

        let boostX = settings.boostEnabled ? log(1.0 + max(0, settings.boostPercent) / 100.0) : 0.0
        let totalX = clamp(xStar + boostX, -0.60, 0.80)

        let activeScopes = settings.activeScopes
        let recommendations: [ScopeRecommendation] = activeScopes.map { scope in
            let current = settings.value(for: scope)
            let ratio = exp(totalX * scope.weight)
            let recommended = Int(clamp((Double(current) * ratio).rounded(), 1, 300))
            let change = Double(recommended - current) / Double(max(current, 1)) * 100.0
            let note: String
            if change > 0.5 {
                note = "زيادة مقترحة بنسبة \(Int(change.rounded()))%"
            } else if change < -0.5 {
                note = "تقليل مقترح بنسبة \(Int(abs(change).rounded()))%"
            } else {
                note = "سيبها زي ما هي"
            }
            return ScopeRecommendation(
                id: UUID(),
                scopeRaw: scope.rawValue,
                scopeTitle: scope.title,
                current: current,
                recommended: recommended,
                changePercent: change,
                note: note
            )
        }

        let totalShots = max(trials.count, 1)
        let totalHits = trials.filter { $0.hit }.count
        let accuracy = Double(totalHits) / Double(totalShots)

        let verdict: String
        if xStar > 0.12 {
            verdict = "إيدك أسرع من حساسيتك الحالية — محتاج تعلّي الحساسية"
        } else if xStar < -0.12 {
            verdict = "حساسيتك الحالية أسرع شوية من إيدك — محتاج تنزّلها"
        } else {
            verdict = "حساسيتك الحالية قريبة جدًا من المثالي"
        }

        let totalPercent = Int(((exp(totalX) - 1.0) * 100.0).rounded())
        var headline: String
        if totalPercent > 0 {
            headline = "الأفضل لك: زيادة الحساسية \(totalPercent)%"
        } else if totalPercent < 0 {
            headline = "الأفضل لك: تقليل الحساسية \(abs(totalPercent))%"
        } else {
            headline = "حساسيتك الحالية مظبوطة"
        }
        if settings.boostEnabled, settings.boostPercent > 0, totalPercent > 0 {
            headline += " (منها \(Int(settings.boostPercent.rounded()))% دفعة أقوى)"
        }

        var advice: [String] = []
        advice.append("دقة إصابتك في الاختبار: \(Int((accuracy * 100).rounded()))% (\(totalHits) من \(totalShots) هدف) على سرعات مختلفة.")
        advice.append("الاسكوبات اللي اتظبطت: " + activeScopes.map { $0.title }.joined(separator: "، ") + ".")
        advice.append("وضع الكاميرا وقت الاختبار: \(settings.cameraModeTitle) — لو بتلعب بالوضع التاني غيّره من الإعدادات واعد الاختبار عشان الأرقام تطلع أدق.")
        if settings.gyroEnabled {
            advice.append("الجيروسكوب كان مفعّل في الاختبار (حساسيته \(settings.gyroSensitivity)\(settings.gyroAdsEnabled ? " • ADS \(settings.gyroAdsSensitivity)" : " • ADS Gyro مقفول")). لو حساسية الجيروسكوب في لعبتك مختلفة، خلي الأرقام دي على نفس إعدادك بالظبط.")
        } else {
            advice.append("الجيروسكوب كان مقفول في الاختبار. لو بتلعب بجيروسكوب في ببجي فعّله هنا واعد الاختبار.")
        }
        if settings.horizontalSwipeAcceleration {
            advice.append("تسريع التمرير الأفقي (Horizontal Swipe Acceleration) كان ON في الاختبار — وده بيزوّد حساسية السحب السريع زي ما هو في ببجي. اقفله في اللعبة وفي الاختبار لو مش عاجبك تسريعه.")
        }
        advice.append("جرّب الأرقام الجديدة في الـTraining Ground قبل الرانكد، وخليك عليها 3–5 أيام قبل ما تحكم.")
        advice.append("الأرقام متوزعة حسب الزوم: المناظير الكبيرة بتاخد نسبة تغيير أقل عشان ما تهتزّش.")
        if settings.adsEnabled {
            advice.append("شغّل ADS Sensitivity في إعدادات اللعبة ON عشان أرقام الـADS تشتغل صح.")
        } else {
            advice.append("فعّل ADS Sensitivity من إعدادات اللعبة لو بتضرب بالمناظير وأنت واقف.")
        }
        if settings.boostEnabled {
            advice.append("الدفعة الإضافية \(Int(settings.boostPercent.rounded()))% بتخلي الحساسية أقوى من النتيجة المحسوبة؛ لو حسيتها سريعة نزّل الدفعة أو اقفلها.")
        }
        if activeScopes.count < Scope.allCases.count {
            let names = activeScopes.map { $0.shortTitle }.joined(separator: "، ")
            advice.append("الاختبار ده ظبط الاسكوبات اللي اخترتها بس: \(names). باقي الاسكوبات سايبينها زي ما هي — لو عايزها كمان اختار «تحديد الكل» واعد الاختبار.")
        }
        if confidence < 0.72 {
            advice.append("النتيجة كان فيها تقارب بين السرعات — أعد الاختبار مرة تانية وخذ وقتك في التصويب.")
        }

        return CalibrationResult(
            date: Date(),
            levels: levels,
            xStar: xStar,
            totalX: totalX,
            confidence: confidence,
            successChance: confidence,
            verdict: verdict,
            headline: headline,
            advice: advice,
            recommendations: recommendations,
            boostPercent: settings.boostPercent,
            boostEnabled: settings.boostEnabled,
            totalHits: totalHits,
            totalShots: totalShots,
            calibratedScopes: activeScopes.map { $0.rawValue }
        )
    }
}
