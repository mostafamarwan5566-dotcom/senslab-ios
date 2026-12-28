import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @FocusState private var focusedScope: Scope?
    @State private var presetName = ""
    @State private var savedToast: String?

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(spacing: 14) {
                    header
                    HStack(alignment: .top, spacing: 14) {
                        VStack(spacing: 14) {
                            heroCard
                            if let result = model.result {
                                lastResultCard(result)
                            }
                            presetsCard
                            howItWorks
                        }
                        .frame(maxWidth: .infinity)

                        VStack(spacing: 14) {
                            settingsCard
                            gameplayCard
                            boostCard
                        }
                        .frame(maxWidth: .infinity)
                    }
                    disclaimer
                }
                .padding(.horizontal, 28)
                .padding(.top, 20)
                .padding(.bottom, 34)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollIndicators(.hidden)
            .safeAreaPadding(.top, 18)
            .safeAreaPadding(.bottom, 12)
        }
        .onTapGesture {
            focusedScope = nil
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [Palette.red, Palette.redDeep], startPoint: .topLeading, endPoint: .bottomTrailing))
                Circle().stroke(Palette.bone.opacity(0.9), lineWidth: 2.5).padding(7)
                Circle().fill(Palette.bone).frame(width: 6, height: 6)
                Rectangle().fill(Palette.bone).frame(width: 3, height: 15).offset(y: -15)
                Rectangle().fill(Palette.bone).frame(width: 3, height: 15).offset(y: 15)
                Rectangle().fill(Palette.bone).frame(width: 15, height: 3).offset(x: -15)
                Rectangle().fill(Palette.bone).frame(width: 15, height: 3).offset(x: 15)
            }
            .frame(width: 46, height: 46)
            .shadow(color: Palette.red.opacity(0.5), radius: 12, y: 5)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 7) {
                    Text("SensLab")
                        .font(.system(size: 24, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone)
                    Tag(text: "PUBG MOBILE", color: Palette.red)
                }
                Text("اضبط حساسيتك وارتداد أسلحتك على إيدك — نفس مكان تدريب ببجي بره ببجي")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(Palette.muted)
            }
            Spacer(minLength: 0)

                    HStack(spacing: 7) {
                        summaryPill(icon: "camera.fill", text: model.settings.cameraMode == "fpp" ? "FPP" : "TPP", tint: Palette.blue)
                        summaryPill(icon: "gyroscope", text: model.settings.gyroEnabled ? "Gyro ON" : "Gyro OFF", tint: model.settings.gyroEnabled ? Palette.green : Palette.muted)
                        summaryPill(icon: "scope", text: "\(model.settings.activeScopes.count) اسكوب", tint: Palette.gold)
                        summaryPill(icon: "arrow.left.arrow.right", text: model.settings.horizontalSwipeAcceleration ? "تسريع ON" : "تسريع OFF", tint: model.settings.horizontalSwipeAcceleration ? Palette.green : Palette.muted)
                    }
            if model.result != nil {
                Button {
                    model.screen = .result
                } label: {
                    Label("النتيجة", systemImage: "chart.bar.fill")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundColor(Palette.ink)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Palette.bone, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 4)
    }

    private func summaryPill(icon: String, text: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 10, weight: .bold))
            Text(text).font(.system(size: 10.5, weight: .heavy, design: .rounded))
        }
        .foregroundColor(tint)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(tint.opacity(0.12), in: Capsule())
        .overlay(Capsule().stroke(tint.opacity(0.3), lineWidth: 1))
        .environment(\.layoutDirection, .leftToRight)
    }

    // MARK: - Hero

    private var heroCard: some View {
        Card(padding: 18, border: Palette.red.opacity(0.4)) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 7) {
                    Image(systemName: "flame.fill").foregroundColor(Palette.red)
                    Text("اعرف الـ Sens المثالي في 3 دقايق")
                        .font(.system(size: 19, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone)
                }
                Text("اختبار تصويب قصير في ساحة بالعرض زي ببجي: الكاميرا هي اللي بتلف والمؤشر في نص الشاشة، وبتجرّب عليك 3 سرعات مختلفة، ونقيس سرعتك ودقتك. النتيجة بتطلعلك أرقام كل المنظار + نسبة نجاح التوصية + دفعة تقوية تختارها.")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    miniFeature(icon: "scope", title: "18 هدف")
                    miniFeature(icon: "chart.bar.fill", title: "نسبة نجاح")
                    miniFeature(icon: "speedometer", title: "أقوى بنسبة")
                    miniFeature(icon: "gyroscope", title: "لمس + Gyro")
                }

                BigButton(
                    title: "ابدأ اختبار الحساسية",
                    subtitle: "3 جولات × 6 أهداف في ساحة بالعرض — باللمس أو Gyro أو الاتنين",
                    systemImage: "play.fill",
                    style: .primary
                ) {
                    Haptics.medium()
                    model.screen = .test
                }

                Button {
                    Haptics.selection()
                    model.screen = .range
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "flame.fill")
                        Text("ساحة تدريب الارتداد (\(WeaponLibrary.all.count) سلاح)")
                            .font(.system(size: 14, weight: .heavy, design: .rounded))
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.left").font(.system(size: 12, weight: .heavy))
                    }
                    .foregroundColor(Palette.bone)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Palette.soft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Palette.red.opacity(0.35), lineWidth: 1))
                }
                .buttonStyle(.plain)

                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.2.circlepath.camera")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Palette.blue)
                    Text("الاختبار والساحة شغالين بالعرض بس (لف الموبايل). لو مش بيلف اقفل «قفل التدوير» من الكنترول سنتر.")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 2)
            }
        }
    }

    private func miniFeature(icon: String, title: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 13, weight: .bold)).foregroundColor(Palette.red)
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(Palette.bone)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    // MARK: - Last result

    private func lastResultCard(_ result: CalibrationResult) -> some View {
        Button {
            model.screen = .result
        } label: {
            Card(padding: 12, border: Palette.red.opacity(0.4)) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().stroke(Palette.soft, lineWidth: 6)
                        Circle()
                            .trim(from: 0, to: CGFloat(result.successChance))
                            .stroke(Palette.red, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text("\(Int((result.successChance * 100).rounded()))%")
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                    }
                    .frame(width: 46, height: 46)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("آخر نتيجة — نسبة النجاح \(Int((result.successChance * 100).rounded()))%")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Palette.red)
                        Text(result.headline)
                            .font(.system(size: 14, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                            .lineLimit(2)
                        Text("\(result.date.formatted(date: .abbreviated, time: .shortened)) • \((result.calibratedScopes?.count ?? Scope.allCases.count)) اسكوب")
                            .font(.system(size: 10))
                            .foregroundColor(Palette.muted)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.left").foregroundColor(Palette.muted)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Settings card

    private var settingsCard: some View {
        Card(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "أرقامك الحالية في اللعبة", subtitle: "اكتب أرقام Camera + Gyro من إعدادات PUBG — بتتحفظ تلقائيًا ومش هتحتاج تكتبها كل مرة", icon: "slider.horizontal.3")

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("الاسكوبات اللي عايز تظبطها")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.bone)
                        Spacer()
                        if model.settings.activeScopes.count < Scope.allCases.count {
                            Button("تحديد الكل") {
                                Haptics.selection()
                                model.settings.selectAllScopes()
                            }
                            .font(.system(size: 11.5, weight: .heavy))
                            .foregroundColor(Palette.red)
                            .buttonStyle(.plain)
                        }
                    }
                    FlowLayout(spacing: 7) {
                        ForEach(Scope.allCases) { scope in
                            scopeChip(scope)
                        }
                    }
                    Text("مثال: لو عايز تظبط بدون منظار و Red Dot بس، اضغط على باقي الاسكوبات عشان تقفلها — النتيجة تطلع للأرقام اللي اخترتها بس والباقي يفضل زي ما هو.")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(Palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .background(Palette.soft, in: RoundedRectangle(cornerRadius: 13, style: .continuous))

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(model.settings.activeScopes) { scope in
                        scopeField(scope)
                    }
                }

                HStack {
                    if let saved = model.lastSavedAt {
                        Label("محفوظ تلقائيًا \(saved.formatted(date: .omitted, time: .shortened))", systemImage: "checkmark.circle.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Palette.green)
                    }
                    Spacer(minLength: 0)
                    Button {
                        Haptics.selection()
                        model.resetSettings()
                    } label: {
                        Label("رجّع الافتراضي", systemImage: "arrow.counterclockwise")
                            .font(.system(size: 11.5, weight: .bold))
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
            Haptics.selection()
            model.settings.toggleScope(scope)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle").font(.system(size: 11, weight: .bold))
                Image(systemName: scope.icon).font(.system(size: 10, weight: .bold))
                Text(scope.shortTitle).font(.system(size: 11.5, weight: .heavy, design: .rounded))
            }
            .foregroundColor(selected ? Palette.bone : Palette.muted)
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(selected ? Palette.red.opacity(0.88) : Palette.ink.opacity(0.55), in: Capsule())
            .overlay(Capsule().stroke(selected ? Palette.bone.opacity(0.4) : Palette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func scopeField(_ scope: Scope) -> some View {
        HStack(spacing: 6) {
            Image(systemName: scope.icon).font(.system(size: 11, weight: .bold)).foregroundColor(Palette.red)
            Text(scope.shortTitle)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Palette.bone)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 2)
            TextField("0", value: Binding(
                get: { model.settings.value(for: scope) },
                set: { model.settings.set($0, for: scope) }
            ), format: .number)
            .keyboardType(.numberPad)
            .focused($focusedScope, equals: scope)
            .multilineTextAlignment(.center)
            .font(.system(size: 15, weight: .heavy, design: .rounded))
            .foregroundColor(Palette.bone)
            .frame(width: 44)
            .padding(.vertical, 5)
            .background(Palette.ink.opacity(0.7), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(focusedScope == scope ? Palette.red : Palette.line, lineWidth: 1))
            .environment(\.layoutDirection, .leftToRight)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    // MARK: - Gameplay settings (camera/gyro/swipe acceleration)

    private var gameplayCard: some View {
        Card(padding: 16, border: Palette.blue.opacity(0.3)) {
            VStack(alignment: .leading, spacing: 11) {
                SectionTitle(title: "إعدادات اللعب من ببجي", subtitle: "الاختبار بيحاكي الإعدادات دي زي ما هي في لعبتك — اختار نفس اللي عندك", icon: "gamecontroller.fill")

                HStack(spacing: 8) {
                    Text("وضع الكاميرا")
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone)
                    Spacer()
                    modeButton("TPP", mode: "tpp", icon: "figure.stand")
                    modeButton("FPP", mode: "fpp", icon: "eye.fill")
                }

                settingToggle(
                    title: "ADS Sensitivity",
                    subtitle: "لو مفعّلة في ببجي، أرقام كل منظار بتشتغل وأنت بتضرب. لو مقفولة بنستخدم رقم الـCamera.",
                    isOn: $model.settings.adsEnabled
                )

                settingToggle(
                    title: "Gyroscope (جيروسكوب)",
                    subtitle: "لو مفعّل، الاختبار بياخد حركة ميل الموبايل فعلًا (لازم تسمح للحركة أول مرة) — والـaim بيتحرك بميل الموبايل.",
                    isOn: $model.settings.gyroEnabled
                )
                if model.settings.gyroEnabled {
                    sliderRow(title: "حساسية الجيروسكوب", value: Binding(
                        get: { Double(model.settings.gyroSensitivity) },
                        set: { model.settings.gyroSensitivity = Int($0) }
                    ), range: 0...400, tint: Palette.green)
                    settingToggle(
                        title: "ADS Gyroscope",
                        subtitle: "جيروسكوب منفصل وقت فتح المنظار/الـADS.",
                        isOn: $model.settings.gyroAdsEnabled
                    )
                    if model.settings.gyroAdsEnabled {
                        sliderRow(title: "حساسية ADS للجيروسكوب", value: Binding(
                            get: { Double(model.settings.gyroAdsSensitivity) },
                            set: { model.settings.gyroAdsSensitivity = Int($0) }
                        ), range: 0...400, tint: Palette.green)
                    }
                    HStack(spacing: 10) {
                        settingToggle(
                            title: "عكس الجيروسكوب يمين/شمال",
                            subtitle: "لو الميل يمين لُف شمال بدّل ده.",
                            isOn: $model.settings.gyroInvertYaw
                        )
                        settingToggle(
                            title: "عكس الجيروسكوب فوق/تحت",
                            subtitle: "لو الميل لفوق لُف تحت بدّل ده.",
                            isOn: $model.settings.gyroInvertPitch
                        )
                    }
                    .padding(.vertical, 2)
                }

                settingToggle(
                    title: "Horizontal Swipe Acceleration (تسريع التمرير الأفقي)",
                    subtitle: "لو مفعّل في ببجي: السحبات السريعة بتلف أكتر. الاختبار هنا بيحاكيه، فسيبه ON لو عندك ON — ولو OFF سيبه OFF.",
                    isOn: $model.settings.horizontalSwipeAcceleration
                )

                settingToggle(
                    title: "Aim Assist",
                    subtitle: "خيار موجود في ببجي (لمساعدتك على الهدف في الـADS). الاختبار مش بيحاكي المساعدة دي — بنسجله بس عشان النصايح.",
                    isOn: $model.settings.aimAssistEnabled
                )
            }
        }
    }

    private func modeButton(_ title: String, mode: String, icon: String) -> some View {
        let active = model.settings.cameraMode == mode
        return Button {
            Haptics.selection()
            model.settings.cameraMode = mode
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 11, weight: .bold))
                Text(title).font(.system(size: 12.5, weight: .heavy, design: .rounded))
            }
            .foregroundColor(active ? Palette.ink : Palette.bone)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(active ? Palette.bone : Palette.soft, in: Capsule())
            .overlay(Capsule().stroke(active ? .clear : Palette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func settingToggle(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(Palette.bone)
                Text(subtitle)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .tint(Palette.red)
    }

    private func sliderRow(title: String, value: Binding<Double>, range: ClosedRange<Double>, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundColor(Palette.bone)
                Spacer()
                Text("\(Int(value.wrappedValue))")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundColor(tint)
                    .environment(\.layoutDirection, .leftToRight)
            }
            Slider(value: value, in: range, step: 1)
                .tint(tint)
                .environment(\.layoutDirection, .leftToRight)
        }
        .padding(10)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - Presets

    private var presetsCard: some View {
        Card(padding: 16) {
            VStack(alignment: .leading, spacing: 11) {
                SectionTitle(title: "إعداداتي المحفوظة", subtitle: "احفظ أرقامك أو أي بيلد واستدعيه بضغطة — الحالية بتتحفظ تلقائيًا برضه", icon: "bookmark.fill")

                HStack(spacing: 8) {
                    TextField("اسم الإعدادات (مثال: بيلد الرانكد)", text: $presetName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Palette.bone)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(Palette.ink.opacity(0.65), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).stroke(Palette.line, lineWidth: 1))
                    Button {
                        let preset = model.savePreset(named: presetName)
                        presetName = ""
                        Haptics.success()
                        showSaved("تم حفظ «\(preset.name)» ✓")
                    } label: {
                        Label("حفظ الحالية", systemImage: "square.and.arrow.down.fill")
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .foregroundColor(Palette.ink)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Palette.bone, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                if let savedToast {
                    Label(savedToast, systemImage: "checkmark.seal.fill")
                        .font(.system(size: 11.5, weight: .heavy))
                        .foregroundColor(Palette.green)
                }

                if model.presets.isEmpty {
                    Text("لسه محفظتش أي إعدادات. اكتب أرقامك فوق واضغط «حفظ الحالية» — هتفضل محفوظة على جهازك حتى لو قفلت التطبيق.")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(Palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    VStack(spacing: 7) {
                        ForEach(model.presets) { preset in
                            presetRow(preset)
                        }
                    }
                }
            }
        }
    }

    private func presetRow(_ preset: SensPreset) -> some View {
        HStack(spacing: 9) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Palette.red.opacity(0.15))
                Image(systemName: "bookmark.fill").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.red)
            }
            .frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(preset.name)
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundColor(Palette.bone)
                    .lineLimit(1)
                Text("\(preset.settings.activeScopesTitle) • \(preset.settings.cameraMode.uppercased()) • \(preset.settings.gyroEnabled ? "Gyro ON" : "Gyro OFF")")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(Palette.muted)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Button {
                Haptics.selection()
                model.applyPreset(preset)
                showSaved("تم استرجاع «\(preset.name)» ✓")
            } label: {
                Text("استرجاع")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(Palette.bone)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Palette.red.opacity(0.75), in: Capsule())
            }
            .buttonStyle(.plain)
            Button {
                Haptics.light()
                model.deletePreset(preset)
            } label: {
                Image(systemName: "trash").font(.system(size: 12, weight: .bold)).foregroundColor(Palette.muted).frame(width: 26, height: 28)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(Palette.soft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func showSaved(_ message: String) {
        withAnimation(.easeOut(duration: 0.2)) { savedToast = message }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeOut(duration: 0.2)) {
                if savedToast == message { savedToast = nil }
            }
        }
    }

    // MARK: - Boost

    private var boostCard: some View {
        Card(padding: 16, border: Palette.gold.opacity(0.35)) {
            VStack(alignment: .leading, spacing: 11) {
                HStack(spacing: 8) {
                    Image(systemName: "bolt.fill").foregroundColor(Palette.gold)
                    Text("دفعة تقوية الحساسية")
                        .font(.system(size: 15.5, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.bone)
                    Spacer()
                    Text("+\(Int(model.settings.boostPercent))%")
                        .font(.system(size: 17, weight: .heavy, design: .rounded))
                        .foregroundColor(Palette.gold)
                        .environment(\.layoutDirection, .leftToRight)
                }
                Text("بعد ما الاختبار يطلع النسبة المناسبة لإيدك، بنزوّد عليها دفعة عشان الحساسية تبقى أقوى بوضوح وتلحق الحركة السريعة. اختار قد إيه:")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Palette.muted)
                    .fixedSize(horizontal: false, vertical: true)

                Toggle(isOn: $model.settings.boostEnabled) {
                    Text("فعّل الدفعة الإضافية")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundColor(Palette.bone)
                }
                .tint(Palette.gold)

                if model.settings.boostEnabled {
                    HStack(spacing: 10) {
                        Text("+0%").font(.system(size: 10.5, weight: .bold)).foregroundColor(Palette.muted)
                        Slider(value: $model.settings.boostPercent, in: 0...25, step: 1)
                            .tint(Palette.gold)
                            .environment(\.layoutDirection, .leftToRight)
                        Text("+25%").font(.system(size: 10.5, weight: .bold)).foregroundColor(Palette.muted)
                    }
                    HStack(spacing: 7) {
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
            Haptics.selection()
            model.settings.boostPercent = value
        } label: {
            Text("+\(Int(value))% \(label)")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(active ? Palette.ink : Palette.bone)
                .padding(.horizontal, 8)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity)
                .background(active ? Palette.gold : Palette.soft, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!model.settings.boostEnabled)
        .opacity(model.settings.boostEnabled ? 1 : 0.45)
    }

    // MARK: - How it works & disclaimer

    private var howItWorks: some View {
        Card(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title: "إزاي الاختبار بيشتغل؟", icon: "questionmark.circle.fill")
                step("1", "اكتب أرقامك الحالية (Camera + Gyro) واختار إعدادات لعبك (TPP/FPP، Gyro، ADS، تسريع السحب الأفقي) — بتتحفظ تلقائيًا.")
                step("2", "اختار الاسكوبات اللي عايز تظبطها بس، وبعدها ابدأ الاختبار بالعرض.")
                step("3", "لف الكاميرا بالسحب بالإصبع، ولو الجيروسكوب مفعّل ميل الموبايل يحرّك الكاميرا كمان — زي ببجي بالظبط.")
                step("4", "صوّب على الهدف (الشخصية قدامك) واضغط «اضرب». 3 جولات بسرعات مختلفة، وبعدها نشوف النتيجة + النسبة + النصايح.")
            }
        }
    }

    private func step(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Text(number)
                .font(.system(size: 10.5, weight: .heavy, design: .rounded))
                .foregroundColor(Palette.bone)
                .frame(width: 20, height: 20)
                .background(Palette.red, in: Circle())
            Text(text)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Palette.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var disclaimer: some View {
        Text("SensLab مش تابع لـ KRAFTON ولا Tencent ولا PUBG Mobile. الأرقام تقديرية ومبنية على قياس أدائك وإعداداتك، وارتدادات الأسلحة تقريبية للتدريب ومبنية على مقاييس منشورة من اللعب الحقيقي.")
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundColor(Palette.muted.opacity(0.8))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 6)
    }
}
