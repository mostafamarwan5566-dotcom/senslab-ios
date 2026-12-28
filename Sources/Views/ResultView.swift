import SwiftUI
import UIKit

struct ResultView: View {
    @EnvironmentObject private var model: AppModel
    @State private var sharePayload: ShareImagePayload?
    @State private var toast: String?

    var body: some View {
        ZStack {
            AppBackground()
            if let result = model.result {
                ScrollView {
                    VStack(spacing: 14) {
                        header
                        HStack(alignment: .top, spacing: 14) {
                            VStack(spacing: 14) {
                                scoreCard(result)
                                scopesCard(result)
                            }
                            .frame(maxWidth: .infinity)

                            VStack(spacing: 14) {
                                levelsCard(result)
                                explainCard(result)
                                disclaimer
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 10)
                    .padding(.bottom, 30)
                }
                .scrollIndicators(.hidden)
            } else {
                emptyState
            }
        }
        .sheet(item: $sharePayload) { payload in
            ActivityView(items: [payload.image])
                .ignoresSafeArea()
        }
        .overlay(alignment: .bottom) {
            if let toast {
                Text(toast)
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.ink)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Palette.bone, in: Capsule())
                    .padding(.bottom, 18)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    // MARK: - Header / empty

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                Haptics.selection()
                model.screen = .home
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundColor(Palette.bone)
                    .frame(width: 40, height: 40)
                    .background(Palette.soft, in: Circle())
            }
            .buttonStyle(.plain)
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(LinearGradient(colors: [Palette.red, Palette.redDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundColor(Palette.bone)
            }
            .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 1) {
                Text("نتيجتك")
                    .font(.system(size: 23, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.bone)
                Text("أرقام الحساسية المقترحة + نسبة نجاح التوصية")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(Palette.muted)
            }
            Spacer(minLength: 0)
            Button {
                Haptics.selection()
                model.screen = .test
            } label: {
                Label("إعادة الاختبار", systemImage: "arrow.counterclockwise")
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.bone)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Palette.soft, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 2)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(Palette.red.opacity(0.16)).frame(width: 88, height: 88)
                Image(systemName: "scope").font(.system(size: 36, weight: .bold)).foregroundColor(Palette.red)
            }
            Text("لسه معملتش الاختبار")
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundColor(Palette.bone)
            Text("اعمل اختبار الحساسية الأول (18 هدف في 3 جولات) وبعدها هنا هتلاقي الأرقام المقترحة لكل منظار ونسبة النجاح.")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Palette.muted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
            HStack(spacing: 10) {
                BigButton(title: "ابدأ اختبار الحساسية", systemImage: "play.fill", style: .primary) {
                    model.screen = .test
                }
                BigButton(title: "رجوع للرئيسية", systemImage: "house.fill", style: .dark) {
                    model.screen = .home
                }
                .frame(width: 170)
            }
            .frame(maxWidth: 520)
        }
        .padding(.horizontal, 30)
    }

    // MARK: - Score

    private func scoreCard(_ result: CalibrationResult) -> some View {
        Card(padding: 16, border: Palette.red.opacity(0.35)) {
            VStack(spacing: 12) {
                HStack(spacing: 14) {
                    RingProgressView(
                        progress: result.successChance,
                        lineWidth: 11,
                        color: result.successChance >= 0.85 ? Palette.gold : Palette.red,
                        size: 112,
                        title: "\(Int((result.successChance * 100).rounded()))%",
                        caption: "نسبة نجاح التوصية"
                    )
                    VStack(alignment: .leading, spacing: 5) {
                        Text(result.headline)
                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.gold)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(result.verdict)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Palette.bone.opacity(0.88))
                            .fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 5) {
                            Tag(text: "دقة \(Int((Double(result.totalHits) / Double(max(result.totalShots, 1)) * 100).rounded()))%", color: Palette.green)
                            if result.boostEnabled {
                                Tag(text: "دفعة +\(Int(result.boostPercent.rounded()))%", color: Palette.gold)
                            }
                        }
                    }
                }
                HStack(spacing: 7) {
                    scorePill(title: "نتيجة الاختبار", value: String(format: "%+.0f%%", result.xStar * 100), good: result.xStar > 0.06)
                    scorePill(title: "إجمالي التغيير", value: String(format: "%+.0f%%", (exp(result.totalX) - 1) * 100), good: result.totalX > 0.02)
                    scorePill(title: "الإصابات", value: "\(result.totalHits)/\(result.totalShots)", good: result.totalHits * 2 >= result.totalShots)
                    scorePill(title: "الثقة", value: "\(Int((result.confidence * 100).rounded()))%", good: result.confidence >= 0.75)
                }
            }
        }
    }

    private func scorePill(title: String, value: String, good: Bool) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .foregroundColor(good ? Palette.green : Palette.bone)
                .environment(\.layoutDirection, .leftToRight)
            Text(title)
                .font(.system(size: 9.5, weight: .bold))
                .foregroundColor(Palette.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    // MARK: - Scopes

    private func scopesCard(_ result: CalibrationResult) -> some View {
        Card(padding: 16) {
            VStack(alignment: .leading, spacing: 11) {
                SectionTitle(
                    title: "أرقام الحساسية الجديدة",
                    subtitle: "الرقم القديم ← الرقم المقترح لكل منظار" + ((result.calibratedScopes?.count ?? Scope.allCases.count) < Scope.allCases.count ? " (الاسكوبات المختارة فقط)" : ""),
                    icon: "slider.horizontal.3"
                )

                VStack(spacing: 7) {
                    ForEach(result.recommendations) { item in
                        scopeRow(item)
                    }
                }

                BigButton(title: "طبّق الأرقام دي كأرقامي الحالية", subtitle: "عشان الاختبار الجاي يبني عليها وتتحفظ تلقائيًا", systemImage: "checkmark.seal.fill", style: .primary) {
                    Haptics.success()
                    model.applyRecommendationAsCurrent()
                    showToast("تم تحديث أرقامك الحالية ✓")
                }

                HStack(spacing: 9) {
                    Button {
                        shareImage(result)
                    } label: {
                        Label("مشاركة كصورة", systemImage: "square.and.arrow.up")
                            .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Palette.soft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundColor(Palette.bone)
                    }
                    .buttonStyle(.plain)

                    Button {
                        copyText(result)
                    } label: {
                        Label("نسخ الأرقام", systemImage: "doc.on.doc")
                            .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Palette.soft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .foregroundColor(Palette.bone)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func scopeRow(_ item: ScopeRecommendation) -> some View {
        let up = item.recommended > item.current
        let down = item.recommended < item.current
        return HStack(spacing: 9) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Palette.red.opacity(0.15))
                Image(systemName: item.scope.icon).font(.system(size: 13, weight: .bold)).foregroundColor(Palette.red)
            }
            .frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.scope.title)
                    .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.bone)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(item.note)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(up || down ? Palette.gold : Palette.muted)
            }
            Spacer(minLength: 4)
            HStack(spacing: 6) {
                Text("\(item.current)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.muted)
                    .environment(\.layoutDirection, .leftToRight)
                Image(systemName: up ? "arrow.left" : (down ? "arrow.right" : "equal"))
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundColor(up ? Palette.green : (down ? Palette.red : Palette.muted))
                Text("\(item.recommended)")
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                    .foregroundColor(up ? Palette.gold : Palette.bone)
                    .environment(\.layoutDirection, .leftToRight)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .background(up ? Palette.red.opacity(0.10) : Palette.soft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(up ? Palette.red.opacity(0.4) : Palette.line, lineWidth: 1))
    }

    // MARK: - Levels

    private func levelsCard(_ result: CalibrationResult) -> some View {
        let maxScore = max(result.levels.map { $0.score }.max() ?? 1, 0.0001)
        let bestIndex = result.levels.max(by: { $0.score < $1.score })?.levelIndex ?? 0
        return Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title: "أداؤك على السرعات", subtitle: "النتيجة بتجمع الدقة والسرعة ودقة التصويب — الجولة الأقوى هي اللي بنبني عليها", icon: "speedometer")
                ForEach(result.levels) { level in
                    let isBest = level.levelIndex == bestIndex
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Text("جولة \(level.levelIndex + 1)")
                                .font(.system(size: 12, weight: .heavy, design: .rounded))
                                .foregroundColor(Palette.bone)
                            Text(level.speedLabel)
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundColor(Palette.muted)
                            if isBest { Tag(text: "الأفضل", color: Palette.gold) }
                            Spacer()
                            Text("\(level.hits)/\(level.shots) • \(Int(level.avgTimeMs)) ms • خطأ \(String(format: "%.1f°", level.avgErrorDeg))")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(Palette.muted)
                                .environment(\.layoutDirection, .leftToRight)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Palette.soft2)
                                Capsule()
                                    .fill(isBest ? Palette.gold : Palette.red.opacity(0.8))
                                    .frame(width: max(6, geo.size.width * CGFloat(level.score / maxScore)))
                            }
                        }
                        .frame(height: 6)
                    }
                }
            }
        }
    }

    // MARK: - Explanation

    private func explainCard(_ result: CalibrationResult) -> some View {
        Card(padding: 16) {
            VStack(alignment: .leading, spacing: 9) {
                SectionTitle(title: "ليه الأرقام دي؟", icon: "info.circle.fill")
                Text("الاختبار قاس تصويبك على 3 سرعات مختلفة (أبطأ/زي الحالية/أسرع) ونفس الإعدادات اللي اخترتها من ببجي: وضع الكاميرا، الجيروسكوب، تسريع التمرير الأفقي. حسابياً طلعنا أفضل نسبة تغيير لحساسيتك، وزّعناها على كل منظار حسب الزوم، وضفنا دفعة التقوية اللي اخترتها.")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(Array(result.advice.enumerated()), id: \.offset) { _, line in
                    HStack(alignment: .top, spacing: 7) {
                        Circle().fill(Palette.red).frame(width: 5, height: 5).padding(.top, 5)
                        Text(line)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(Palette.bone.opacity(0.88))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var disclaimer: some View {
        Text("SensLab مش تابع لـ KRAFTON ولا Tencent ولا PUBG Mobile. الأرقام تقديرية ومبنية على أدائك في الاختبار — جرّبها في الـTraining Ground قبل الرانكد.")
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundColor(Palette.muted.opacity(0.8))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 6)
    }

    // MARK: - Actions

    private func shareImage(_ result: CalibrationResult) {
        let renderer = ImageRenderer(content:
            ResultShareCard(result: result)
                .environment(\.layoutDirection, .rightToLeft)
                .frame(width: 390)
        )
        renderer.scale = 2.0
        if let image = renderer.uiImage {
            sharePayload = ShareImagePayload(image: image)
        } else {
            showToast("تعذّر تجهيز الصورة — جرّب نسخ الأرقام")
        }
    }

    private func copyText(_ result: CalibrationResult) {
        var lines: [String] = []
        lines.append("SensLab — أرقام الحساسية المقترحة")
        lines.append(result.headline)
        lines.append("نسبة نجاح التوصية: \(Int((result.successChance * 100).rounded()))%")
        lines.append("")
        lines.append("المنظار | القديم → الجديد")
        for item in result.recommendations {
            lines.append("\(item.scope.shortTitle): \(item.current) → \(item.recommended) (\(String(format: "%+.0f%%", item.changePercent)))")
        }
        lines.append("")
        lines.append("دقة الاختبار: \(result.totalHits)/\(result.totalShots)")
        lines.append("وضع الكاميرا: \(model.settings.cameraModeTitle) • الجيروسكوب: \(model.settings.gyroEnabled ? "ON" : "OFF") • تسريع السحب: \(model.settings.horizontalSwipeAcceleration ? "ON" : "OFF")")
        UIPasteboard.general.string = lines.joined(separator: "\n")
        showToast("اتنسخت الأرقام ✓")
    }

    private func showToast(_ message: String) {
        withAnimation(.easeOut(duration: 0.2)) { toast = message }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.easeOut(duration: 0.2)) {
                if toast == message { toast = nil }
            }
        }
    }
}
