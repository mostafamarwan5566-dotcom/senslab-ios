import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @FocusState private var focusedScope: Scope?
    @State private var presetName = ""
    @State private var savedToast: String?

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(spacing: 16) {
                        header
                        if let result = model.result {
                            lastResultCard(result)
                        }
                        heroCard
                        settingsCard
                        presetsCard
                        boostCard
                        recoilTeaser
                        howItWorks
                        disclaimer
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 30)
                }
                .scrollDismissesKeyboard(.interactively)
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
            .onTapGesture {
                focusedScope = nil
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [Palette.red, Palette.redDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                Circle()
                    .stroke(Palette.bone.opacity(0.9), lineWidth: 3)
                    .padding(9)
                Circle()
                    .fill(Palette.bone)
                    .frame(width: 8, height: 8)
                Rectangle().fill(Palette.bone).frame(width: 4, height: 20).offset(y: -20)
                Rectangle().fill(Palette.bone).frame(width: 4, height: 20).offset(y: 20)
                Rectangle().fill(Palette.bone).frame(width: 20, height: 4).offset(x: -20)
                Rectangle().fill(Palette.bone).frame(width: 20, height: 4).offset(x: 20)
            }
            .frame(width: 58, height: 58)
            .shadow(color: Palette.red.opacity(0.5), radius: 14, y: 6)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                    Text("SensLab")
                        .font(.system(size: 27, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone)
                    Tag(text: "PUBG MOBILE", color: Palette.red)
                }
                Text("اضبط حساسيتك وارتداد أسلحتك على إيدك إنت")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(Palette.muted)
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 4)
    }

    // MARK: - Last result

    private func lastResultCard(_ result: CalibrationResult) -> some View {
        Button {
            model.selectedTab = 3
        } label: {
            Card(padding: 14, border: Palette.red.opacity(0.4)) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().stroke(Palette.soft, lineWidth: 7)
                        Circle()
                            .trim(from: 0, to: CGFloat(result.successChance))
                            .stroke(Palette.red, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(Int((result.successChance * 100).rounded()))%")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                    }
                    .frame(width: 52, height: 52)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("آخر نتيجة — نسبة النجاح \(Int((result.successChance * 100).rounded()))%")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(Palette.red)
                        Text(result.headline)
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                            .lineLimit(2)
                        Text(result.date.formatted(date: .abbreviated, time: .shortened))
                            .font(.system(size: 11))
                            .foregroundColor(Palette.muted)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.left")
                        .foregroundColor(Palette.muted)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Hero

    private var heroCard: some View {
        Card(padding: 18, border: Palette.red.opacity(0.35)) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 7) {
                    Image(systemName: "flame.fill")
                        .foregroundColor(Palette.red)
                    Text("اعرف الـ Sens المثالي في 3 دقايق")
                        .font(.system(size: 19, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone)
                }
                Text("اختبار تصويب قصير بيجرّب عليك 3 سرعات مختلفة بدون ما يقولك على أنهي واحدة، بيقيس سرعتك ودقتك، وبيطلعلك أرقام كل المناظير + نسبة نجاح التوصية.")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundColor(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    miniFeature(icon: "scope", title: "اختبار 18 هدف")
                    miniFeature(icon: "chart.bar.fill", title: "نسبة نجاح")
                    miniFeature(icon: "speedometer", title: "أقوى بنسبة")
                }

                BigButton(
                    title: "ابدأ اختبار الحساسية",
                    subtitle: "18 هدف على 3 سرعات — 3 دقائق تقريبًا",
                    systemImage: "play.fill",
                    style: .primary
                ) {
                    model.selectedTab = 1
                }
            }
        }
    }

    private func miniFeature(icon: String, title: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(Palette.red)
            Text(title)
                .font(.system(size: 10.5, weight: .bold))
                .foregroundColor(Palette.bone)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Current settings

    private var settingsCard: some View {
        Card(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "أرقامك الحالية في اللعبة", subtitle: "اكتب أرقام الـ Camera Sensitivity من إعدادات PUBG — بتتحفظ تلقائيًا ومش هتحتاج تكتبها كل مرة", icon: "slider.horizontal.3")

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("الاسكوبات اللي عايز تظبطها")
                            .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                        Spacer()
                        if model.settings.activeScopes.count < Scope.allCases.count {
                            Button("تحديد الكل") {
                                model.settings.selectAllScopes()
                            }
                            .font(.system(size: 11.5, weight: .heavy))
                            .foregroundColor(Palette.red)
                            .buttonStyle(.plain)
                        }
                    }
                    FlowLayout(spacing: 8) {
                        ForEach(Scope.allCases) { scope in
                            scopeChip(scope)
                        }
                    }
                    Text("مثال: لو عايز تظبط بدون منظار و Red Dot بس، اضغط على باقي الاسكوبات عشان تقفلها — النتيجة هتطلع للأرقام اللي اخترتها بس والباقي هيفضل زي ما هو.")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .background(Palette.soft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(model.settings.activeScopes) { scope in
                        scopeField(scope)
                    }
                }

                Divider().background(Palette.line)

                Toggle(isOn: $model.settings.adsEnabled) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text("ADS Sensitivity شغالة ON")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Palette.bone)
                        Text("لو مقفولة في اللعبة، أرقام الـ Camera هي اللي بتشتغل وإنت بتضرب.")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(Palette.muted)
                    }
                }
                .tint(Palette.red)

                HStack {
                    if let saved = model.lastSavedAt {
                        Label("محفوظ تلقائيًا \(saved.formatted(date: .omitted, time: .shortened))", systemImage: "checkmark.circle.fill")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundColor(Palette.green)
                    }
                    Spacer(minLength: 0)
                    Button {
                        model.resetSettings()
                    } label: {
                        Label("رجّع الافتراضي", systemImage: "arrow.counterclockwise")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(Palette.muted)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func scopeChip(_ scope: Scope) -> some View {
        let selected = model.settings.selectedScopes.contains(scope.rawValue)
        return Button {
            model.settings.toggleScope(scope)
        } label: {
            HStack(spacing: 5) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 12, weight: .bold))
                Image(systemName: scope.icon)
                    .font(.system(size: 11, weight: .bold))
                Text(scope.shortTitle)
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
            }
            .foregroundColor(selected ? Palette.bone : Palette.muted)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(selected ? Palette.red.opacity(0.88) : Palette.ink.opacity(0.55), in: Capsule())
            .overlay(Capsule().stroke(selected ? Palette.bone.opacity(0.4) : Palette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Saved presets

    private var presetsCard: some View {
        Card(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "إعداداتي المحفوظة", subtitle: "احفظ أرقامك أو أي بيلد واستدعيه بضغطة — الإعدادات الحالية بتتحفظ تلقائيًا برضه", icon: "bookmark.fill")

                HStack(spacing: 8) {
                    TextField("اسم الإعدادات (مثال: بيلد الرانكد)", text: $presetName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Palette.bone)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Palette.ink.opacity(0.65), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(Palette.line, lineWidth: 1))
                    Button {
                        let preset = model.savePreset(named: presetName)
                        presetName = ""
                        showSaved("تم حفظ «\(preset.name)» ✓")
                    } label: {
                        Label("حفظ الحالية", systemImage: "square.and.arrow.down.fill")
                            .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Palette.bone, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                if let savedToast {
                    Label(savedToast, systemImage: "checkmark.seal.fill")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundColor(Palette.green)
                }

                if model.presets.isEmpty {
                    Text("لسه محفظتش أي إعدادات. اكتب أرقامك فوق واضغط «حفظ الحالية» — هتفضل محفوظة على جهازك حتى لو قفلت التطبيق، وهتلاقيها هنا في أي وقت.")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(Palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(spacing: 8) {
                        ForEach(model.presets) { preset in
                            presetRow(preset)
                        }
                    }
                }
            }
        }
    }

    private func presetRow(_ preset: SensPreset) -> some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Palette.red.opacity(0.15))
                Image(systemName: "bookmark.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Palette.red)
            }
            .frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text(preset.name)
                    .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.bone)
                    .lineLimit(1)
                Text("\(preset.settings.activeScopesTitle) • \(preset.date.formatted(date: .abbreviated, time: .shortened))")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(Palette.muted)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Button {
                model.applyPreset(preset)
                showSaved("تم استرجاع «\(preset.name)» ✓")
            } label: {
                Text("استرجاع")
                    .font(.system(size: 11.5, weight: .heavy))
                    .foregroundColor(Palette.bone)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Palette.red.opacity(0.75), in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                model.deletePreset(preset)
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Palette.muted)
                    .frame(width: 28, height: 30)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    private func showSaved(_ message: String) {
        withAnimation(.easeOut(duration: 0.2)) {
            savedToast = message
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeOut(duration: 0.2)) {
                if savedToast == message {
                    savedToast = nil
                }
            }
        }
    }

    private func scopeField(_ scope: Scope) -> some View {
        HStack(spacing: 8) {
            Image(systemName: scope.icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Palette.red)
                .frame(width: 22)
            Text(scope.shortTitle)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(Palette.bone)
                .lineLimit(1)
            Spacer(minLength: 4)
            TextField("0", value: Binding(
                get: { model.settings.value(for: scope) },
                set: { model.settings.set($0, for: scope) }
            ), format: .number)
            .keyboardType(.numberPad)
            .focused($focusedScope, equals: scope)
            .multilineTextAlignment(.center)
            .font(.system(size: 16, weight: .heavy, design: .rounded))
            .foregroundColor(Palette.bone)
            .frame(width: 50)
            .padding(.vertical, 6)
            .background(Palette.ink.opacity(0.7), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).stroke(focusedScope == scope ? Palette.red : Palette.line, lineWidth: 1))
            .environment(\.layoutDirection, .leftToRight)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Boost

    private var boostCard: some View {
        Card(padding: 16, border: Palette.gold.opacity(0.35)) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "bolt.fill")
                        .foregroundColor(Palette.gold)
                    Text("دفعة تقوية الحساسية")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone)
                    Spacer()
                    Text("+\(Int(model.settings.boostPercent))%")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.gold)
                }
                Text("بعد ما الاختبار يطلع النسبة المناسبة لإيدك، بنزوّد عليها دفعة عشان الحساسية تبقى أقوى بوضوح وتلحق الحركة السريعة. اختار قد إيه:")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)

                Toggle(isOn: $model.settings.boostEnabled) {
                    Text("فعّل الدفعة الإضافية")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Palette.bone)
                }
                .tint(Palette.gold)

                if model.settings.boostEnabled {
                    HStack(spacing: 10) {
                        Text("+0%").font(.system(size: 11, weight: .bold)).foregroundColor(Palette.muted)
                        Slider(value: $model.settings.boostPercent, in: 0...25, step: 1)
                            .tint(Palette.gold)
                        Text("+25%").font(.system(size: 11, weight: .bold)).foregroundColor(Palette.muted)
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    HStack(spacing: 8) {
                        boostPreset(8, label: "خفيفة")
                        boostPreset(12, label: "متوازنة")
                        boostPreset(18, label: "قوية")
                        boostPreset(24, label: "أقصى")
                    }
                }
            }
        }
    }

    private func boostPreset(_ value: Double, label: String) -> some View {
        let active = Int(model.settings.boostPercent) == Int(value)
        return Button {
            model.settings.boostPercent = value
        } label: {
            Text("+\(Int(value))% \(label)")
                .font(.system(size: 11.5, weight: .bold))
                .foregroundColor(active ? Palette.ink : Palette.bone)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity)
                .background(active ? Palette.gold : Palette.soft, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!model.settings.boostEnabled)
        .opacity(model.settings.boostEnabled ? 1 : 0.45)
    }

    // MARK: - Recoil teaser

    private var recoilTeaser: some View {
        Button {
            model.selectedTab = 2
        } label: {
            Card(padding: 16, border: Palette.red.opacity(0.3)) {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(Palette.red.opacity(0.18))
                        Image(systemName: "flame.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(Palette.red)
                    }
                    .frame(width: 46, height: 46)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("مدرب الارتدادات — نمط كل سلاح زي PUBG")
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                            .multilineTextAlignment(.leading)
                        Text("10 أسلحة • نمط الرش الكامل + تدريب مباشر على التحكم في الارتداد")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(Palette.muted)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.left")
                        .foregroundColor(Palette.muted)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - How it works

    private var howItWorks: some View {
        Card(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "إزاي الاختبار بيشتغل؟", icon: "questionmark.circle.fill")
                step("1", "اكتب أرقامك الحالية (اختياري) واختار قوة الدفعة.")
                step("2", "العب الاختبار: حرّك المؤشر بالسحب وصوّب على الهدف واضغط «اضرب». 3 جولات بسرعات مختلفة.")
                step("3", "بنحلل سرعتك ودقتك في كل جولة ونطلع لك أفضل نسبة تغيير لكل منظار مع نسبة نجاح.")
                step("4", "طبّق الأرقام في اللعبة وجرّبها في الـTraining Ground قبل الرانكد.")
            }
        }
    }

    private func step(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(number)
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .foregroundColor(Palette.bone)
                .frame(width: 22, height: 22)
                .background(Palette.red, in: Circle())
            Text(text)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(Palette.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var disclaimer: some View {
        Text("SensLab مش تابع لـ KRAFTON ولا Tencent ولا PUBG Mobile. الأرقام تقديرية ومبنية على قياس أدائك، وارتدادات الأسلحة تقريبية للتدريب.")
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(Palette.muted.opacity(0.8))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 6)
    }
}
