import SwiftUI
import UIKit

struct RingProgressView: View {
    let progress: Double
    var lineWidth: CGFloat = 10
    var color: Color = Palette.red
    var size: CGFloat = 120
    var title: String? = nil
    var caption: String? = nil

    var body: some View {
        ZStack {
            Circle()
                .stroke(Palette.soft2, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(
                    AngularGradient(colors: [color.opacity(0.45), color], center: .center, startAngle: .degrees(-90), endAngle: .degrees(270)),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.5), value: progress)
            VStack(spacing: 2) {
                if let title {
                    Text(title)
                        .font(.system(size: size * 0.26, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone)
                        .environment(\.layoutDirection, .leftToRight)
                }
                if let caption {
                    Text(caption)
                        .font(.system(size: max(10, size * 0.085), weight: .bold))
                        .foregroundColor(Palette.muted)
                        .environment(\.layoutDirection, .rightToLeft)
                }
            }
        }
        .frame(width: size, height: size)
    }
}

struct ShareImagePayload: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct ResultShareCard: View {
    let result: CalibrationResult

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 8) {
                    ZStack {
                        Circle().fill(Palette.red)
                        Circle().stroke(Palette.bone, lineWidth: 2).padding(5)
                        Circle().fill(Palette.bone).frame(width: 5, height: 5)
                    }
                    .frame(width: 34, height: 34)
                    Text("SensLab")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone)
                }
                Spacer()
                Text("PUBG MOBILE")
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.bone)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Palette.red, in: Capsule())
                    .environment(\.layoutDirection, .leftToRight)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(result.headline)
                    .font(.system(size: 23, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.gold)
                    .fixedSize(horizontal: false, vertical: true)
                Text(result.verdict)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 10) {
                shareStat(value: "\(Int((result.successChance * 100).rounded()))%", title: "نسبة النجاح")
                shareStat(value: "\(result.totalHits)/\(result.totalShots)", title: "الإصابات")
                shareStat(value: "\(Int(result.boostPercent.rounded()))%", title: result.boostEnabled ? "دفعة إضافية" : "بدون دفعة")
            }
            VStack(spacing: 6) {
                ForEach(result.recommendations) { item in
                    HStack(spacing: 8) {
                        Text(item.scope.shortTitle)
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                            .frame(width: 66, alignment: .leading)
                            .environment(\.layoutDirection, .leftToRight)
                        Text("\(item.current)")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(Palette.muted)
                            .frame(width: 38, alignment: .center)
                            .environment(\.layoutDirection, .leftToRight)
                        Image(systemName: item.recommended > item.current ? "arrow.left" : (item.recommended < item.current ? "arrow.right" : "equal"))
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundColor(item.recommended > item.current ? Palette.red : Palette.muted)
                        Text("\(item.recommended)")
                            .font(.system(size: 19, weight: .heavy, design: .rounded))
                            .foregroundColor(item.recommended > item.current ? Palette.gold : Palette.bone)
                            .frame(width: 48, alignment: .center)
                            .environment(\.layoutDirection, .leftToRight)
                        Spacer(minLength: 0)
                        Text(String(format: "%+.0f%%", item.changePercent))
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .foregroundColor(item.changePercent > 0.5 ? Palette.green : Palette.muted)
                            .environment(\.layoutDirection, .leftToRight)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Palette.soft, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
            Text("الأرقام تقديرية ومبنية على أدائك في الاختبار • \(result.date.formatted(date: .abbreviated, time: .shortened))")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundColor(Palette.muted)
                .environment(\.layoutDirection, .rightToLeft)
        }
        .padding(18)
        .background(Palette.ink)
    }

    private func shareStat(value: String, title: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundColor(Palette.bone)
                .environment(\.layoutDirection, .leftToRight)
            Text(title)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundColor(Palette.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
