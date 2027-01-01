import Charts
import StoreKit
import SwiftUI
import UIKit
import UniformTypeIdentifiers

private enum AppLayout {
    /// Corner radius for surfaces the app has to draw itself. It is only a
    /// fallback: on iOS 26 `systemSurface` lets the system resolve the corners
    /// concentrically with whatever container the view sits in, so these
    /// surfaces match the list tiles next to them instead of guessing a number.
    /// The value is the radius UIKit uses for grouped list sections.
    static let cornerRadius: CGFloat = 10
    static let compactCornerRadius: CGFloat = cornerRadius
    static let tightCornerRadius: CGFloat = cornerRadius
    /// Apple's minimum target size. The set fields used to be smaller and were
    /// difficult to hit with a finger.
    static let minimumTapTarget: CGFloat = 44
    /// Vertical rhythm inside a card.
    static let cardSpacing: CGFloat = 12
    /// Padding inside a card.
    static let cardPadding: CGFloat = 14
}

private enum AppMotion {
    /// Short, crisp feedback for taps: check marks, chips, toggles.
    static let tap = Animation.spring(response: 0.28, dampingFraction: 0.72)
    /// Expanding and collapsing sections.
    static let expand = Animation.spring(response: 0.34, dampingFraction: 0.86)
    /// Progress bars, rings, and counters moving to a new value.
    static let value = Animation.spring(response: 0.5, dampingFraction: 0.9)
}

/// Single place for haptics so the whole app uses the same vocabulary:
/// light for navigating, medium for logging, success for finishing.
private enum Haptics {
    // Kept around and pre-armed. Building a generator at the moment of the tap
    // has to spin up the Taptic engine first, which delays the feedback.
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let notification = UINotificationFeedbackGenerator()

    static func tap() {
        light.impactOccurred()
        light.prepare()
    }

    static func log() {
        medium.impactOccurred()
        medium.prepare()
    }

    static func success() {
        notification.notificationOccurred(.success)
        notification.prepare()
    }

    static func warning() {
        notification.notificationOccurred(.warning)
        notification.prepare()
    }
}

/// Cards and rows that act as buttons shrink slightly while pressed. Without
/// it a tap on a large card gives no feedback at all until the screen changes.
private struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.98

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.7 : 1)
            // Short and linear on purpose. A spring here settles slowly and
            // makes every tap feel like the app is thinking about it.
            .animation(.easeOut(duration: 0.09), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableStyle {
    static var pressable: PressableStyle { PressableStyle() }
}

private enum AppearanceMode: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Hell"
    case dark = "Dunkel"

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var iconName: String {
        switch self {
        case .system: "iphone"
        case .light: "sun.max.fill"
        case .dark: "moon.fill"
        }
    }

    static func value(for rawValue: String) -> AppearanceMode {
        AppearanceMode(rawValue: rawValue) ?? .system
    }
}

private enum AppDesign: String, CaseIterable, Identifiable {
    case ocean = "Blau"
    case turquoise = "Türkis"
    case graphite = "Graphit"
    case forest = "Grün"
    case amber = "Orange"
    case violet = "Violett"
    case rose = "Rot"

    var id: String { rawValue }

    var accentColor: Color {
        switch self {
        case .ocean: Color.blue
        case .turquoise: Color(red: 0.0, green: 0.68, blue: 0.64)
        case .graphite: Color.gray
        case .forest: Color.green
        case .amber: Color.orange
        case .violet: Color.purple
        case .rose: Color.red
        }
    }

    static func value(for rawValue: String) -> AppDesign {
        if rawValue == "Gruen" {
            return .forest
        }

        return AppDesign(rawValue: rawValue) ?? .ocean
    }
}

private extension AppDesign {
    // The three surface colours are built once per design. They come from
    // `UIColor(dynamicProvider:)`, which returns a fresh instance on every
    // call — a background rebuilt on each redraw therefore never compared
    // equal to the one already on screen, and SwiftUI redid the work.
    static let pageBackgrounds: [AppDesign: Color] = [
        .ocean: adaptive(light: (0.93, 0.96, 1.0), dark: (0.02, 0.04, 0.07)),
        .turquoise: adaptive(light: (0.90, 0.99, 0.97), dark: (0.01, 0.08, 0.08)),
        .graphite: adaptive(light: (0.94, 0.94, 0.95), dark: (0.04, 0.04, 0.05)),
        .forest: adaptive(light: (0.92, 0.98, 0.93), dark: (0.02, 0.07, 0.04)),
        .amber: adaptive(light: (1.0, 0.96, 0.89), dark: (0.10, 0.06, 0.02)),
        .violet: adaptive(light: (0.96, 0.93, 1.0), dark: (0.06, 0.03, 0.09)),
        .rose: adaptive(light: (1.0, 0.93, 0.95), dark: (0.09, 0.03, 0.04))
    ]

    static let cardBackgrounds: [AppDesign: Color] = [
        .ocean: adaptive(light: (0.985, 0.992, 1.0), dark: (0.07, 0.10, 0.15)),
        .turquoise: adaptive(light: (0.965, 1.0, 0.99), dark: (0.04, 0.13, 0.13)),
        .graphite: adaptive(light: (1.0, 1.0, 1.0), dark: (0.10, 0.10, 0.11)),
        .forest: adaptive(light: (0.97, 1.0, 0.97), dark: (0.05, 0.11, 0.06)),
        .amber: adaptive(light: (1.0, 0.985, 0.95), dark: (0.14, 0.09, 0.04)),
        .violet: adaptive(light: (0.99, 0.97, 1.0), dark: (0.10, 0.06, 0.14)),
        .rose: adaptive(light: (1.0, 0.97, 0.98), dark: (0.14, 0.06, 0.08))
    ]

    static let graphiteSecondaryCardBackground: Color =
        adaptive(light: (0.92, 0.92, 0.94), dark: (0.16, 0.16, 0.18))

    var pageBackground: Color {
        Self.pageBackgrounds[self] ?? Color(.systemGroupedBackground)
    }

    var cardBackground: Color {
        Self.cardBackgrounds[self] ?? Color(.secondarySystemGroupedBackground)
    }

    var secondaryCardBackground: Color {
        switch self {
        case .ocean, .turquoise, .forest, .amber, .violet, .rose:
            accentColor.opacity(0.10)
        case .graphite:
            Self.graphiteSecondaryCardBackground
        }
    }

    var cardStroke: Color {
        accentColor.opacity(0.14)
    }

    /// Used for the progress ring and prominent buttons. A flat accent colour
    /// looks dull on large surfaces; the gradient gives the app some depth
    /// without introducing a second hue.
    var accentGradient: LinearGradient {
        LinearGradient(
            colors: [accentColor, accentColor.opacity(0.62)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Very light accent wash for chips and highlighted rows.
    var accentWash: Color {
        accentColor.opacity(0.12)
    }

    private static func adaptive(light: (CGFloat, CGFloat, CGFloat), dark: (CGFloat, CGFloat, CGFloat)) -> Color {
        Color(UIColor { traits in
            let values = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: values.0, green: values.1, blue: values.2, alpha: 1)
        })
    }
}

private struct ThemedPageBackground: ViewModifier {
    @AppStorage("gympit_app_design") private var appDesignRawValue = AppDesign.ocean.rawValue

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(AppDesign.value(for: appDesignRawValue).pageBackground.ignoresSafeArea())
    }
}

private struct ThemedCardBackground: ViewModifier {
    @AppStorage("gympit_app_design") private var appDesignRawValue = AppDesign.ocean.rawValue
    var cornerRadius: CGFloat = AppLayout.cornerRadius
    var highlighted = false

    func body(content: Content) -> some View {
        let design = AppDesign.value(for: appDesignRawValue)
        content
            .background(
                highlighted ? design.secondaryCardBackground : design.cardBackground,
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
            .systemSurfaceStroke(highlighted ? design.accentColor.opacity(0.32) : design.cardStroke, lineWidth: 1, minimum: cornerRadius)
    }
}

private extension View {
    func themedPageBackground() -> some View {
        modifier(ThemedPageBackground())
    }

    func themedCard(cornerRadius: CGFloat = AppLayout.cornerRadius, highlighted: Bool = false) -> some View {
        modifier(ThemedCardBackground(cornerRadius: cornerRadius, highlighted: highlighted))
    }

    /// Fills the view with `style`, rounded the way the platform rounds things
    /// here. On iOS 26 the corners are resolved concentrically against the
    /// surrounding container, so a surface inside a list tile picks up that
    /// tile's rounding instead of a number chosen by hand. Older systems fall
    /// back to the grouped-list radius.
    @ViewBuilder
    func systemSurface<S: ShapeStyle>(_ style: S, minimum: CGFloat = AppLayout.cornerRadius) -> some View {
        if #available(iOS 26.0, *) {
            background(style, in: .rect(corners: .concentric(minimum: .fixed(minimum))))
        } else {
            background(style, in: .rect(cornerRadius: minimum, style: .continuous))
        }
    }

    /// Outline counterpart to `systemSurface`.
    @ViewBuilder
    func systemSurfaceStroke<S: ShapeStyle>(_ style: S, lineWidth: CGFloat = 1, minimum: CGFloat = AppLayout.cornerRadius) -> some View {
        if #available(iOS 26.0, *) {
            overlay(ConcentricRectangle(corners: .concentric(minimum: .fixed(minimum))).stroke(style, lineWidth: lineWidth))
        } else {
            overlay(RoundedRectangle(cornerRadius: minimum, style: .continuous).stroke(style, lineWidth: lineWidth))
        }
    }

    @ViewBuilder
    func systemSurfaceClip(minimum: CGFloat = AppLayout.cornerRadius) -> some View {
        if #available(iOS 26.0, *) {
            clipShape(.rect(corners: .concentric(minimum: .fixed(minimum))))
        } else {
            clipShape(RoundedRectangle(cornerRadius: minimum, style: .continuous))
        }
    }

    // No drop shadow. A shadow on every card forces the whole scroll view
    // through offscreen rendering, and the training screen has a lot of them.
    func neutralCard(cornerRadius: CGFloat = AppLayout.cornerRadius) -> some View {
        systemSurface(Color(.secondarySystemGroupedBackground), minimum: cornerRadius)
            .systemSurfaceStroke(Color(.separator).opacity(0.18), lineWidth: 0.75, minimum: cornerRadius)
    }

    func standardFieldFrame(cornerRadius: CGFloat = AppLayout.compactCornerRadius) -> some View {
        systemSurface(Color(.tertiarySystemGroupedBackground), minimum: cornerRadius)
            .systemSurfaceClip(minimum: cornerRadius)
            .systemSurfaceStroke(Color(.separator).opacity(0.20), lineWidth: 0.5, minimum: cornerRadius)
    }

    func fullWidthStandardFieldFrame(cornerRadius: CGFloat = AppLayout.compactCornerRadius, alignment: Alignment = .leading) -> some View {
        frame(maxWidth: .infinity, alignment: alignment)
            .standardFieldFrame(cornerRadius: cornerRadius)
    }

    /// Small pill used for status words like "Aktiv", "Erfasst", "PR".
    func statusPill(_ color: Color, filled: Bool = false) -> some View {
        font(.caption2.weight(.bold))
            .foregroundStyle(filled ? Color.white : color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(filled ? AnyShapeStyle(color) : AnyShapeStyle(color.opacity(0.15)), in: Capsule())
    }
}

private extension Date {
    /// Date text in the language chosen in the app. Plain `formatted` uses the
    /// device locale and produced mixtures such as "1. Jan 2027 at 18:31".
    func text(language: AppLanguage, time: Date.FormatStyle.TimeStyle = .omitted) -> String {
        formatted(Date.FormatStyle(
            date: .abbreviated,
            time: time,
            locale: Locale(identifier: language.localeIdentifier)
        ))
    }

    /// "heute", "gestern", "vor 3 Tagen", and a short date after a week.
    func relativeDayText(language: AppLanguage) -> String {
        let calendar = Calendar.current
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: Date()),
            to: calendar.startOfDay(for: self)
        ).day ?? 0
        let locale = Locale(identifier: language.localeIdentifier)
        guard abs(days) < 7 else {
            return formatted(.dateTime.day().month(.abbreviated).locale(locale))
        }

        let formatter = RelativeDateTimeFormatter()
        formatter.locale = locale
        formatter.dateTimeStyle = .named
        return formatter.localizedString(from: DateComponents(day: days))
    }
}

/// Uppercase section label with tracking. The default `Section` header inside a
/// `Form` is easy to overlook; this makes the page structure readable at a
/// glance without adding another font size.
private struct GroupLabel: View {
    let title: String

    var body: some View {
        Text(title.uppercased())
            .font(.caption2.weight(.semibold))
            .tracking(0.8)
            .foregroundStyle(.secondary)
    }
}

private enum SupportOption: String, CaseIterable, Identifiable {
    case smallCoffee
    case supporter
    case bigSupport
    case project

    var id: String { productID }

    var productID: String {
        switch self {
        case .smallCoffee: "app.gympit.support.small_coffee"
        case .supporter: "app.gympit.support.supporter"
        case .bigSupport: "app.gympit.support.big_support"
        case .project: "app.gympit.support.project"
        }
    }

    var title: String {
        switch self {
        case .smallCoffee: "Kleiner Kaffee"
        case .supporter: "Unterstützer"
        case .bigSupport: "Große Unterstützung"
        case .project: "Projekt fördern"
        }
    }

    var iconName: String {
        switch self {
        case .smallCoffee: "cup.and.saucer.fill"
        case .supporter: "heart.fill"
        case .bigSupport: "sparkles"
        case .project: "star.circle.fill"
        }
    }
}

@MainActor
private final class SupportPurchaseStore: ObservableObject {
    @Published private(set) var products: [String: Product] = [:]
    @Published private(set) var isPurchasing = false
    @Published private(set) var isLoading = false
    @Published private(set) var loadError: String?

    func loadProducts() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }

        do {
            let loadedProducts = try await Product.products(for: SupportOption.allCases.map(\.productID))
            products = Dictionary(uniqueKeysWithValues: loadedProducts.map { ($0.id, $0) })
            loadError = loadedProducts.isEmpty
                ? "Unterstützung ist momentan nicht verfügbar."
                : nil
        } catch {
            products = [:]
            loadError = "Unterstützung konnte nicht geladen werden."
        }
    }

    func displayPrice(for option: SupportOption) -> String {
        products[option.productID]?.displayPrice ?? "–"
    }

    func isAvailable(_ option: SupportOption) -> Bool {
        products[option.productID] != nil
    }

    func purchase(_ option: SupportOption) async -> String {
        if products[option.productID] == nil {
            await loadProducts()
        }
        guard let product = products[option.productID] else {
            return "Dieser Kauf ist noch nicht verfügbar."
        }

        isPurchasing = true
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await transaction.finish()
                return "Danke für deine Unterstützung."
            case .userCancelled:
                return "Kauf abgebrochen."
            case .pending:
                return "Kauf wartet auf Bestätigung."
            @unknown default:
                return "Kauf konnte nicht abgeschlossen werden."
            }
        } catch {
            return "Kauf fehlgeschlagen: \(error.localizedDescription)"
        }
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreKitError.notAvailableInStorefront
        case .verified(let safe):
            return safe
        }
    }
}

struct ContentView: View {
    @AppStorage("gympit_appearance_mode") private var appearanceModeRawValue = AppearanceMode.system.rawValue
    @AppStorage("gympit_app_design") private var appDesignRawValue = AppDesign.ocean.rawValue
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue

    var body: some View {
        TabView {
            TrainingView()
                .tabItem {
                    Label(appLanguage.ui("Training"), systemImage: "figure.strengthtraining.traditional")
                }

            RoutinesView()
                .tabItem {
                    Label(appLanguage.ui("Routinen"), systemImage: "list.bullet.rectangle")
                }

            HistoryView()
                .tabItem {
                    Label(appLanguage.ui("Historie"), systemImage: "clock.arrow.circlepath")
                }

            SettingsView()
                .tabItem {
                    Label(appLanguage.ui("Einstellungen"), systemImage: "gearshape")
                }
        }
        .preferredColorScheme(AppearanceMode.value(for: appearanceModeRawValue).colorScheme)
        .tint(AppDesign.value(for: appDesignRawValue).accentColor)
        .accentColor(AppDesign.value(for: appDesignRawValue).accentColor)
        .background(AppDesign.value(for: appDesignRawValue).pageBackground.ignoresSafeArea())
        .environment(\.locale, Locale(identifier: appLanguage.localeIdentifier))
        .onAppear {
            GymPitSharedStorage.set(appLanguageRawValue, forKey: AppLanguage.storageKey)
        }
        .onChange(of: appLanguageRawValue) { _, newValue in
            GymPitSharedStorage.set(newValue, forKey: AppLanguage.storageKey)
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct TrainingView: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage("gympit_app_design") private var appDesignRawValue = AppDesign.ocean.rawValue
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage("gympit_trainer_enabled") private var isTrainerEnabled = false
    @AppStorage("gympit_apple_health_hint_dismissed") private var isAppleHealthHintDismissed = false
    @State private var completedSummarySession: WorkoutSession?
    @State private var lastPresentedSummaryID: UUID?
    @State private var isAddingExerciseDuringWorkout = false
    @State private var isAddingExerciseToPlan = false
    @State private var isAddingManualWorkout = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                Form {
                    // Every row here is a plain Form row, so the section tile
                    // the system draws is the only box on screen — the same
                    // one the "Offen" list further down sits in.
                    Section {
                        WorkoutOverviewCard()
                            .id("trainingTop")
                    }

                    if store.plan.exercises.isEmpty {
                        Section {
                            EmptyPlanView {
                                isAddingExerciseToPlan = true
                            }
                        }
                    } else if !store.plan.isWorkoutStarted {
                        // Directly below the overview: starting is what this
                        // screen is opened for.
                        Section {
                            StartTrainingPrompt()
                        }

                        if let session = store.latestCompletedSession {
                            Section {
                                TrainingSummaryCard(session: session)
                                    .listRowBackground(Color.green.opacity(0.12))
                            }
                            if store.hasPendingRoutineChanges {
                                Section {
                                    RoutineUpdatePrompt()
                                }
                            }
                        }

                    } else {
                        if let activeExercise = store.plan.activeExercise {
                            Section {
                                ActiveExerciseCard(exercise: activeExercise)
                                if isTrainerEnabled {
                                    TrainerRecommendationCard(exercise: activeExercise)
                                }
                            }
                        }

                        remainingExercises(scrollProxy: proxy)

                        Section {
                            TrainingEndButton()
                        }

                        completedExercises
                    }

                    appleHealthHintSection
                    manualWorkoutEntrySection
                }
                .contentMargins(.top, 4, for: .scrollContent)
                .listSectionSpacing(.compact)
                // Scrolling dismisses the keyboard. A keyboard toolbar created
                // an invisible, full-width strip over the third set row that
                // intercepted every tap. Avoid `.interactively` as well because
                // its scroll gesture wins after only a few points of movement.
                .scrollDismissesKeyboard(.immediately)
                // Every other screen uses this. Training only set the tinted
                // colour behind the Form without hiding the Form's own
                // background, so the system's near-black covered the tint and
                // this one page looked darker than the rest of the app.
                .themedPageBackground()
                .safeAreaInset(edge: .top, spacing: 0) {
                    StickyRestTimerInset(timerState: store.restTimerState)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
                store.tickRestTimer()
            }
            .onAppear {
                lastPresentedSummaryID = store.latestCompletedSession?.id
            }
            .onChange(of: store.latestCompletedSession?.id) { _, newID in
                guard let newID,
                      newID != lastPresentedSummaryID,
                      let session = store.latestCompletedSession else { return }
                lastPresentedSummaryID = newID
                completedSummarySession = session
            }
            .fullScreenCover(item: $completedSummarySession) { session in
                WorkoutCompletionSummaryView(session: session)
            }
            .sheet(isPresented: $isAddingExerciseDuringWorkout) {
                NavigationStack {
                    AddExerciseView(addsToCurrentWorkoutOnly: true)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button(appLanguage.ui("Fertig")) {
                                    isAddingExerciseDuringWorkout = false
                                }
                            }
                    }
                }
            }
            .sheet(isPresented: $isAddingExerciseToPlan) {
                NavigationStack {
                    AddExerciseView()
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button(appLanguage.ui("Fertig")) {
                                    isAddingExerciseToPlan = false
                                }
                            }
                        }
                }
            }
            .sheet(isPresented: $isAddingManualWorkout) {
                NavigationStack {
                    ManualWorkoutEntryView()
                }
            }
            .buttonBorderShape(.roundedRectangle(radius: AppLayout.cornerRadius))
        }
    }

    /// Names the Apple Health integration on the first screen of the app so
    /// it is not buried in the settings. Disappears once Apple Health is
    /// connected or the hint is dismissed.
    @ViewBuilder
    private var appleHealthHintSection: some View {
        if !store.plan.isWorkoutStarted,
           store.isAppleHealthAvailable,
           !store.isAppleHealthConnected,
           !isAppleHealthHintDismissed {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Label(appLanguage.ui("Apple Health"), systemImage: "heart.text.square")
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Text(appLanguage.ui("GymPit sichert jedes abgeschlossene Training als Workout in Apple Health, mit Dauer und aktiven Kalorien."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 10) {
                        Button {
                            Haptics.tap()
                            store.connectAppleHealth()
                        } label: {
                            Text(appLanguage.ui("Verbinden"))
                        }
                        .buttonStyle(.borderedProminent)

                        Button {
                            isAppleHealthHintDismissed = true
                        } label: {
                            Text(appLanguage.ui("Später"))
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    @ViewBuilder
    private var manualWorkoutEntrySection: some View {
        if !store.plan.isWorkoutStarted {
            Section {
                Button {
                    isAddingManualWorkout = true
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "calendar.badge.plus")
                            .font(.title3)
                            .foregroundStyle(currentDesign.accentColor)
                            .frame(width: 32)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(appLanguage.ui("Training nachtragen"))
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text(appLanguage.ui("Trage ein älteres Training mit Datum, Übungen und allen Sätzen ein."))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                        }

                        Spacer(minLength: 8)

                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(appLanguage.ui("Training manuell hinzufügen"))
            }
        }
    }

    private func remainingExercises(scrollProxy: ScrollViewProxy) -> some View {
        Section {
            if remainingAfterActive.isEmpty {
                InfoRow(icon: "checkmark.circle", title: appLanguage.ui("Keine weiteren Übungen"), subtitle: appLanguage.ui("Schließe die aktuelle Übung ab."))
            } else {
                ForEach(remainingAfterActive) { exercise in
                    ExerciseRow(exercise: exercise) {
                        store.start(exercise)
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            scrollProxy.scrollTo("trainingTop", anchor: .top)
                        }
                    }
                }
            }

            Button {
                Haptics.tap()
                isAddingExerciseDuringWorkout = true
            } label: {
                Label(appLanguage.ui("Übung hinzufügen"), systemImage: "plus")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
            }
            .buttonStyle(.pressable)
        } header: {
            // The exercise that is open at the top of the screen is already on
            // display, so the list below it — and its count — is about what is
            // still waiting behind it.
            GroupLabel(title: "\(appLanguage.ui("Weitere offene")) (\(remainingAfterActive.count)/\(store.plan.exercises.count))")
        }
    }

    private var remainingAfterActive: [Exercise] {
        guard let activeID = store.plan.activeExercise?.id else { return store.plan.openExercises }
        return store.plan.openExercises.filter { $0.id != activeID }
    }

    private var completedExercises: some View {
        Section {
            Button {
                Haptics.tap()
                withAnimation(AppMotion.expand) {
                    store.toggleCompletedSection()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text(appLanguage.ui("Erledigt"))
                        .font(.callout.weight(.semibold))
                    Text("\(store.plan.completedExercises.count)/\(store.plan.exercises.count)")
                        .font(.caption.weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(store.plan.isCompletedSectionExpanded ? 180 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.vertical, 8)

            if store.plan.isCompletedSectionExpanded {
                ForEach(store.plan.completedExercises) { exercise in
                    CompletedExerciseRow(exercise: exercise)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var currentDesign: AppDesign {
        AppDesign.value(for: appDesignRawValue)
    }
}

private struct SettingsView: View {
    @EnvironmentObject private var store: WorkoutStore
    @StateObject private var supportStore = SupportPurchaseStore()
    @AppStorage("gympit_appearance_mode") private var appearanceModeRawValue = AppearanceMode.system.rawValue
    @AppStorage("gympit_app_design") private var appDesignRawValue = AppDesign.ocean.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(MuscleDistributionMode.storageKey) private var muscleDistributionModeRawValue = MuscleDistributionMode.planned.rawValue
    @AppStorage(MuscleDistributionMode.showsZeroSharesKey) private var showsZeroMuscleShares = false
    @AppStorage(GymPitBridgeSettings.baseURLKey) private var bridgeBaseURL = ""
    @AppStorage(GymPitBridgeSettings.localHostKey) private var bridgeLocalHost = ""
    @AppStorage(GymPitBridgeSettings.localPortKey) private var bridgeLocalPort = HealthpitAPI.defaultPort
    @AppStorage(GymPitBridgeSettings.deviceIDKey) private var bridgeDeviceID = "GymPit"
    @State private var bodyWeight = 80.0
    @State private var minutesPerSet = 3.5
    @State private var setupMinutes = 2.0
    @State private var defaultRestSeconds = 90
    @State private var calorieOxygenFactor = 3.5
    @State private var calorieDivisor = 200.0
    @State private var bridgeHomeAssistantToken = ""
    @State private var bridgeConnectionStatus = ""
    @State private var isBridgeConnected = false
    /// Where the HealthPit integration is installed from.
    private let healthPitRepositoryURL = "https://github.com/doctorspreter/HealthPit"
    @State private var isConnectingBridge = false
    @State private var csvExportItem: CSVExportItem?
    @State private var isImportingCSV = false
    @State private var isProcessingWorkoutImport = false
    @State private var csvAlertMessage = ""
    @State private var isShowingCSVAlert = false
    @State private var supportAlertMessage = ""
    @State private var isShowingSupportAlert = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        DeviceManagementView()
                    } label: {
                        SettingsNavRow(
                            icon: "slider.horizontal.3",
                            tint: .blue,
                            title: appLanguage.ui("Geräte und Übungen"),
                            subtitle: "\(store.plan.exercises.count) \(appLanguage.ui("Übungen"))"
                        )
                    }

                    NavigationLink {
                        trainingSettingsForm
                    } label: {
                        SettingsNavRow(
                            icon: "figure.strengthtraining.traditional",
                            tint: .orange,
                            title: appLanguage.ui("Training"),
                            subtitle: appLanguage.ui("Pause, Kalorien, Körpergewicht")
                        )
                    }
                } header: {
                    GroupLabel(title: appLanguage.ui("Training und Geräte"))
                }

                Section {
                    NavigationLink {
                        appSettingsForm
                    } label: {
                        SettingsNavRow(
                            icon: "paintpalette",
                            tint: .purple,
                            title: appLanguage.ui("App"),
                            subtitle: appLanguage.ui("Design, Sprache, Einheit")
                        )
                    }

                    NavigationLink {
                        dataAndInterfacesSettingsForm
                    } label: {
                        SettingsNavRow(
                            icon: "externaldrive.connected.to.line.below",
                            tint: .teal,
                            title: appLanguage.ui("Daten / Schnittstellen"),
                            subtitle: appLanguage.ui("Home Assistant, CSV")
                        )
                    }
                } header: {
                    GroupLabel(title: appLanguage.ui("App und Daten"))
                }

                // Apple Health gets its own entry instead of hiding inside
                // "Daten / Schnittstellen": the HealthKit integration has to be
                // recognisable in the app itself, not only in the Health app.
                Section {
                    NavigationLink {
                        appleHealthSettingsForm
                    } label: {
                        SettingsNavRow(
                            icon: "heart.text.square",
                            tint: .pink,
                            title: appLanguage.ui("Apple Health"),
                            subtitle: appleHealthStatusText
                        )
                    }
                } header: {
                    GroupLabel(title: appLanguage.ui("Gesundheit"))
                }

                Section {
                    NavigationLink {
                        supportSettingsForm
                    } label: {
                        SettingsNavRow(icon: "heart.fill", tint: .pink, title: appLanguage.ui("Unterstützen"), subtitle: nil)
                    }

                    NavigationLink {
                        aboutSettingsForm
                    } label: {
                        SettingsNavRow(icon: "info.circle", tint: .gray, title: appLanguage.ui("Über"), subtitle: nil)
                    }
                } header: {
                    GroupLabel(title: appLanguage.ui("Infos"))
                }

            }
            .navigationTitle(appLanguage.ui("Einstellungen"))
            .environment(\.editMode, .constant(.inactive))
            .onAppear(perform: syncState)
            .onChange(of: bodyWeight) { _, _ in saveProfile() }
            .onChange(of: minutesPerSet) { _, _ in saveProfile() }
            .onChange(of: setupMinutes) { _, _ in saveProfile() }
            .onChange(of: defaultRestSeconds) { _, _ in saveProfile() }
            .onChange(of: calorieOxygenFactor) { _, _ in saveProfile() }
            .onChange(of: calorieDivisor) { _, _ in saveProfile() }
            .onChange(of: bridgeHomeAssistantToken) { _, newValue in
                GymPitBridgeKeychainStore.set(newValue, for: GymPitBridgeSettings.homeAssistantTokenKey)
                resetBridgeConnection()
            }
            .onChange(of: weightUnitRawValue) { _, newValue in
                GymPitSharedStorage.set(newValue, forKey: WeightUnit.storageKey)
            }
            .onChange(of: bridgeConnectionResetSignature) { _, _ in resetBridgeConnection() }
            .task {
                await supportStore.loadProducts()
            }
            .sheet(item: $csvExportItem) { item in
                CSVShareSheet(url: item.url)
            }
            .fileImporter(
                isPresented: $isImportingCSV,
                allowedContentTypes: [.json, .data]
            ) { result in
                importCSV(result)
            }
            .alert(appLanguage.ui("Daten"), isPresented: $isShowingCSVAlert) {
                Button(appLanguage.ui("OK"), role: .cancel) {}
            } message: {
                Text(csvAlertMessage)
            }
            .alert(appLanguage.ui("Unterstützen"), isPresented: $isShowingSupportAlert) {
                Button(appLanguage.ui("OK"), role: .cancel) {}
            } message: {
                Text(supportAlertMessage)
            }
            .themedPageBackground()
            .overlay {
                if isProcessingWorkoutImport {
                    ZStack {
                        Rectangle()
                            .fill(.ultraThinMaterial)
                            .ignoresSafeArea()

                        ProgressView(appLanguage.ui("Import läuft..."))
                            .padding(18)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: AppLayout.cornerRadius))
                    }
                }
            }
        }
    }

    private var appSettingsForm: some View {
        Form {
            Section(appLanguage.ui("Darstellung")) {
                Picker(appLanguage.ui("Sprache"), selection: $appLanguageRawValue) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.title).tag(language.rawValue)
                    }
                }
                .foregroundStyle(.primary)
                .tint(currentDesign.accentColor)

                Picker(appLanguage.ui("Modus"), selection: $appearanceModeRawValue) {
                    ForEach(AppearanceMode.allCases) { mode in
                        Label(appLanguage.ui(mode.rawValue), systemImage: mode.iconName)
                            .tag(mode.rawValue)
                    }
                }
                .foregroundStyle(.primary)
                .tint(currentDesign.accentColor)

                Picker(appLanguage.ui("Design"), selection: $appDesignRawValue) {
                    ForEach(AppDesign.allCases) { design in
                        DesignPickerRow(design: design)
                            .tag(design.rawValue)
                    }
                }

                DesignPreviewRow(
                    mode: AppearanceMode.value(for: appearanceModeRawValue),
                    design: AppDesign.value(for: appDesignRawValue)
                )
            }

            Section(appLanguage.ui("Einheiten")) {
                Picker(appLanguage.ui("Gewichtseinheit"), selection: $weightUnitRawValue) {
                    ForEach(WeightUnit.allCases) { unit in
                        Text(appLanguage.ui(unit.title)).tag(unit.rawValue)
                    }
                }
                .foregroundStyle(.primary)
                .tint(currentDesign.accentColor)
            }
        }
        .navigationTitle(appLanguage.ui("App"))
        .themedPageBackground()
    }

    private var bridgeConnectionResetSignature: String {
        [
            bridgeBaseURL,
            bridgeLocalHost,
            bridgeLocalPort
        ].joined(separator: "|")
    }

    private var dataAndInterfacesSettingsForm: some View {
        Form {
            Section(appLanguage.ui("Daten")) {
                Text(appLanguage.ui("Deine Trainingsdaten bleiben in der App auf deinem Gerät. Export, Import und verbundene Schnittstellen laufen nur, wenn du sie aktiv nutzt."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Button {
                    exportCSV()
                } label: {
                    Label(appLanguage.ui("Trainings und Routinen exportieren"), systemImage: "square.and.arrow.up")
                }
                .disabled(store.history.isEmpty && store.routines.isEmpty)

                Button {
                    beginWorkoutImport()
                } label: {
                    Label(appLanguage.ui("Trainings und Routinen importieren"), systemImage: "square.and.arrow.down")
                }
                .disabled(isProcessingWorkoutImport)

            }

            Section(appLanguage.ui("Apple Health")) {
                NavigationLink {
                    appleHealthSettingsForm
                } label: {
                    Label(appLanguage.ui("Apple Health"), systemImage: "heart.text.square")
                }

                Text(appLanguage.ui("Abgeschlossene Trainings gehen als Workout nach Apple Health, sobald du die Freigabe erteilst."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section(appLanguage.ui("Home Assistant")) {
                Text(appLanguage.ui("GymPit sendet direkt an Home Assistant. Dort muss die Integration HealthPit eingerichtet sein. Der Long-Lived Access Token stammt aus deinem Home-Assistant-Profil und ist die gesamte Anmeldung."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                // Only worth reading before the first connection: once
                // HealthPit answers, the integration is obviously installed.
                if !isBridgeConnected {
                    healthPitInstallationHint
                }

                TextField(appLanguage.ui("Lokale Adresse"), text: $bridgeLocalHost)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)

                TextField(appLanguage.ui("Port"), text: $bridgeLocalPort)
                    .keyboardType(.numberPad)

                TextField(appLanguage.ui("Externe Adresse (optional)"), text: $bridgeBaseURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)

                SecureField(appLanguage.ui("Long-Lived Access Token"), text: $bridgeHomeAssistantToken)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                Button {
                    connectBridge()
                } label: {
                    Label(appLanguage.ui("HealthPit verbinden"), systemImage: "link")
                }
                .disabled(
                    isConnectingBridge ||
                    requiredBridgeToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                )

                Button(role: .destructive) {
                    disconnectBridge()
                } label: {
                    Label(appLanguage.ui("Verbindung trennen"), systemImage: "link.badge.minus")
                }
                .disabled(!isBridgeConnected)

                Button {
                    store.uploadAllHistoricSessionsToBridge()
                } label: {
                    Label(appLanguage.ui("Alle Trainings zu HealthPit übertragen"), systemImage: "arrow.up.heart")
                }
                .disabled(store.history.isEmpty)

                Text(bridgeConnectionStatus)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                if !store.bridgeSyncStatus.isIdle {
                    Text(store.bridgeSyncStatus.text)
                        .font(.footnote)
                        .foregroundStyle(store.bridgeSyncStatus.isError ? Color.red : Color.secondary)
                }
            }
        }
        .navigationTitle(appLanguage.ui("Daten / Schnittstellen"))
        .themedPageBackground()
    }

    /// How HealthPit gets into Home Assistant. It is a custom integration, not
    /// something that ships with Home Assistant, so without this the address
    /// and token fields above have nothing to talk to.
    private var healthPitInstallationHint: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(appLanguage.ui("HealthPit ist eine eigene Home-Assistant-Integration. Installiere sie über HACS: Repository als benutzerdefiniertes Repository hinzufügen, HealthPit installieren, Home Assistant neu starten und HealthPit unter Geräte & Dienste einrichten."))
                .font(.footnote)
                .foregroundStyle(.secondary)

            if let url = URL(string: healthPitRepositoryURL) {
                Link(destination: url) {
                    Label(appLanguage.ui("HealthPit auf GitHub öffnen"), systemImage: "arrow.up.right.square")
                        .font(.footnote.weight(.semibold))
                }
            }

            Text(healthPitRepositoryURL)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
        .padding(.vertical, 2)
    }

    /// Apple Health has a page of its own so the HealthKit integration is
    /// named on a screen that says what GymPit writes and reads. App Review
    /// requires that to be visible inside the app.
    private var appleHealthSettingsForm: some View {
        Form {
            Section {
                Label(appLanguage.ui("Apple Health"), systemImage: "heart.text.square")
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text(appLanguage.ui("GymPit schreibt jedes abgeschlossene Krafttraining als Workout nach Apple Health: Dauer, aktive Kalorien, Trainingsname und eine Übersicht der Übungen."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Text(appLanguage.ui("GymPit liest Workouts aus Apple Health nur, um dasselbe Training nicht doppelt zu speichern."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                SettingsValueRow(title: appLanguage.ui("Status"), value: appleHealthStatusText)
            }

            Section {
                Button {
                    store.connectAppleHealth()
                } label: {
                    Label(appLanguage.ui("Apple Health verbinden"), systemImage: "heart.text.square")
                }
                .disabled(!store.isAppleHealthAvailable)

                Button {
                    store.exportAllHistoricSessionsToHealth()
                } label: {
                    if store.isHealthExportInProgress {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text(appLanguage.ui("Übertragung läuft..."))
                        }
                    } else {
                        Label(appLanguage.ui("Alle alten Workouts übertragen"), systemImage: "arrow.triangle.2.circlepath")
                    }
                }
                .disabled(!store.isAppleHealthAvailable || store.history.isEmpty || store.isHealthExportInProgress)

                if !store.healthExportStatus.isIdle {
                    Text(store.healthExportStatus.text)
                        .font(.footnote)
                        .foregroundStyle(store.healthExportStatus.isError ? Color.red : Color.secondary)
                }
            } footer: {
                Text(appLanguage.ui("Die Freigabe erteilst du in Apple Health und kannst sie dort jederzeit wieder entziehen: Health-App, Profil, Apps und Dienste, GymPit."))
            }

            if !store.isAppleHealthAvailable {
                Section {
                    Text(appLanguage.ui("Apple Health ist auf diesem Gerät nicht verfügbar."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(appLanguage.ui("Apple Health"))
        .themedPageBackground()
    }

    private var appleHealthStatusText: String {
        guard store.isAppleHealthAvailable else { return appLanguage.ui("Nicht verfügbar") }
        return store.isAppleHealthConnected
            ? appLanguage.ui("Verbunden")
            : appLanguage.ui("Nicht verbunden")
    }

    private var trainingSettingsForm: some View {
        Form {
            Section(appLanguage.ui("Kalorien")) {
                Stepper(value: $bodyWeight, in: 35...180, step: 1) {
                    SettingsValueRow(title: appLanguage.ui("Körpergewicht"), value: bodyWeight.formattedWeight(unit: weightUnit))
                }
                Stepper(value: $minutesPerSet, in: 1...8, step: 0.5) {
                    SettingsValueRow(title: appLanguage.ui("Zeit pro Satz inkl. Pause"), value: "\(minutesPerSet.formatted(.number.precision(.fractionLength(1)))) min")
                }
                Stepper(value: $setupMinutes, in: 0...8, step: 0.5) {
                    SettingsValueRow(title: appLanguage.ui("Wechselzeit pro Übung"), value: "\(setupMinutes.formatted(.number.precision(.fractionLength(1)))) min")
                }
                Stepper(value: $defaultRestSeconds, in: 30...300, step: 15) {
                    SettingsValueRow(title: appLanguage.ui("Standardpause"), value: "\(defaultRestSeconds) s")
                }
            }

            Section(appLanguage.ui("Muskelverteilung")) {
                Picker(appLanguage.ui("Anzeige"), selection: $muscleDistributionModeRawValue) {
                    ForEach(MuscleDistributionMode.allCases) { mode in
                        Text(appLanguage.ui(mode.title)).tag(mode.rawValue)
                    }
                }
                .pickerStyle(.segmented)

                Text(appLanguage.ui(muscleDistributionMode.explanation))
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Toggle(appLanguage.ui("Muskelgruppen mit 0 % anzeigen"), isOn: $showsZeroMuscleShares)
                    .tint(currentDesign.accentColor)

                Text(appLanguage.ui("Ohne diesen Schalter bleiben Gruppen ohne Anteil ausgeblendet."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section(appLanguage.ui("Kalorienformel")) {
                Text(appLanguage.ui("Kalorien = MET x Sauerstofffaktor x Körpergewicht / Divisor x Minuten"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                Stepper(value: $calorieOxygenFactor, in: 1...8, step: 0.1) {
                    SettingsValueRow(title: appLanguage.ui("Sauerstofffaktor"), value: calorieOxygenFactor.formatted(.number.precision(.fractionLength(1))))
                }
                Stepper(value: $calorieDivisor, in: 100...400, step: 5) {
                    SettingsValueRow(title: appLanguage.ui("Divisor"), value: calorieDivisor.formatted(.number.precision(.fractionLength(0))))
                }

                Text(appLanguage.ui("MET kommt aus der jeweiligen Übung. Minuten entstehen aus erfassten Sätzen, Zeit pro Satz und Wechselzeit."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(appLanguage.ui("Training"))
        .themedPageBackground()
    }

    private var supportSettingsForm: some View {
        Form {
            Section(appLanguage.ui("Unterstützen")) {
                Text(appLanguage.ui("Die App ist kostenlos und soll es bleiben. Ein freiwilliger Beitrag unterstützt die Weiterentwicklung und hilft, laufende Kosten wie Testgeräte und den Apple Developer Account zu decken. Vielen Dank für deine Unterstützung."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                ForEach(SupportOption.allCases) { option in
                    Button {
                        Task {
                            supportAlertMessage = appLanguage.ui(await supportStore.purchase(option))
                            isShowingSupportAlert = true
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Label(appLanguage.ui(option.title), systemImage: option.iconName)
                            Spacer()
                            Text(supportStore.displayPrice(for: option))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .disabled(supportStore.isPurchasing || !supportStore.isAvailable(option))
                }

                if supportStore.isLoading {
                    HStack {
                        ProgressView()
                        Text(appLanguage.ui("Unterstützung wird geladen..."))
                            .foregroundStyle(.secondary)
                    }
                } else if let loadError = supportStore.loadError {
                    Text(appLanguage.ui(loadError))
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    Button(appLanguage.ui("Erneut laden")) {
                        Task {
                            await supportStore.loadProducts()
                        }
                    }
                }
            }
        }
        .navigationTitle(appLanguage.ui("Unterstützen"))
        .themedPageBackground()
    }

    private var aboutSettingsForm: some View {
        Form {
            Section(appLanguage.ui("Über")) {
                Text(appLanguage.ui("GymPit hilft dir, Trainings, Übungen, Sätze, Pausen und Fortschritt festzuhalten."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section(appLanguage.ui("Datenschutz und Kosten")) {
                Text(appLanguage.ui("Die App ist kostenlos. Sie speichert keine Daten auf einem fremden Server und braucht kein Konto. Deine Trainingsdaten bleiben lokal auf deinem Gerät, außer du exportierst sie oder verbindest freiwillig Apple Health beziehungsweise HealthPit."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(appLanguage.ui("Über"))
        .themedPageBackground()
    }

    private func syncState() {
        bodyWeight = store.plan.profile.bodyWeightKilograms
        minutesPerSet = store.plan.profile.minutesPerSet
        setupMinutes = store.plan.profile.setupMinutesPerExercise
        defaultRestSeconds = store.plan.profile.defaultRestSeconds
        calorieOxygenFactor = store.plan.profile.calorieOxygenFactor
        calorieDivisor = store.plan.profile.calorieDivisor
        if bridgeDeviceID.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || bridgeDeviceID == "GymPitApp" {
                bridgeDeviceID = "GymPit"
        }
        bridgeHomeAssistantToken = GymPitBridgeKeychainStore.string(for: GymPitBridgeSettings.homeAssistantTokenKey)
        refreshBridgeConnectionStatus()
    }

    /// The token used to establish the connection.
    private var requiredBridgeToken: String { bridgeHomeAssistantToken }

    private func connectBridge() {
        isConnectingBridge = true
        bridgeConnectionStatus = appLanguage.ui("HealthPit verbindet...")
        Task {
            do {
                _ = try await GymPitBridgeSyncService.shared.connect()
                await MainActor.run {
                    isConnectingBridge = false
                    isBridgeConnected = true
                    bridgeConnectionStatus = appLanguage.ui("HealthPit ist verbunden")
                    store.synchronizeBridgeEntitiesIfConnected()
                }
            } catch {
                await MainActor.run {
                    isConnectingBridge = false
                    refreshBridgeConnectionStatus()
                    bridgeConnectionStatus = "\(appLanguage.ui("HealthPit Verbindung Fehler")): \(error.localizedDescription)"
                }
            }
        }
    }

    /// User initiated: the token is the credential, so remove it on disconnect.
    private func disconnectBridge() {
        GymPitBridgeSyncService.shared.disconnect()
        bridgeHomeAssistantToken = ""
        refreshBridgeConnectionStatus()
    }

    /// Re-evaluate only the display state when the address or token changes.
    ///
    /// Do not disconnect here: the token *is* the credential, and doing so while
    /// typing would erase the token after every key press.
    private func resetBridgeConnection() {
        refreshBridgeConnectionStatus()
    }

    private func refreshBridgeConnectionStatus() {
        let service = GymPitBridgeSyncService.shared
        isBridgeConnected = service.hasSession
        // A long-lived token does not expire, so there is no remaining lifetime.
        if service.hasSession {
            bridgeConnectionStatus = appLanguage.ui("HealthPit ist verbunden")
        } else {
            bridgeConnectionStatus = appLanguage.ui("HealthPit ist nicht verbunden")
        }
    }

    private func saveProfile() {
        store.updateProfile(
            UserProfile(
                bodyWeightKilograms: bodyWeight,
                minutesPerSet: minutesPerSet,
                setupMinutesPerExercise: setupMinutes,
                defaultRestSeconds: defaultRestSeconds,
                calorieOxygenFactor: calorieOxygenFactor,
                calorieDivisor: calorieDivisor
            )
        )
    }

    private func importCSV(_ result: Result<URL, Error>) {
        Task {
            await processWorkoutImport(result)
        }
    }

    @MainActor
    private func processWorkoutImport(_ result: Result<URL, Error>) async {
        isProcessingWorkoutImport = true
        defer { isProcessingWorkoutImport = false }

        do {
            let url = try result.get()
            let data = try await Self.importData(from: url)
            let archive = try await Self.gymPitArchive(from: data)
            let summary = store.importDataArchive(archive)
            showCSVAlert(
                "\(summary.sessions.imported) Trainings und \(summary.routinesImported) Routinen importiert; "
                + "\(summary.sessions.skipped) Trainings und \(summary.routinesSkipped) Routinen übersprungen."
            )
        } catch {
            showCSVAlert("Import fehlgeschlagen: \(error.localizedDescription)")
        }
    }

    private func beginWorkoutImport() {
        DispatchQueue.main.async {
            isImportingCSV = true
        }
    }

    private static func importData(from url: URL) async throws -> Data {
        try await Task.detached(priority: .userInitiated) {
            let didStartAccessing = url.startAccessingSecurityScopedResource()
            defer {
                if didStartAccessing {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            return try Data(contentsOf: url)
        }.value
    }

    private static func gymPitArchive(from data: Data) async throws -> WorkoutDataArchive {
        try await Task.detached(priority: .userInitiated) {
            try WorkoutDataArchiveCodec.importArchive(from: data)
        }.value
    }

    private func exportCSV() {
        do {
            let fileName = "gympit-daten-\(Self.csvFileDateFormatter.string(from: Date())).json"
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
            try store.exportDataArchive().write(to: url, options: .atomic)
            csvExportItem = CSVExportItem(url: url)
        } catch {
            showCSVAlert("Export fehlgeschlagen: \(error.localizedDescription)")
        }
    }

    private func showCSVAlert(_ message: String) {
        csvAlertMessage = message
        isShowingCSVAlert = true
    }

    private static let csvFileDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd-HHmm"
        return formatter
    }()

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }

    private var muscleDistributionMode: MuscleDistributionMode {
        MuscleDistributionMode.value(for: muscleDistributionModeRawValue)
    }

    private var currentDesign: AppDesign {
        AppDesign.value(for: appDesignRawValue)
    }
}

private struct CSVExportItem: Identifiable {
    let id = UUID()
    let url: URL
}

private struct CSVShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
    }
}

private struct DesignPickerRow: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let design: AppDesign

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(design.accentColor)
                .frame(width: 14, height: 14)
            Text(appLanguage.ui(design.rawValue))
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct DesignPreviewRow: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let mode: AppearanceMode
    let design: AppDesign

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: mode.iconName)
                .foregroundStyle(design.accentColor)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(appLanguage.ui(mode.rawValue)) · \(appLanguage.ui(design.rawValue))")
                    .font(.subheadline.weight(.semibold))
                Text(appLanguage.ui("Wird sofort auf die App angewendet."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: AppLayout.cornerRadius, style: .continuous)
                    .fill(design.accentColor)
                    .frame(width: 20, height: 20)
                RoundedRectangle(cornerRadius: AppLayout.cornerRadius, style: .continuous)
                    .fill(design.pageBackground)
                    .systemSurfaceStroke(design.cardStroke, lineWidth: 1, minimum: AppLayout.cornerRadius)
                    .frame(width: 20, height: 20)
                RoundedRectangle(cornerRadius: AppLayout.cornerRadius, style: .continuous)
                    .fill(design.cardBackground)
                    .frame(width: 20, height: 20)
            }
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private enum RoutineRoute: Hashable, Identifiable {
    case detail(UUID)
    case edit(UUID)

    var id: String {
        switch self {
        case .detail(let id): "detail-\(id.uuidString)"
        case .edit(let id): "edit-\(id.uuidString)"
        }
    }
}

private struct RoutinesView: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage("gympit_app_design") private var appDesignRawValue = AppDesign.ocean.rawValue
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    @State private var route: RoutineRoute?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(store.routines) { routine in
                        HStack(spacing: 6) {
                            Button {
                                Haptics.tap()
                                withAnimation(AppMotion.tap) { store.selectRoutine(routine) }
                            } label: {
                                RoutineListRow(routine: routine)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.pressable)

                            // Both actions used to be identically sized filled
                            // circles, so it was guesswork which one edits.
                            RoutineIconButton(icon: "list.bullet", isProminent: false) {
                                route = .detail(routine.id)
                            }
                            .accessibilityLabel("\(routine.name) \(appLanguage.ui("Anzeigen"))")

                            RoutineIconButton(icon: "pencil", isProminent: true) {
                                route = .edit(routine.id)
                            }
                            .accessibilityLabel("\(routine.name) \(appLanguage.ui("Bearbeiten"))")
                        }
                        .padding(.vertical, 2)
                    }
                    .onDelete(perform: store.deleteRoutine)
                } header: {
                    GroupLabel(title: appLanguage.ui("Routinen"))
                }

                Section {
                    Button {
                        Haptics.tap()
                        store.createEmptyRoutine()
                        route = .edit(store.plan.id)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "plus")
                                .font(.footnote.weight(.bold))
                            Text(appLanguage.ui("Neue Routine erstellen"))
                                .font(.subheadline.weight(.semibold))
                        }
                        .foregroundStyle(Color.accentColor)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.pressable)
                }

                Section {
                    StatTileRow {
                        MiniStatTile(title: appLanguage.ui("Übungen"), value: "\(store.plan.exercises.count)", icon: "list.bullet")
                        MiniStatTile(title: appLanguage.ui("Volumen"), value: store.plan.totalVolume.formattedWeight(unit: weightUnit), icon: "scalemass")
                        MiniStatTile(title: appLanguage.ui("Kalorien"), value: "\(store.plan.estimatedCalories)", icon: "flame")
                    }
                    .padding(.vertical, 4)
                } header: {
                    GroupLabel(title: "\(appLanguage.ui("Aktive Routine")) · \(store.plan.name)")
                }
            }
            .navigationTitle(appLanguage.ui("Routinen"))
            .navigationDestination(item: $route) { route in
                switch route {
                case .detail(let routineID):
                    if let routine = store.routines.first(where: { $0.id == routineID }) {
                        RoutineDetailView(routine: routine)
                    }
                case .edit(let routineID):
                    if let routine = store.routines.first(where: { $0.id == routineID }) {
                        RoutineEditorView(routine: routine)
                    }
                }
            }
            .themedPageBackground()
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var currentDesign: AppDesign {
        AppDesign.value(for: appDesignRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct RoutineIconButton: View {
    let icon: String
    let isProminent: Bool
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(isProminent ? Color.white : Color.secondary)
                .frame(width: 36, height: 36)
                .background(
                    RoundedRectangle(cornerRadius: AppLayout.tightCornerRadius, style: .continuous)
                        .fill(isProminent ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(Color.primary.opacity(0.07)))
                )
        }
        .buttonStyle(.pressable)
    }
}

private struct RoutineDetailView: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let routine: WorkoutPlan

    private var currentRoutine: WorkoutPlan {
        store.routines.first(where: { $0.id == routine.id }) ?? routine
    }

    var body: some View {
        List {
            Section {
                StatTile(title: appLanguage.ui("Übungen"), value: "\(currentRoutine.exercises.count)", icon: "list.bullet")
                StatTile(title: appLanguage.ui("Sätze"), value: "\(currentRoutine.exercises.reduce(0) { $0 + $1.sets.count })", icon: "checklist")
                StatTile(title: appLanguage.ui("Kalorien"), value: "\(currentRoutine.estimatedCalories)", icon: "flame")

                if currentRoutine.id != store.plan.id {
                    Button {
                        store.selectRoutine(currentRoutine)
                    } label: {
                        Label(appLanguage.ui("Als aktive Routine verwenden"), systemImage: "checkmark.circle")
                    }
                }
            }

            Section(appLanguage.ui("Übungen")) {
                if currentRoutine.exercises.isEmpty {
                    Text(appLanguage.ui("Keine Übungen in dieser Routine."))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(Array(currentRoutine.exercises.enumerated()), id: \.element.id) { index, exercise in
                        NavigationLink {
                            ExerciseRecordsView(exercise: exercise)
                        } label: {
                            HStack(spacing: 12) {
                                Text("\(index + 1)")
                                    .font(.caption.weight(.semibold))
                                    .frame(width: 26, height: 26)
                                    .background(Color(.secondarySystemGroupedBackground), in: Circle())

                                PlanExerciseSettingsRow(exercise: exercise)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(currentRoutine.name)
        .navigationBarTitleDisplayMode(.inline)
        .themedPageBackground()
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct RoutineListRow: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let routine: WorkoutPlan

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: AppLayout.tightCornerRadius, style: .continuous)
                    .fill(isActive ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.06))
                Image(systemName: isDefault ? "star.fill" : "list.bullet.rectangle")
                    .font(.footnote)
                    .foregroundStyle(isDefault ? .yellow : (isActive ? Color.accentColor : .secondary))
            }
            .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(routine.name)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if isActive {
                        Text(appLanguage.ui("Aktiv"))
                            .statusPill(Color.accentColor)
                    }
                }
                Text("\(routine.exercises.count) \(appLanguage.ui("Übungen"))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 4)
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var isActive: Bool {
        routine.id == store.plan.id
    }

    private var isDefault: Bool {
        routine.id == store.defaultRoutineID
    }
}

private struct RoutineEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let routine: WorkoutPlan
    @State private var planName = ""
    @State private var isAddingExercise = false
    @State private var goalMode: WorkoutCompletionGoalMode = .allExercises
    @State private var goalValue: Double = 0

    var body: some View {
        List {
            Section(appLanguage.ui("Routine")) {
                TextField(appLanguage.ui("Name"), text: $planName)
                    .onSubmit(savePlanName)

                Button {
                    store.setDefaultRoutine(store.plan)
                } label: {
                    Label(store.plan.id == store.defaultRoutineID ? appLanguage.ui("Standardroutine") : appLanguage.ui("Als Standard favorisieren"), systemImage: store.plan.id == store.defaultRoutineID ? "star.fill" : "star")
                }
            }

            Section(appLanguage.ui("Ziel")) {
                Picker(appLanguage.ui("100 % bei"), selection: $goalMode) {
                    ForEach(WorkoutCompletionGoalMode.allCases) { mode in
                        Text(appLanguage.ui(mode.rawValue)).tag(mode)
                    }
                }

                if goalMode != .allExercises {
                    Stepper(value: $goalValue, in: goalRange, step: goalStep) {
                        SettingsValueRow(title: goalValueTitle, value: goalValueText)
                    }
                } else {
                    Text(appLanguage.ui("100 % wird erreicht, wenn alle Übungen erledigt sind."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Section(appLanguage.ui("Übungen")) {
                Button {
                    isAddingExercise = true
                } label: {
                    Label(appLanguage.ui("Übung hinzufügen"), systemImage: "plus.circle.fill")
                }

                if store.plan.exercises.isEmpty {
                    Text(appLanguage.ui("Noch keine Übungen in dieser Routine."))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(store.plan.exercises) { exercise in
                        NavigationLink {
                            ExercisePlanEditor(exercise: exercise)
                        } label: {
                            PlanExerciseSettingsRow(exercise: exercise)
                        }
                    }
                    .onDelete { indexSet in
                        indexSet.map { store.plan.exercises[$0] }.forEach(store.removeExercise)
                    }
                    .onMove(perform: store.moveExercise)
                }
            }
        }
        .navigationTitle(appLanguage.ui("Bearbeiten"))
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(isPresented: $isAddingExercise) {
            AddExerciseView()
        }
        .onAppear {
            store.selectRoutine(routine)
            planName = store.plan.name
            goalMode = store.plan.completionGoal.mode
            goalValue = defaultGoalValue(for: goalMode, stored: store.plan.completionGoal.value)
        }
        .onChange(of: goalMode) { _, newMode in
            goalValue = defaultGoalValue(for: newMode, stored: goalValue)
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                EditButton()
            }

            ToolbarItem(placement: .confirmationAction) {
                Button(appLanguage.ui("Sichern")) {
                    savePlanName()
                    saveGoal()
                    dismiss()
                }
            }
        }
        .themedPageBackground()
    }

    private func savePlanName() {
        store.renamePlan(planName)
        planName = store.plan.name
    }

    private func saveGoal() {
        store.updateCompletionGoal(WorkoutCompletionGoal(mode: goalMode, value: goalValue))
        goalValue = store.plan.completionGoal.value
    }

    private var goalRange: ClosedRange<Double> {
        switch goalMode {
        case .allExercises:
            0...0
        case .exerciseCount:
            1...Double(max(1, store.plan.exercises.count))
        case .totalVolume:
            100...50000
        case .durationMinutes:
            5...240
        case .setCount:
            1...Double(max(1, store.plan.exercises.reduce(0) { $0 + $1.sets.count }))
        }
    }

    private var goalStep: Double {
        switch goalMode {
        case .allExercises, .exerciseCount, .durationMinutes, .setCount:
            1
        case .totalVolume:
            100
        }
    }

    private var goalValueText: String {
        switch goalMode {
        case .allExercises:
            "Alle"
        case .exerciseCount:
            "\(Int(goalValue.rounded())) Übungen"
        case .totalVolume:
            goalValue.formattedWeight(unit: weightUnit)
        case .durationMinutes:
            "\(Int(goalValue.rounded())) min"
        case .setCount:
            "\(Int(goalValue.rounded())) Sätze"
        }
    }

    private var goalValueTitle: String {
        switch goalMode {
        case .exerciseCount:
            "Verfügbare Übungen für 100 %"
        case .totalVolume:
            "Gesamtvolumen für 100 %"
        case .durationMinutes:
            "Trainingszeit für 100 %"
        case .setCount:
            "Satzanzahl für 100 %"
        case .allExercises:
            "Zielwert"
        }
    }

    private func defaultGoalValue(for mode: WorkoutCompletionGoalMode, stored: Double) -> Double {
        if mode == .allExercises {
            return 0
        }
        let range = goalRange(for: mode)
        if stored > 0 {
            return min(max(stored, range.lowerBound), range.upperBound)
        }
        switch mode {
        case .allExercises:
            return 0
        case .exerciseCount:
            return Double(max(1, store.plan.exercises.count))
        case .totalVolume:
            return 5000
        case .durationMinutes:
            return 60
        case .setCount:
            return Double(max(1, store.plan.exercises.reduce(0) { $0 + $1.sets.count }))
        }
    }

    private func goalRange(for mode: WorkoutCompletionGoalMode) -> ClosedRange<Double> {
        switch mode {
        case .allExercises:
            0...0
        case .exerciseCount:
            1...Double(max(1, store.plan.exercises.count))
        case .totalVolume:
            100...50000
        case .durationMinutes:
            5...240
        case .setCount:
            1...Double(max(1, store.plan.exercises.reduce(0) { $0 + $1.sets.count }))
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct HistoryView: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage("gympit_app_design") private var appDesignRawValue = AppDesign.ocean.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    @State private var isAddingManualWorkout = false
    @State private var mode: HistoryMode = .overview
    @State private var selectedRoutineID: UUID?
    @State private var selectedExerciseRoute: HistoryExerciseRoute?

    var body: some View {
        let design = AppDesign.value(for: appDesignRawValue)

        NavigationStack {
            List {
                Section {
                    Picker(appLanguage.ui("Ansicht"), selection: $mode) {
                        ForEach(HistoryMode.allCases) { mode in
                            Text(appLanguage.ui(mode.rawValue)).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    // No tile around the control: it already has its own shape.
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                if mode == .overview, !store.history.isEmpty {
                    Section {
                        HistoryOverview(
                            totals: store.sessionTotals,
                            language: appLanguage,
                            unit: WeightUnit.value(for: weightUnitRawValue)
                        )
                        .equatable()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                } else if mode == .graphs {
                    HistoryGraphsSection(
                        selectedRoutineID: $selectedRoutineID,
                        selectedExerciseRoute: $selectedExerciseRoute
                    )
                } else {
                    if store.history.isEmpty {
                        Section {
                            VStack(alignment: .leading, spacing: 8) {
                                Label(appLanguage.ui("Noch keine abgeschlossenen Trainings"), systemImage: "clock")
                                    .font(.headline)
                                Text(appLanguage.ui("Sobald du alle Übungen abgeschlossen hast, landet das Training hier mit Volumen, Kalorien und Sätzen."))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 8)
                        }
                    } else {
                        Section {
                            ForEach(store.history) { session in
                                NavigationLink {
                                    SessionDetailView(session: session)
                                } label: {
                                    SessionRow(session: session)
                                }
                            }
                            .onDelete(perform: store.deleteHistory)
                        } header: {
                            GroupLabel(title: appLanguage.ui("Trainings"))
                        }
                    }
                }
            }
            .listSectionSpacing(.compact)
            .navigationTitle(appLanguage.ui("Historie"))
            .navigationDestination(item: $selectedExerciseRoute) { route in
                if let exercise = exercise(for: route.id) {
                    ExerciseRecordsView(exercise: exercise)
                }
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    if mode == .trainings {
                        Button {
                            isAddingManualWorkout = true
                        } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel(appLanguage.ui("Training manuell hinzufügen"))
                    }
                }
            }
            .sheet(isPresented: $isAddingManualWorkout) {
                NavigationStack {
                    ManualWorkoutEntryView()
                }
            }
            .tint(design.accentColor)
            .themedPageBackground()
            .onAppear(perform: ensureSelectedRoutine)
            .onChange(of: store.routines) { _, _ in
                ensureSelectedRoutine()
            }
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private func exercise(for id: UUID) -> Exercise? {
        let selected = store.routines.first { $0.id == selectedRoutineID }
        return selected?.exercises.first { $0.id == id }
            ?? store.routines.flatMap(\.exercises).first { $0.id == id }
            ?? store.plan.exercises.first { $0.id == id }
    }

    private func ensureSelectedRoutine() {
        guard selectedRoutineID == nil || !store.routines.contains(where: { $0.id == selectedRoutineID }) else { return }
        selectedRoutineID = store.routines.first(where: { $0.id == store.defaultRoutineID })?.id ?? store.routines.first?.id ?? store.plan.id
    }
}

private enum HistoryMode: String, CaseIterable, Identifiable {
    case overview = "Übersicht"
    case graphs = "Diagramme"
    case trainings = "Trainings"

    var id: String { rawValue }
}

/// What the overview adds up. The raw values are translation keys.
private enum OverviewMetric: String, CaseIterable, Identifiable {
    case workouts = "Trainings"
    case time = "Zeit"
    case volume = "Volumen"
    case calories = "Kalorien"
    case sets = "Sätze"
    case repetitions = "Wiederholungen"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .workouts: "figure.strengthtraining.traditional"
        case .time: "timer"
        case .volume: "scalemass"
        case .calories: "flame.fill"
        case .sets: "checklist"
        case .repetitions: "repeat"
        }
    }

    /// Weights are returned in the unit the user has chosen.
    func value(for totals: SessionTotals, unit: WeightUnit) -> Double {
        switch self {
        case .workouts: 1
        case .time: totals.minutes
        case .volume: unit.displayValue(fromKilograms: totals.volumeKilograms)
        case .calories: Double(totals.calories)
        case .sets: Double(totals.sets)
        case .repetitions: Double(totals.repetitions)
        }
    }

    /// Divisor and unit that keep a number of this size short: 265,3 t instead
    /// of 265.300 kg, hours instead of minutes.
    func scale(for value: Double, unit: WeightUnit) -> (divisor: Double, symbol: String) {
        switch self {
        case .time: value >= 120 ? (60, "h") : (1, "min")
        case .volume: unit == .kilograms && value >= 10_000 ? (1000, "t") : (1, unit.symbol)
        case .calories: (1, "kcal")
        case .workouts, .sets, .repetitions: (1, "")
        }
    }

    func text(_ value: Double, unit: WeightUnit, language: AppLanguage) -> String {
        let scale = scale(for: value, unit: unit)
        return Self.text(value / scale.divisor, symbol: scale.symbol, language: language)
    }

    static func text(_ value: Double, symbol: String, language: AppLanguage) -> String {
        let number = value.formatted(
            .number
                .precision(.fractionLength(0...(value < 1000 ? 1 : 0)))
                .locale(Locale(identifier: language.localeIdentifier))
        )
        return symbol.isEmpty ? number : "\(number) \(symbol)"
    }
}

private enum OverviewRange: String, CaseIterable, Identifiable {
    case month = "30 Tage"
    case quarter = "90 Tage"
    case year = "1 Jahr"
    case all = "Alle"

    var id: String { rawValue }

    var days: Int? {
        switch self {
        case .month: 30
        case .quarter: 90
        case .year: 365
        case .all: nil
        }
    }
}

/// The figures of all workouts together, independent of single exercises. The
/// tiles show the sums of the period and choose what the chart draws.
private struct HistoryOverview: View, Equatable {
    let totals: [SessionTotals]
    let language: AppLanguage
    let unit: WeightUnit

    @State private var range: OverviewRange = .quarter
    @State private var metric: OverviewMetric = .volume
    /// Start of the tapped bar.
    @State private var selectedBarID: Date?

    private struct Bar: Identifiable {
        let interval: DateInterval
        var value: Double
        var id: Date { interval.start }
    }

    /// Lets SwiftUI skip this view while sets are logged on the training tab.
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.language == rhs.language && lhs.unit == rhs.unit && lhs.totals == rhs.totals
    }

    var body: some View {
        let now = Date()
        let visible = totals(in: range, endingAt: now)

        VStack(spacing: 12) {
            Picker(language.ui("Zeitraum"), selection: $range) {
                ForEach(OverviewRange.allCases) { range in
                    Text(language.ui(range.rawValue)).tag(range)
                }
            }
            .pickerStyle(.segmented)
            // The list rounds the corners of this row and would cut into the
            // control if it sat right at the top.
            .padding(.top, 10)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 0), spacing: 10), count: 3), spacing: 10) {
                ForEach(OverviewMetric.allCases) { metric in
                    tile(for: metric, sum: sum(of: metric, in: visible))
                }
            }

            chartCard(visible: visible, now: now)
        }
        .onChange(of: range) { _, _ in selectedBarID = nil }
        .onChange(of: metric) { _, _ in selectedBarID = nil }
    }

    private func tile(for metric: OverviewMetric, sum: Double) -> some View {
        let isSelected = metric == self.metric

        return Button {
            Haptics.tap()
            self.metric = metric
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: metric.iconName)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tint)
                    .frame(height: 15)
                // The caption already says calories, the number alone fits.
                Text(metric == .calories
                    ? OverviewMetric.text(sum, symbol: "", language: language)
                    : metric.text(sum, unit: unit, language: language))
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(language.ui(metric.rawValue))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(12)
            // Full row height, so a shrunken number does not shrink its tile.
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(.tint, lineWidth: 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func chartCard(visible: [SessionTotals], now: Date) -> some View {
        let component = barComponent(visible: visible)
        let bars = bars(from: visible, component: component)
        let selectedBar = bars.first { $0.id == selectedBarID }

        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("\(language.ui(metric.rawValue)) \(language.ui(perText(component)))")
                    .font(.headline)

                // The selected bar is named here instead of in a label on top
                // of the chart, where it was cut off near the edges.
                if let selectedBar {
                    Text("\(periodText(selectedBar.interval, component: component)): \(metric.text(selectedBar.value, unit: unit, language: language))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.tint)
                } else {
                    Text(averageText(visible: visible, now: now))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .monospacedDigit()

            if visible.isEmpty {
                Text(language.ui("Keine Trainings in diesem Zeitraum."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 200)
            } else {
                chart(bars: bars, selectedBar: selectedBar, component: component, now: now)
                    .frame(height: 200)
            }

            if let change = changeText(visible: visible, now: now) {
                HStack(spacing: 6) {
                    Image(systemName: change.icon)
                        .accessibilityHidden(true)
                    Text(change.text)
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func chart(bars: [Bar], selectedBar: Bar?, component: Calendar.Component, now: Date) -> some View {
        let scale = metric.scale(for: bars.map(\.value).max() ?? 0, unit: unit)
        let locale = Locale(identifier: language.localeIdentifier)
        let domainStart = range.days.map { interval(containing: now.addingTimeInterval(-Double($0) * 86_400), component: component).start }
            ?? bars.first?.interval.start ?? now
        let domainEnd = interval(containing: now, component: component).end

        return Chart(bars) { bar in
            BarMark(
                x: .value(language.ui("Datum"), bar.interval.start, unit: component),
                y: .value(language.ui(metric.rawValue), bar.value / scale.divisor)
            )
            .cornerRadius(4)
            .foregroundStyle(.tint)
            .opacity(selectedBar == nil || selectedBar?.id == bar.id ? 1 : 0.35)
        }
        .chartXScale(domain: domainStart...max(domainEnd, domainStart.addingTimeInterval(86_400)))
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine()
                if component == .year {
                    AxisValueLabel(format: .dateTime.year().locale(locale))
                } else if component == .month {
                    AxisValueLabel(format: .dateTime.month(.abbreviated).year(.twoDigits).locale(locale))
                } else {
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated).locale(locale))
                }
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let number = value.as(Double.self) {
                        Text(OverviewMetric.text(number, symbol: scale.symbol, language: language))
                    }
                }
            }
        }
        // `chartXSelection` forgets a short tap as soon as the finger lifts.
        // The closest bar counts, because the bars of single days are narrow.
        .chartOverlay { proxy in
            GeometryReader { geometry in
                Rectangle()
                    .fill(.clear)
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        guard let plotFrame = proxy.plotFrame,
                              let date: Date = proxy.value(atX: location.x - geometry[plotFrame].minX) else { return }
                        func distance(_ bar: Bar) -> TimeInterval {
                            abs(bar.interval.start.addingTimeInterval(bar.interval.duration / 2).timeIntervalSince(date))
                        }
                        let tapped = bars.min { distance($0) < distance($1) }
                        Haptics.tap()
                        selectedBarID = tapped?.id == selectedBarID ? nil : tapped?.id
                    }
            }
        }
    }

    // MARK: Figures

    private func totals(in range: OverviewRange, endingAt end: Date) -> [SessionTotals] {
        guard let days = range.days else { return totals }
        let start = end.addingTimeInterval(-Double(days) * 86_400)
        return totals.filter { $0.date > start && $0.date <= end }
    }

    private func sum(of metric: OverviewMetric, in totals: [SessionTotals]) -> Double {
        totals.reduce(0) { $0 + metric.value(for: $1, unit: unit) }
    }

    /// Bars per day, week, month or year, so there are never too many of them.
    private func barComponent(visible: [SessionTotals]) -> Calendar.Component {
        switch range {
        case .month: return metric == .workouts ? .weekOfYear : .day
        case .quarter: return .weekOfYear
        case .year: return .month
        case .all:
            guard let first = visible.first?.date, let last = visible.last?.date else { return .month }
            let days = last.timeIntervalSince(first) / 86_400
            return days <= 120 ? .weekOfYear : (days <= 1100 ? .month : .year)
        }
    }

    private func interval(containing date: Date, component: Calendar.Component) -> DateInterval {
        Calendar.current.dateInterval(of: component, for: date) ?? DateInterval(start: date, duration: 86_400)
    }

    /// The totals are sorted by date, so workouts of one bar follow each other.
    private func bars(from totals: [SessionTotals], component: Calendar.Component) -> [Bar] {
        var bars: [Bar] = []
        for entry in totals {
            let value = metric.value(for: entry, unit: unit)
            if let last = bars.last, entry.date < last.interval.end {
                bars[bars.count - 1].value += value
            } else {
                bars.append(Bar(interval: interval(containing: entry.date, component: component), value: value))
            }
        }
        return bars
    }

    private func averageText(visible: [SessionTotals], now: Date) -> String {
        // Imported workouts can lack a duration or calories. Counting them as
        // 0 would pull the average down.
        let values = visible.map { metric.value(for: $0, unit: unit) }.filter { $0 > 0 }
        guard !values.isEmpty, let first = totals.first?.date else { return language.ui("Noch keine Daten") }

        if metric == .workouts {
            let daysSinceFirst = now.timeIntervalSince(first) / 86_400
            let weeks = max(1, min(Double(range.days ?? .max), daysSinceFirst) / 7)
            return "Ø \(OverviewMetric.text(Double(values.count) / weeks, symbol: "", language: language)) \(language.ui("pro Woche"))"
        }

        let average = (values.reduce(0, +) / Double(values.count)).rounded()
        return "Ø \(metric.text(average, unit: unit, language: language)) \(language.ui("pro Training"))"
    }

    /// Compared with the period of the same length before. Only when the
    /// history covers that period completely; otherwise every start looks like
    /// a huge improvement.
    private func changeText(visible: [SessionTotals], now: Date) -> (text: String, icon: String)? {
        guard let days = range.days, let first = totals.first?.date else { return nil }
        let start = now.addingTimeInterval(-Double(days) * 86_400)
        let previousStart = start.addingTimeInterval(-Double(days) * 86_400)
        guard first <= previousStart else { return nil }

        let previous = sum(of: metric, in: totals.filter { $0.date > previousStart && $0.date <= start })
        guard previous > 0 else { return nil }

        let percent = Int(((sum(of: metric, in: visible) / previous - 1) * 100).rounded())
        let sign = percent > 0 ? "+" : (percent < 0 ? "−" : "±")
        return (
            "\(sign)\(abs(percent)) % \(language.ui("zum Zeitraum davor"))",
            percent > 0 ? "arrow.up.right" : (percent < 0 ? "arrow.down.right" : "equal")
        )
    }

    private func perText(_ component: Calendar.Component) -> String {
        switch component {
        case .day: "pro Tag"
        case .weekOfYear: "pro Woche"
        case .year: "pro Jahr"
        default: "pro Monat"
        }
    }

    private func periodText(_ interval: DateInterval, component: Calendar.Component) -> String {
        let locale = Locale(identifier: language.localeIdentifier)
        switch component {
        case .day:
            return interval.start.text(language: language)
        case .weekOfYear:
            let style = Date.IntervalFormatStyle(locale: locale).day().month(.abbreviated)
            return style.format(interval.start..<interval.end.addingTimeInterval(-1))
        case .year:
            return interval.start.formatted(.dateTime.year().locale(locale))
        default:
            return interval.start.formatted(.dateTime.month(.wide).year().locale(locale))
        }
    }
}

private struct HistoryExerciseRoute: Hashable, Identifiable {
    let id: UUID
}

private struct HistoryGraphsSection: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    @Binding var selectedRoutineID: UUID?
    @Binding var selectedExerciseRoute: HistoryExerciseRoute?

    private let columns = [
        GridItem(.adaptive(minimum: 150), spacing: 12)
    ]

    var body: some View {
        if store.routines.count > 1 {
            Section {
                Picker(appLanguage.ui("Routine"), selection: $selectedRoutineID) {
                    ForEach(store.routines) { routine in
                        Text(routine.name).tag(Optional(routine.id))
                    }
                }
            }
        }

        // The segmented control above already says "Diagramme"; a section
        // header repeating it only cost vertical space.
        Section {
            if currentRoutine.exercises.isEmpty {
                Text(appLanguage.ui("Keine Übungen in dieser Routine."))
                    .foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(currentRoutine.exercises) { exercise in
                        Button {
                            selectedExerciseRoute = HistoryExerciseRoute(id: exercise.id)
                        } label: {
                            // The tile gets finished values and compares them.
                            // It used to read the store itself, so every set
                            // logged on the training tab redrew all charts
                            // here, even while this tab was not visible.
                            HistoryExerciseGraphTile(
                                name: exercise.localizedName(language: appLanguage),
                                category: exercise.category,
                                points: store.trendPoints(for: exercise, scale: .all),
                                language: appLanguage,
                                unit: weightUnit
                            )
                            .equatable()
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("\(exercise.localizedName(language: appLanguage)) \(appLanguage.ui("Übersicht öffnen"))")
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
        }
    }

    private var currentRoutine: WorkoutPlan {
        if let selectedRoutineID,
           let routine = store.routines.first(where: { $0.id == selectedRoutineID }) {
            return routine
        }

        return store.routines.first(where: { $0.id == store.defaultRoutineID }) ?? store.routines.first ?? store.plan
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct HistoryExerciseGraphTile: View, Equatable {
    let name: String
    let category: DeviceCategory
    let points: [ExerciseTrendPoint]
    let language: AppLanguage
    let unit: WeightUnit

    /// The point of a running workout carries the current time, so comparing
    /// whole points would never match. The weights are all the tile draws.
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.name == rhs.name
            && lhs.category == rhs.category
            && lhs.language == rhs.language
            && lhs.unit == rhs.unit
            && lhs.points.elementsEqual(rhs.points) { $0.id == $1.id && $0.maxWeight == $1.maxWeight }
    }

    var body: some View {
        let weights = points.map(\.maxWeight).filter { $0 > 0 }
        let highest = weights.max()
        let isAtBest = weights.last.map { abs($0 - (highest ?? 0)) < 0.001 } ?? false

        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .top, spacing: 8) {
                ExerciseArtwork(category: category, size: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(name)
                        .font(.caption.weight(.semibold))
                        .lineLimit(2)
                    if let latest = points.last {
                        Text(latest.date.text(language: language))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                Spacer(minLength: 0)
            }

            if points.isEmpty {
                // The tile used to reserve the chart area and leave it blank,
                // which read as a rendering bug rather than "no data yet".
                VStack(spacing: 4) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.title3)
                        .foregroundStyle(.tertiary)
                    Text(language.ui("Noch keine Daten"))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                TrendSparkline(points: points)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            HStack(spacing: 6) {
                GraphTileValue(title: language.ui("Erster"), value: valueText(weights.first), alignment: .leading)
                GraphTileValue(title: language.ui("Höchster"), value: valueText(highest), alignment: .center)
                GraphTileValue(title: language.ui("Letzter"), value: valueText(weights.last), alignment: .trailing, showsTrophy: isAtBest)
            }
        }
        .padding(12)
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .systemSurface(Color(.secondarySystemGroupedBackground), minimum: 18)
    }

    private func valueText(_ value: Double?) -> String {
        guard let value, value > 0 else { return "-" }
        return value.formattedWeight(unit: unit)
    }
}

/// The small trend line of a tile. Two paths instead of a full `Chart`: with a
/// year of workouts, fifteen charts had to lay out thousands of marks each.
private struct TrendSparkline: View {
    let points: [ExerciseTrendPoint]

    var body: some View {
        GeometryReader { proxy in
            let positions = positions(in: proxy.size)

            if positions.count > 3, let first = positions.first, let last = positions.last {
                Path { path in
                    path.move(to: CGPoint(x: first.x, y: proxy.size.height))
                    positions.forEach { path.addLine(to: $0) }
                    path.addLine(to: CGPoint(x: last.x, y: proxy.size.height))
                    path.closeSubpath()
                }
                .fill(LinearGradient(
                    colors: [Color.accentColor.opacity(0.26), Color.accentColor.opacity(0.02)],
                    startPoint: .top,
                    endPoint: .bottom
                ))
            }

            Path { $0.addLines(positions) }
                .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

            // The latest value is always marked. Single sessions draw no line
            // at all, so with only a few of them every point gets a dot.
            ForEach(Array(markedPositions(positions).enumerated()), id: \.offset) { _, position in
                Circle()
                    .fill(Color.accentColor)
                    .frame(width: 7, height: 7)
                    .position(position)
            }
        }
        .accessibilityHidden(true)
    }

    private func markedPositions(_ positions: [CGPoint]) -> [CGPoint] {
        positions.count <= 3 ? positions : Array(positions.suffix(1))
    }

    private func positions(in size: CGSize) -> [CGPoint] {
        guard let first = points.first, let last = points.last else { return [] }

        // Room for the line width and the dot, so nothing is cut off.
        let inset: CGFloat = 5
        let width = max(0, size.width - 2 * inset)
        let height = max(0, size.height - 2 * inset)
        let weights = points.map(\.maxWeight)
        let lowest = weights.min() ?? 0
        let highest = weights.max() ?? 0
        // Small changes stay small: the range never gets narrower than 2 kg.
        let range = max(2, (highest - lowest) * 1.3)
        let base = (highest + lowest - range) / 2
        let duration = last.date.timeIntervalSince(first.date)

        return points.map { point in
            let x = duration > 0 ? point.date.timeIntervalSince(first.date) / duration : 0.5
            let y = (point.maxWeight - base) / range
            return CGPoint(x: inset + width * x, y: inset + height * (1 - y))
        }
    }
}

private struct GraphTileValue: View {
    let title: String
    let value: String
    var alignment: HorizontalAlignment = .leading
    var showsTrophy = false

    private var frameAlignment: Alignment {
        switch alignment {
        case .center:
            return .center
        case .trailing:
            return .trailing
        default:
            return .leading
        }
    }

    var body: some View {
        VStack(alignment: alignment, spacing: 1) {
            HStack(spacing: 2) {
                // Yellow and green text was hard to read on white. The colour
                // now sits in the symbol, the numbers keep full contrast.
                if showsTrophy {
                    Image(systemName: "trophy.fill")
                        .foregroundStyle(.orange)
                        .imageScale(.small)
                }
                Text(title)
                    .foregroundStyle(.secondary)
            }
            .font(.caption2)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            Text(value)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: frameAlignment)
    }
}

private struct ManualWorkoutDraftSet: Identifiable, Equatable {
    let id: UUID
    var type: WorkoutSetType
    var reps: Int
    var weightText: String
    var rpe: Int
    var isLogged: Bool

    init(
        id: UUID = UUID(),
        type: WorkoutSetType = .normal,
        reps: Int,
        weightText: String,
        rpe: Int = 0,
        isLogged: Bool = true
    ) {
        self.id = id
        self.type = type
        self.reps = reps
        self.weightText = weightText
        self.rpe = rpe
        self.isLogged = isLogged
    }

    init(set: ExerciseSet, weightUnit: WeightUnit) {
        self.init(
            type: set.type,
            reps: set.reps,
            weightText: formattedWeightInput(set.weight, unit: weightUnit),
            rpe: set.rpe ?? 0
        )
    }

    /// Keeps the original set id so a corrected workout does not look like a
    /// different one to Apple Health and HealthPit.
    init(set: WorkoutSessionSet, weightUnit: WeightUnit) {
        self.init(
            id: set.id,
            type: set.type,
            reps: set.repetitions,
            weightText: formattedWeightInput(set.weightKilograms, unit: weightUnit),
            rpe: set.perceivedExertion ?? 0
        )
    }

    func sessionSet(weightUnit: WeightUnit) -> WorkoutSessionSet {
        WorkoutSessionSet(
            id: id,
            type: type,
            repetitions: max(1, min(999, reps)),
            weightKilograms: parsedWeightInput(weightText, unit: weightUnit),
            perceivedExertion: rpe == 0 ? nil : rpe
        )
    }
}

private struct ManualWorkoutDraftExercise: Identifiable, Equatable {
    let id: UUID
    var catalogID: String
    var name: String
    var target: String
    var category: DeviceCategory
    var deviceSettings: DeviceSettings
    var notes: String
    var sets: [ManualWorkoutDraftSet]

    /// Loads an exercise out of a saved workout for editing. Every set that is
    /// in the history was performed, so all of them start out ticked.
    init(sessionExercise: WorkoutSessionExercise, weightUnit: WeightUnit) {
        id = sessionExercise.id
        catalogID = sessionExercise.catalogID
        name = sessionExercise.name
        target = ""
        category = sessionExercise.category
        deviceSettings = sessionExercise.deviceSettings
        notes = sessionExercise.notes
        let recorded = sessionExercise.sets.isEmpty
            ? [WorkoutSessionSet(id: UUID(), type: .normal, repetitions: 12,
                                 weightKilograms: 0, perceivedExertion: nil)]
            : sessionExercise.sets
        sets = recorded.map { ManualWorkoutDraftSet(set: $0, weightUnit: weightUnit) }
    }

    init(item: ExerciseCatalogItem, weightUnit: WeightUnit) {
        id = UUID()
        catalogID = item.id
        name = item.name
        target = item.target
        category = item.category
        deviceSettings = item.device
        notes = ""
        sets = (0..<max(1, item.defaultSets)).map { _ in
            ManualWorkoutDraftSet(reps: item.defaultReps, weightText: formattedWeightInput(item.defaultWeight, unit: weightUnit))
        }
    }

    init(exercise: Exercise, weightUnit: WeightUnit) {
        id = UUID()
        catalogID = exercise.catalogID
        name = exercise.name
        target = exercise.target
        category = exercise.category
        deviceSettings = exercise.device
        notes = exercise.notes
        let planned = exercise.sets.isEmpty
            ? [ExerciseSet(id: UUID(), type: .normal, reps: 12, weight: 0, rpe: nil, isLogged: false)]
            : exercise.sets
        sets = planned.map { ManualWorkoutDraftSet(set: $0, weightUnit: weightUnit) }
    }

    var loggedSets: [ManualWorkoutDraftSet] {
        sets.filter(\.isLogged)
    }

    func sessionExercise(weightUnit: WeightUnit) -> WorkoutSessionExercise? {
        let recordedSets = loggedSets
        guard !recordedSets.isEmpty else { return nil }

        return WorkoutSessionExercise(
            id: id,
            catalogID: catalogID,
            name: name,
            category: category,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            deviceSettings: deviceSettings,
            sets: recordedSets.map { $0.sessionSet(weightUnit: weightUnit) }
        )
    }
}

/// Enters a workout by hand. With `editedSession` set, the same screen edits a
/// workout that is already in the history instead of adding a new one — the
/// fields, the sets and the checkmarks are identical, only the source of the
/// initial values and the save target differ.
private struct ManualWorkoutEntryView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    var editedSession: WorkoutSession?

    @State private var planName = ""
    @State private var performedAt = Date()
    @State private var durationMinutes = 60
    @State private var caloriesText = ""
    @State private var notes = ""
    @State private var selectedRoutineID: UUID?
    @State private var exercises: [ManualWorkoutDraftExercise] = []
    @State private var isAddingExercise = false
    @State private var hasLoadedRoutine = false

    private var isEditing: Bool { editedSession != nil }

    var body: some View {
        Form {
            Section(appLanguage.ui("Training")) {
                // No routine picker while editing: picking one replaces every
                // exercise with the routine's plan, which would throw away the
                // workout that is being corrected.
                if !store.routines.isEmpty && !isEditing {
                    Picker(appLanguage.ui("Routine"), selection: $selectedRoutineID) {
                        ForEach(store.routines) { routine in
                            Text(routine.name).tag(Optional(routine.id))
                        }
                    }
                }
                TextField(appLanguage.ui("Name"), text: $planName)
                DatePicker(
                    appLanguage.ui("Datum"),
                    selection: $performedAt,
                    in: ...Date(),
                    displayedComponents: .date
                )
                DatePicker(
                    appLanguage.ui("Uhrzeit"),
                    selection: $performedAt,
                    in: ...Date(),
                    displayedComponents: .hourAndMinute
                )
                Stepper(value: $durationMinutes, in: 1...1_440, step: 5) {
                    SettingsValueRow(title: appLanguage.ui("Dauer"), value: "\(durationMinutes) min")
                }
                TextField(appLanguage.ui("Kalorien optional"), text: $caloriesText)
                    .keyboardType(.numberPad)
            }

            if exercises.isEmpty {
                Section {
                    Label(appLanguage.ui("Noch keine Übungen hinzugefügt."), systemImage: "checklist")
                        .foregroundStyle(.secondary)
                }
            } else {
                ForEach($exercises) { $exercise in
                    ManualWorkoutExerciseEditor(exercise: $exercise) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            exercises.removeAll { $0.id == exercise.id }
                        }
                    }
                }
            }

            Section {
                Button {
                    isAddingExercise = true
                } label: {
                    Label(appLanguage.ui("Übung hinzufügen"), systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            } footer: {
                Text(appLanguage.ui("Nicht durchgeführte Sätze einfach abwählen."))
            }

            Section(appLanguage.ui("Notizen")) {
                TextField(appLanguage.ui("Notiz"), text: $notes, axis: .vertical)
                    .lineLimit(2...6)
            }
        }
        .navigationTitle(appLanguage.ui(isEditing ? "Training bearbeiten" : "Training nachtragen"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(appLanguage.ui("Abbrechen")) {
                    dismiss()
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(appLanguage.ui("Sichern")) {
                    save()
                }
                .disabled(!canSave)
            }
        }
        // As in the active workout: do not place a keyboard toolbar over the
        // list because it makes the fields below untappable.
        .scrollDismissesKeyboard(.immediately)
        .sheet(isPresented: $isAddingExercise) {
            NavigationStack {
                ManualWorkoutExercisePicker { exercise in
                    exercises.append(exercise)
                }
            }
        }
        .onAppear(perform: loadInitialValuesIfNeeded)
        .onChange(of: selectedRoutineID) { _, newValue in
            guard hasLoadedRoutine, !isEditing else { return }
            applyRoutine(id: newValue)
        }
        .themedPageBackground()
    }

    private var canSave: Bool {
        exercises.contains { !$0.loggedSets.isEmpty }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }

    private func loadInitialValuesIfNeeded() {
        guard !hasLoadedRoutine else { return }
        hasLoadedRoutine = true

        if let editedSession {
            apply(session: editedSession)
            return
        }

        let routine = store.routines.first(where: { $0.id == store.plan.id })
            ?? store.routines.first(where: { $0.id == store.defaultRoutineID })
            ?? store.routines.first
        selectedRoutineID = routine?.id
        apply(routine: routine)
    }

    private func applyRoutine(id: UUID?) {
        apply(routine: store.routines.first(where: { $0.id == id }))
    }

    private func apply(routine: WorkoutPlan?) {
        guard let routine else { return }
        planName = routine.name
        exercises = routine.exercises.map { ManualWorkoutDraftExercise(exercise: $0, weightUnit: weightUnit) }
        durationMinutes = estimatedMinutes(for: routine)
    }

    private func apply(session: WorkoutSession) {
        planName = session.planName
        performedAt = session.date
        durationMinutes = max(1, min(1_440, Int(session.durationMinutes.rounded())))
        caloriesText = session.calories > 0 ? "\(session.calories)" : ""
        notes = session.notes
        exercises = session.exercises.map {
            ManualWorkoutDraftExercise(sessionExercise: $0, weightUnit: weightUnit)
        }
    }

    private func estimatedMinutes(for routine: WorkoutPlan) -> Int {
        let setCount = routine.exercises.reduce(0) { $0 + $1.sets.count }
        guard setCount > 0 else { return durationMinutes }
        let minutes = Double(setCount) * routine.profile.minutesPerSet
            + Double(routine.exercises.count) * routine.profile.setupMinutesPerExercise
        return max(1, min(1_440, Int(minutes.rounded())))
    }

    private func save() {
        let parsedCalories = Int(caloriesText.trimmingCharacters(in: .whitespacesAndNewlines))
        let sessionExercises = exercises.compactMap { $0.sessionExercise(weightUnit: weightUnit) }

        let saved: WorkoutSession?
        if let editedSession {
            saved = store.updateHistorySession(
                id: editedSession.id,
                planName: planName,
                performedAt: performedAt,
                durationMinutes: Double(durationMinutes),
                calories: parsedCalories,
                notes: notes,
                exercises: sessionExercises
            )
        } else {
            saved = store.addManualHistorySession(
                planName: planName,
                performedAt: performedAt,
                durationMinutes: Double(durationMinutes),
                calories: parsedCalories,
                notes: notes,
                exercises: sessionExercises
            )
        }

        guard saved != nil else { return }
        dismiss()
    }
}

private struct ManualWorkoutExercisePicker: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let onSelect: (ManualWorkoutDraftExercise) -> Void

    @State private var searchText = ""

    var body: some View {
        List {
            let routineExercises = filteredRoutineExercises
            if !routineExercises.isEmpty {
                Section(appLanguage.ui("Aus deinen Routinen")) {
                    ForEach(routineExercises) { exercise in
                        Button {
                            onSelect(ManualWorkoutDraftExercise(exercise: exercise, weightUnit: weightUnit))
                            dismiss()
                        } label: {
                            HStack(spacing: 10) {
                                ExerciseArtwork(category: exercise.category, size: 34)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(exercise.localizedName(language: appLanguage))
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text(exercise.target)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer(minLength: 8)

                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(Color.accentColor)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            ForEach(DeviceCategory.allCases) { category in
                let items = filteredItems(for: category)
                if !items.isEmpty {
                    Section(category.localizedName(language: appLanguage)) {
                        ForEach(items) { item in
                            CatalogItemRow(item: item) {
                                onSelect(ManualWorkoutDraftExercise(item: item, weightUnit: weightUnit))
                                dismiss()
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(appLanguage.ui("Übung hinzufügen"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: appLanguage.ui("Übung suchen"))
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(appLanguage.ui("Abbrechen")) {
                    dismiss()
                }
            }
        }
    }

    private var filteredRoutineExercises: [Exercise] {
        var seen: Set<String> = []
        let exercises = store.routines
            .flatMap(\.exercises)
            .filter { seen.insert($0.catalogID).inserted }
        guard !trimmedSearchText.isEmpty else { return exercises }
        return exercises.filter {
            $0.localizedName(language: appLanguage).localizedCaseInsensitiveContains(trimmedSearchText) ||
            $0.name.localizedCaseInsensitiveContains(trimmedSearchText)
        }
    }

    private func filteredItems(for category: DeviceCategory) -> [ExerciseCatalogItem] {
        let items = ExerciseCatalog.all.filter { $0.category == category }
        guard !trimmedSearchText.isEmpty else { return items }
        return items.filter {
            $0.localizedName(language: appLanguage).localizedCaseInsensitiveContains(trimmedSearchText) ||
            $0.name.localizedCaseInsensitiveContains(trimmedSearchText) ||
            $0.device.machineName.localizedCaseInsensitiveContains(trimmedSearchText)
        }
    }

    private var trimmedSearchText: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct ManualWorkoutExerciseEditor: View {
    @Binding var exercise: ManualWorkoutDraftExercise
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let onDelete: () -> Void

    var body: some View {
        Section {
            HStack(spacing: 10) {
                ExerciseArtwork(category: exercise.category, size: 38)
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.localizedName(language: appLanguage))
                        .font(.subheadline.weight(.semibold))
                    Text(exercise.target.isEmpty ? exercise.category.localizedName(language: appLanguage) : exercise.target)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("\(exercise.localizedName(language: appLanguage)) \(appLanguage.ui("entfernen"))")
            }

            TextField(appLanguage.ui("Übungsnotiz"), text: $exercise.notes, axis: .vertical)
                .lineLimit(1...4)

            ForEach(Array(exercise.sets.indices), id: \.self) { index in
                ManualWorkoutSetEditor(
                    set: $exercise.sets[index],
                    index: index,
                    canDelete: exercise.sets.count > 1
                ) {
                    exercise.sets.remove(at: index)
                }
            }

            Button {
                addSet()
            } label: {
                Label(appLanguage.ui("Satz hinzufügen"), systemImage: "plus.circle")
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        } header: {
            Text(exercise.localizedName(language: appLanguage))
        } footer: {
            Text(summaryText)
        }
    }

    private var summaryText: String {
        let loggedCount = exercise.loggedSets.count
        let volume = exercise.loggedSets.reduce(0.0) {
            $0 + parsedWeightInput($1.weightText, unit: weightUnit) * Double(max(0, $1.reps))
        }
        let volumeText = volume > 0 ? " · \(volume.formattedWeight(unit: weightUnit))" : ""
        return "\(loggedCount)/\(exercise.sets.count) \(appLanguage.ui("Sätze"))\(volumeText)"
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }

    private func addSet() {
        let template = exercise.sets.last ?? ManualWorkoutDraftSet(reps: 12, weightText: formattedWeightInput(0, unit: weightUnit))
        exercise.sets.append(
            ManualWorkoutDraftSet(
                type: template.type,
                reps: template.reps,
                weightText: template.weightText,
                rpe: template.rpe
            )
        )
    }
}

private struct ManualWorkoutSetEditor: View {
    @Binding var set: ManualWorkoutDraftSet
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let index: Int
    let canDelete: Bool
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("\(appLanguage.ui("Satz")) \(index + 1)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                Text(set.isLogged ? appLanguage.ui("Erfasst") : appLanguage.ui("Nicht gemacht"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(set.isLogged ? .green : .secondary)

                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "minus.circle")
                }
                .buttonStyle(.borderless)
                .disabled(!canDelete)
                .accessibilityLabel("\(appLanguage.ui("Satz")) \(index + 1) \(appLanguage.ui("entfernen"))")
            }

            HStack(spacing: 6) {
                typeMenu
                loggedToggle
                repsField
                weightField
                Spacer(minLength: 0)
                rpeMenu
            }
            .padding(.horizontal, 5)
            .frame(height: AppLayout.minimumTapTarget + 8)
            .systemSurface(Color(.secondarySystemGroupedBackground), minimum: AppLayout.cornerRadius)
            .systemSurfaceStroke(Color(.separator).opacity(0.26), lineWidth: 0.75, minimum: AppLayout.cornerRadius)
            .opacity(set.isLogged ? 1 : 0.55)
        }
        .padding(.vertical, 2)
    }

    private var typeMenu: some View {
        Menu {
            ForEach(WorkoutSetType.allCases) { type in
                Button(type.title) {
                    set.type = type
                }
            }
        } label: {
            VStack(spacing: 2) {
                Text(set.type.shortTitle)
                    .font(.caption.weight(.bold))
                Text(appLanguage.ui("Typ"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 38, height: AppLayout.minimumTapTarget)
            .systemSurface(Color(.tertiarySystemGroupedBackground), minimum: AppLayout.compactCornerRadius)
        }
        .buttonStyle(.plain)
    }

    private var loggedToggle: some View {
        Button {
            set.isLogged.toggle()
        } label: {
            Image(systemName: set.isLogged ? "checkmark.circle.fill" : "circle")
                .font(.title3.weight(.semibold))
                .foregroundStyle(set.isLogged ? .green : .secondary)
                .frame(width: 26, height: AppLayout.minimumTapTarget)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(appLanguage.ui("Satz")) \(index + 1) \(appLanguage.ui(set.isLogged ? "Nicht gemacht" : "Erfasst"))")
    }

    private var repsField: some View {
        SetInputField(title: appLanguage.ui("Wdh"), text: repsText, width: 34, keyboardType: .numberPad, isCompact: true) {}
    }

    private var weightField: some View {
        SetInputField(title: weightUnit.symbol, text: $set.weightText, width: 48, keyboardType: .decimalPad, isCompact: true) {}
    }

    private var rpeMenu: some View {
        Menu {
            Button(appLanguage.ui("Keine RPE")) {
                set.rpe = 0
            }
            ForEach(1...10, id: \.self) { value in
                Button("RPE \(value)") {
                    set.rpe = value
                }
            }
        } label: {
            Text(set.rpe == 0 ? "RPE" : "RPE \(set.rpe)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(minWidth: 46, minHeight: AppLayout.minimumTapTarget)
                .systemSurface(Color(.tertiarySystemGroupedBackground), minimum: AppLayout.compactCornerRadius)
        }
        .buttonStyle(.plain)
    }

    private var repsText: Binding<String> {
        Binding(
            get: { String(set.reps) },
            set: { newValue in
                set.reps = max(1, min(999, Int(newValue) ?? set.reps))
            }
        )
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private extension ManualWorkoutDraftExercise {
    func localizedName(language: AppLanguage) -> String {
        ExerciseCatalog.localizedName(for: catalogID, fallback: name, language: language)
    }
}

/// Whether a single workout reached Apple Health. Used by the summary after a
/// training and by the history detail, so the HealthKit integration is visible
/// where the data is shown and not only in the settings.
@MainActor
private func appleHealthStateText(for session: WorkoutSession, store: WorkoutStore, language: AppLanguage) -> String {
    guard store.isAppleHealthAvailable else { return language.ui("Nicht verfügbar") }
    if store.isSavedToAppleHealth(session) { return language.ui("Gespeichert") }
    return store.isAppleHealthConnected
        ? language.ui("Wird übertragen")
        : language.ui("Nicht verbunden")
}

private struct SessionDetailView: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    @State private var isEditingSession = false

    /// The workout as it was when this screen was pushed. Everything below
    /// reads `session` instead, which looks the entry up in the history again
    /// so a correction made in the editor shows up here right away.
    private let openedSession: WorkoutSession

    init(session: WorkoutSession) {
        openedSession = session
    }

    private var session: WorkoutSession {
        store.history.first { $0.id == openedSession.id } ?? openedSession
    }

    var body: some View {
        List {
            Section {
                LabeledContent {
                    Text("\(session.calories)")
                        .monospacedDigit()
                } label: {
                    Label(appLanguage.ui("Kalorien"), systemImage: "flame")
                }

                LabeledContent {
                    Text(session.totalVolume.formattedWeight(unit: weightUnit))
                        .monospacedDigit()
                } label: {
                    Label(appLanguage.ui("Volumen"), systemImage: "scalemass")
                }

                LabeledContent {
                    Text("\(session.totalSets)")
                        .monospacedDigit()
                } label: {
                    Label(appLanguage.ui("Sätze"), systemImage: "checklist")
                }

                LabeledContent {
                    Text(appleHealthStateText(for: session, store: store, language: appLanguage))
                        .foregroundStyle(.secondary)
                } label: {
                    Label(appLanguage.ui("Apple Health"), systemImage: "heart.text.square")
                }

                if !session.notes.isEmpty {
                    Text(session.notes)
                        .foregroundStyle(.secondary)
                }
            }

            Section(appLanguage.ui("Muskelverteilung")) {
                MuscleDistributionView(
                    distribution: HistoryMuscleSummary.distribution(for: [session]),
                    showsCompletedProgress: false
                )
            }

            ForEach(session.exercises) { exercise in
                Section(exercise.localizedName(language: appLanguage)) {
                    if let route = deviceRoute(for: exercise) {
                        NavigationLink {
                            ExerciseRecordsView(exercise: route.exercise)
                        } label: {
                            Label(appLanguage.ui("Übersicht öffnen"), systemImage: "chart.bar.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(route.exercise.category.historyColor)
                        }
                    }

                    HStack {
                        Text("\(appLanguage.ui("Bestes Set")): \(exercise.bestSetDescription)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if exerciseHasRecord(exercise) {
                            Image(systemName: "trophy.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.yellow)
                                .accessibilityLabel(appLanguage.ui("Rekord"))
                        }
                    }

                    ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                        HStack {
                            Text("\(index + 1)")
                                .font(.caption.weight(.semibold))
                                .frame(width: 24, height: 24)
                                .background(Color(.secondarySystemGroupedBackground), in: Circle())
                            Text(set.type.title)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(setSummary(set))
                                .monospacedDigit()
                            if setHasRecord(set, in: exercise) {
                                Image(systemName: "trophy.fill")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.yellow)
                                    .accessibilityLabel(appLanguage.ui("Rekord"))
                            }
                            if let rpe = set.perceivedExertion {
                                Text("RPE \(rpe)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(session.planName)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Haptics.tap()
                    isEditingSession = true
                } label: {
                    Label(appLanguage.ui("Bearbeiten"), systemImage: "square.and.pencil")
                }
                .accessibilityLabel(appLanguage.ui("Training bearbeiten"))
            }
        }
        .sheet(isPresented: $isEditingSession) {
            NavigationStack {
                ManualWorkoutEntryView(editedSession: session)
            }
        }
        .themedPageBackground()
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }

    private func deviceRoute(for sessionExercise: WorkoutSessionExercise) -> (routine: WorkoutPlan, exercise: Exercise)? {
        for routine in store.routines {
            if let exactExercise = routine.exercises.first(where: { $0.id == sessionExercise.id }) {
                return (routine, exactExercise)
            }

            if let catalogExercise = routine.exercises.first(where: { $0.catalogID == sessionExercise.catalogID }) {
                return (routine, catalogExercise)
            }

            let sessionExerciseName = normalizedExerciseName(sessionExercise.name)
            if let namedExercise = routine.exercises.first(where: { normalizedExerciseName($0.name) == sessionExerciseName }) {
                return (routine, namedExercise)
            }
        }

        return nil
    }

    private func normalizedExerciseName(_ name: String) -> String {
        name
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .filter { $0.isLetter || $0.isNumber }
            .lowercased()
    }

    private func historicalExercises(before sessionExercise: WorkoutSessionExercise) -> [WorkoutSessionExercise] {
        let sessionExerciseName = normalizedExerciseName(sessionExercise.name)

        return store.history
            .filter { $0.date < session.date }
            .sorted { $0.date < $1.date }
            .compactMap { oldSession in
                oldSession.exercises.first {
                    $0.catalogID == sessionExercise.catalogID ||
                    (!sessionExerciseName.isEmpty && normalizedExerciseName($0.name) == sessionExerciseName)
                }
            }
    }

    private func exerciseHasRecord(_ exercise: WorkoutSessionExercise) -> Bool {
        let previous = historicalExercises(before: exercise)
        let previousMaxWeight = previous.compactMap(\.maximumWeight).max() ?? 0
        let previousVolume = previous.map(\.volume).max() ?? 0
        let currentMaxWeight = exercise.maximumWeight ?? 0

        return (currentMaxWeight > previousMaxWeight && currentMaxWeight > 0) ||
            (exercise.volume > previousVolume && exercise.volume > 0)
    }

    /// „12 x 80 kg“ – ausserhalb des ViewBuilders gebaut, weil der
    /// Typpruefer an der Zeichenkette samt Einheitenformatierung scheitert.
    private func setSummary(_ set: WorkoutSessionSet) -> String {
        let weight = set.weightKilograms.formattedWeight(unit: weightUnit)
        return "\(set.repetitions) x \(weight)"
    }

    private func setHasRecord(_ set: WorkoutSessionSet, in exercise: WorkoutSessionExercise) -> Bool {
        let historicalSets = historicalExercises(before: exercise).flatMap(\.sets)
        let setVolume = Double(set.repetitions) * set.weightKilograms
        let estimatedOneRepMax = set.weightKilograms * (1 + Double(max(0, set.repetitions)) / 30)

        let previousSetVolume = historicalSets
            .map { Double($0.repetitions) * $0.weightKilograms }.max() ?? 0
        let previousMaxWeight = historicalSets.map(\.weightKilograms).max() ?? 0
        let previousEstimatedOneRepMax = historicalSets
            .filter { $0.repetitions > 0 && $0.weightKilograms > 0 }
            .map { $0.weightKilograms * (1 + Double($0.repetitions) / 30) }
            .max() ?? 0

        return (setVolume > previousSetVolume && setVolume > 0) ||
            (set.weightKilograms > previousMaxWeight && set.weightKilograms > 0) ||
            (estimatedOneRepMax > previousEstimatedOneRepMax && estimatedOneRepMax > 0)
    }
}

private struct SessionRow: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let session: WorkoutSession

    var body: some View {
        let category = HistoryMuscleSummary.dominantCategory(for: session)

        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: AppLayout.tightCornerRadius, style: .continuous)
                    .fill(category.historyColor.opacity(0.16))
                Image(systemName: category.iconName)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(category.historyColor)
            }
            .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Text(session.planName)
                        .font(.callout.weight(.semibold))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(session.date.text(language: AppLanguage.value(for: appLanguageRawValue), time: .shortened))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
                // The row used to show only a name and a date. The three
                // numbers you actually compare sessions by were one tap away.
                Text(summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
        }
        .padding(.vertical, 2)
    }

    private var summary: String {
        let language = AppLanguage.value(for: appLanguageRawValue)
        let unit = WeightUnit.value(for: weightUnitRawValue)
        let sets = session.exercises.reduce(0) { $0 + $1.sets.count }
        return "\(session.exercises.count) \(language.ui("Übungen")) · \(sets) \(language.ui("Sätze")) · \(session.totalVolume.formattedWeight(unit: unit))"
    }
}

private enum HistoryMuscleSummary {
    static func dominantCategory(for session: WorkoutSession) -> DeviceCategory {
        let totals = totals(for: [session])

        return orderedCategories.max { lhs, rhs in
            let lhsValue = totals[lhs, default: 0]
            let rhsValue = totals[rhs, default: 0]
            if lhsValue == rhsValue {
                return orderIndex(of: lhs) > orderIndex(of: rhs)
            }
            return lhsValue < rhsValue
        } ?? .freeWeights
    }

    static func distribution(for sessions: [WorkoutSession]) -> [(category: DeviceCategory, completedSets: Double, plannedSets: Double)] {
        let totals = totals(for: sessions)

        return orderedCategories.compactMap { category in
            let value = totals[category, default: 0]
            guard value > 0 else { return nil }
            return (category: category, completedSets: 0, plannedSets: value)
        }
    }

    private static func totals(for sessions: [WorkoutSession]) -> [DeviceCategory: Double] {
        var totals: [DeviceCategory: Double] = [:]

        for session in sessions {
            for exercise in session.exercises {
                let setCount = Double(max(1, exercise.sets.count))
                let weights = ExerciseCatalog.muscleWeights(for: exercise.catalogID, fallback: exercise.category)

                for (category, weight) in weights where weight > 0 {
                    totals[category, default: 0] += setCount * weight
                }
            }
        }

        return totals
    }

    private static var orderedCategories: [DeviceCategory] {
        DeviceCategory.muscleCategories + [.freeWeights]
    }

    private static func orderIndex(of category: DeviceCategory) -> Int {
        orderedCategories.firstIndex(of: category) ?? orderedCategories.count
    }
}

private extension DeviceCategory {
    var historyColor: Color {
        switch self {
        case .chest: .red
        case .back: .blue
        case .shoulders: .purple
        case .legs: .green
        case .arms: .orange
        case .core: .pink
        case .cardio: .cyan
        case .freeWeights: .indigo
        }
    }
}

/// Splits the catalog into machines and free exercises. Without it both kinds
/// sit in one list per muscle group, machines first, and the free exercises are
/// easy to miss.
private enum AddExerciseFilter: String, CaseIterable, Identifiable {
    case all = "Alle"
    case devices = "Geräte"
    case exercises = "Freie Übungen"

    var id: String { rawValue }

    var helpText: String {
        switch self {
        case .all: "Geräte und freie Übungen zusammen."
        case .devices: "Nur Maschinen, Kabelzüge und Cardiogeräte."
        case .exercises: "Nur Übungen ohne Gerät: Körpergewicht, Kurzhantel, Langhantel, Kettlebell."
        }
    }

    func matches(_ item: ExerciseCatalogItem) -> Bool {
        switch self {
        case .all: true
        case .devices: item.kind == .device
        case .exercises: item.kind == .exercise
        }
    }
}

private struct AddExerciseView: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    var addsToCurrentWorkoutOnly = false
    @State private var searchText = ""
    @State private var addedExerciseID: String?
    @State private var addedExerciseName: String?
    @State private var itemToConfigure: ExerciseCatalogItem?
    @State private var filter: AddExerciseFilter = .all

    var body: some View {
        List {
            if let addedExerciseName {
                Section {
                    Label("\(addedExerciseName) \(appLanguage.ui("hinzugefügt"))", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            }

            // Every category lists its machines first, so the free exercises
            // sat at the bottom of a very long list and read as missing.
            Section {
                Picker(appLanguage.ui("Auswahl"), selection: $filter) {
                    ForEach(AddExerciseFilter.allCases) { filter in
                        Text(appLanguage.ui(filter.rawValue)).tag(filter)
                    }
                }
                .pickerStyle(.segmented)

                Text(appLanguage.ui(filter.helpText))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                NavigationLink {
                    DeviceExerciseCreatorView()
                } label: {
                    Label(appLanguage.ui("Eigene Übung erstellen"), systemImage: "plus.square.dashed")
                }
            }

            Section(appLanguage.ui("Schon im Plan")) {
                if store.plan.exercises.isEmpty {
                    Text(appLanguage.ui("Noch keine Übungen hinzugefügt."))
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(store.plan.exercises) { exercise in
                        HStack(spacing: 10) {
                            ExerciseArtwork(category: exercise.category, size: 34)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(exercise.localizedName(language: appLanguage))
                                    .font(.subheadline.weight(.semibold))
                                Text(exercise.target)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Button(role: .destructive) {
                                remove(exercise)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("\(exercise.localizedName(language: appLanguage)) \(appLanguage.ui("entfernen"))")
                        }
                    }
                    .onDelete { indexSet in
                        indexSet.map { store.plan.exercises[$0] }.forEach(remove)
                    }
                }
            }

            if !hasMatchingCatalogItems {
                Section {
                    Text(appLanguage.ui("Keine Übung gefunden."))
                        .foregroundStyle(.secondary)
                }
            }

            ForEach(DeviceCategory.allCases) { category in
                let items = filteredItems(for: category)
                if !items.isEmpty {
                    Section(category.localizedName(language: appLanguage)) {
                        ForEach(items) { item in
                            CatalogItemRow(item: item, isAdded: addedExerciseID == item.id, countInPlan: countInPlan(for: item)) {
                                itemToConfigure = item
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(appLanguage.ui("Übung hinzufügen"))
        .searchable(text: $searchText, prompt: appLanguage.ui("Übung suchen"))
        .sheet(item: $itemToConfigure) { item in
            NavigationStack {
                AddCatalogExerciseConfigurationView(item: item) { setCount, reps, weight, target in
                    add(item, setCount: setCount, reps: reps, weight: weight, target: target)
                    itemToConfigure = nil
                }
            }
            .presentationDetents([.medium, .large])
        }
    }

    private func filteredItems(for category: DeviceCategory) -> [ExerciseCatalogItem] {
        let items = ExerciseCatalog.all.filter { $0.category == category && filter.matches($0) }
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return items }
        return items.filter {
            $0.localizedName(language: appLanguage).localizedCaseInsensitiveContains(searchText) ||
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.device.machineName.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var hasMatchingCatalogItems: Bool {
        DeviceCategory.allCases.contains { !filteredItems(for: $0).isEmpty }
    }

    private func add(_ item: ExerciseCatalogItem, setCount: Int, reps: Int, weight: Double, target: String) {
        if addsToCurrentWorkoutOnly {
            store.addWorkoutOnlyExercise(from: item, target: target, setCount: setCount, reps: reps, defaultWeight: weight)
        } else {
            store.addExercise(from: item, target: target, setCount: setCount, reps: reps, defaultWeight: weight)
        }
        withAnimation(.easeInOut(duration: 0.2)) {
            addedExerciseID = item.id
            addedExerciseName = item.localizedName(language: appLanguage)
        }
    }

    private func remove(_ exercise: Exercise) {
        store.removeExercise(exercise)
        if addedExerciseID == exercise.catalogID {
            addedExerciseID = nil
            addedExerciseName = nil
        }
    }

    private func countInPlan(for item: ExerciseCatalogItem) -> Int {
        store.plan.exercises.filter { $0.catalogID == item.id }.count
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct WeightInputRow: View {
    let title: String
    @Binding var text: String
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue

    var body: some View {
        TextField("\(title) (\(weightUnit.symbol))", text: $text)
            .keyboardType(.decimalPad)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

/// The weight step for one machine, typed in as a number. It used to be a
/// picker with a fixed preset list, which could not express steps a gym
/// actually has (a 1.75 kg add-on, a 7.5 kg plate). The stored value is always
/// kilograms; the field shows and takes the unit the user works in.
private struct WeightIncrementField: View {
    @Binding var kilograms: Double
    let appLanguage: AppLanguage
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 12) {
            Text(appLanguage.ui("Schrittweite Gewicht"))
            Spacer(minLength: 8)
            TextField("", text: $text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .focused($isFocused)
                .frame(maxWidth: 90)
            Text(weightUnit.symbol)
                .foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
        .onTapGesture { isFocused = true }
        .onAppear { text = displayText }
        .onChange(of: text) { _, newValue in
            commit(newValue)
        }
        .onChange(of: isFocused) { _, focused in
            // Leaving the field shows what was really stored, so a typo like
            // "0" or "abc" does not stay on screen as if it had been taken.
            guard !focused else { return }
            text = displayText
        }
        .onChange(of: weightUnitRawValue) { _, _ in
            text = displayText
        }

        Text(appLanguage.ui("Legt fest, um wie viel die Plus- und Minus-Tasten auf der Apple Watch das Gewicht ändern."))
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    private var displayText: String {
        let display = weightUnit.displayValue(fromKilograms: kilograms)
        return ((display * 100).rounded() / 100).formatted(.number.precision(.fractionLength(0...2)))
    }

    /// Only takes values that are actually usable as a step. Half-typed input
    /// such as "" or "0," keeps the previous value instead of falling back to
    /// the default, so the number does not jump around while typing.
    private func commit(_ newValue: String) {
        let normalized = newValue
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard let display = Double(normalized), display > 0 else { return }
        kilograms = WeightIncrement.sanitizedKilograms(weightUnit.kilograms(fromDisplayValue: display))
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct MuscleDistributionEditor: View {
    @Binding var shares: [MuscleDistributionShare]
    let appLanguage: AppLanguage

    var body: some View {
        Section(appLanguage.ui("Muskelverteilung")) {
            ForEach(DeviceCategory.muscleCategories) { category in
                Stepper(value: percentageBinding(for: category), in: 0...100, step: 5) {
                    SettingsValueRow(
                        title: category.localizedName(language: appLanguage),
                        value: "\(Int(percentage(for: category).rounded())) %"
                    )
                }
            }

            Text(appLanguage.ui("Die Anteile werden beim Speichern automatisch auf 100 % verteilt."))
                .font(.footnote)
                .foregroundStyle(.secondary)

            if MuscleDistributionShare.normalizedShares(shares).isEmpty {
                Text(appLanguage.ui("Wähle mindestens eine Muskelgruppe."))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.red)
            }
        }
    }

    private func percentage(for category: DeviceCategory) -> Double {
        (shares.first { $0.category == category }?.weight ?? 0) * 100
    }

    private func percentageBinding(for category: DeviceCategory) -> Binding<Double> {
        Binding(
            get: {
                percentage(for: category)
            },
            set: { newValue in
                let weight = max(0, min(100, newValue)) / 100
                if let index = shares.firstIndex(where: { $0.category == category }) {
                    if weight > 0 {
                        shares[index].weight = weight
                    } else {
                        shares.remove(at: index)
                    }
                } else if weight > 0 {
                    shares.append(MuscleDistributionShare(category: category, weight: weight))
                }
            }
        )
    }
}

private func formattedWeightInput(_ value: Double, unit: WeightUnit = .current) -> String {
    // Do not force two decimal places: use "60" instead of "60.00" so the value
    // fits in the narrow set field without clipping.
    unit.displayValue(fromKilograms: value).formatted(.number.precision(.fractionLength(0...2)))
}

/// Tap gesture for set fields. `onTapGesture` cancels after a few points of
/// finger movement, at which point the list's scroll gesture consumes the tap.
/// This gesture tolerates normal movement while still allowing a longer drag to
/// scroll the list.
private func setFieldTapGesture(perform action: @escaping () -> Void) -> some Gesture {
    DragGesture(minimumDistance: 0)
        .onEnded { value in
            let slop: CGFloat = 12
            guard abs(value.translation.width) < slop, abs(value.translation.height) < slop else { return }
            action()
        }
}

/// Selects the contents of the focused field so the first digit replaces the
/// previous value instead of being appended to it.
private func selectAllTextWhenFocused() {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
        UIApplication.shared.sendAction(#selector(UIResponder.selectAll(_:)), to: nil, from: nil, for: nil)
    }
}

private func parsedWeightInput(_ text: String, fallback: Double = 0, unit: WeightUnit = .current) -> Double {
    let normalized = text
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .replacingOccurrences(of: ",", with: ".")
    guard let value = Double(normalized) else { return fallback }
    let kilograms = unit.kilograms(fromDisplayValue: value)
    return min(400, max(0, (kilograms * 100).rounded() / 100))
}

private struct AddCatalogExerciseConfigurationView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let item: ExerciseCatalogItem
    let onAdd: (Int, Int, Double, String) -> Void

    @State private var target: String
    @State private var setCount: Int
    @State private var reps: Int
    @State private var weightText: String

    init(item: ExerciseCatalogItem, onAdd: @escaping (Int, Int, Double, String) -> Void) {
        self.item = item
        self.onAdd = onAdd
        _target = State(initialValue: item.target)
        _setCount = State(initialValue: item.defaultSets)
        _reps = State(initialValue: item.category == .cardio ? item.defaultReps : 12)
        _weightText = State(initialValue: formattedWeightInput(item.defaultWeight))
    }

    var body: some View {
        Form {
            Section(appLanguage.ui("Übung")) {
                HStack(spacing: 12) {
                    ExerciseArtwork(category: item.category, size: 44)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.localizedName(language: appLanguage))
                            .font(.headline)
                        Text(item.device.machineName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section(appLanguage.ui("Plan")) {
                TextField(appLanguage.ui("Ziel, z. B. 3 x 12"), text: $target)
                Stepper(value: $setCount, in: 1...8) {
                    SettingsValueRow(title: appLanguage.ui("Sätze"), value: "\(setCount)")
                }
                Stepper(value: $reps, in: 1...30) {
                    SettingsValueRow(title: appLanguage.ui("Wiederholungen"), value: "\(reps)")
                }
                WeightInputRow(title: appLanguage.ui("Startgewicht"), text: $weightText)
            }
        }
        .navigationTitle(appLanguage.ui("Hinzufügen"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(appLanguage.ui("Hinzufügen")) {
                    onAdd(setCount, reps, parsedWeightInput(weightText), target)
                    dismiss()
                }
            }
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct ExercisePlanEditor: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let exercise: Exercise

    @State private var exerciseName: String
    @State private var target: String
    @State private var setCount: Int
    @State private var reps: Int
    @State private var weightText: String
    @State private var muscleDistribution: [MuscleDistributionShare]
    @State private var metValue: Double
    @State private var notes: String
    @State private var restSeconds: Int
    @State private var supersetGroup: Int
    @State private var isFavorite: Bool
    @State private var deviceSettings: DeviceSettings
    @State private var weightIncrement: Double

    init(exercise: Exercise) {
        self.exercise = exercise
        _exerciseName = State(initialValue: exercise.name)
        _target = State(initialValue: exercise.target)
        _setCount = State(initialValue: exercise.sets.count)
        _reps = State(initialValue: exercise.sets.first?.reps ?? 12)
        _weightText = State(initialValue: formattedWeightInput(exercise.sets.first?.weight ?? 0))
        _muscleDistribution = State(initialValue: exercise.effectiveMuscleDistribution)
        _metValue = State(initialValue: exercise.metValue)
        _notes = State(initialValue: exercise.notes)
        _restSeconds = State(initialValue: exercise.restSeconds)
        _supersetGroup = State(initialValue: exercise.supersetGroup ?? 0)
        _isFavorite = State(initialValue: exercise.isFavorite)
        _deviceSettings = State(initialValue: exercise.device.withoutDashPlaceholders)
        _weightIncrement = State(initialValue: exercise.weightIncrement)
    }

    var body: some View {
        Form {
            Section(appLanguage.ui("Übung")) {
                TextField(appLanguage.ui("Name der Übung"), text: $exerciseName)
            }

            Section(appLanguage.ui("Plan")) {
                TextField(appLanguage.ui("Ziel, z. B. 3 x 12"), text: $target)
                Stepper(value: $setCount, in: 1...8) {
                    SettingsValueRow(title: appLanguage.ui("Sätze"), value: "\(setCount)")
                }
                Stepper(value: $reps, in: 1...30) {
                    SettingsValueRow(title: appLanguage.ui("Wiederholungen"), value: "\(reps)")
                }
                WeightInputRow(title: appLanguage.ui("Startgewicht"), text: $weightText)
            }

            Section(appLanguage.ui("Kalorien")) {
                Stepper(value: $metValue, in: 1...12, step: 0.1) {
                    SettingsValueRow(title: appLanguage.ui("MET / Intensität"), value: metValue.formatted(.number.precision(.fractionLength(1))))
                }
                Text(appLanguage.ui("Dieser Wert fließt in die Kalorienformel unter Mehr ein."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            MuscleDistributionEditor(shares: $muscleDistribution, appLanguage: appLanguage)

            if exercise.isDeviceBased {
                DeviceSettingsFields(settings: $deviceSettings)
            }

            Section(appLanguage.ui("Optionen")) {
                Toggle(appLanguage.ui("Favorit"), isOn: $isFavorite)
                Stepper(value: $restSeconds, in: 0...300, step: 15) {
                    SettingsValueRow(title: appLanguage.ui("Pause nach Satz"), value: "\(restSeconds) s")
                }
                WeightIncrementField(kilograms: $weightIncrement, appLanguage: appLanguage)
                Picker(appLanguage.ui("Superset"), selection: $supersetGroup) {
                    Text(appLanguage.ui("Kein Superset")).tag(0)
                    Text("\(appLanguage.ui("Superset")) A").tag(1)
                    Text("\(appLanguage.ui("Superset")) B").tag(2)
                    Text("\(appLanguage.ui("Superset")) C").tag(3)
                }
            }

            Section(appLanguage.ui("Notizen")) {
                TextField(appLanguage.ui("Technik, Ziel oder Erinnerung"), text: $notes, axis: .vertical)
                    .lineLimit(2...6)
            }

            Section {
                Button(role: .destructive) {
                    store.removeExercise(exercise)
                    dismiss()
                } label: {
                    Label(appLanguage.ui("Aus Plan entfernen"), systemImage: "trash")
                }
            }
        }
        .navigationTitle(exercise.localizedName(language: appLanguage))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(appLanguage.ui("Fertig")) {
                    let weight = parsedWeightInput(weightText, fallback: exercise.sets.first?.weight ?? 0)
                    store.renameExercise(exercise, name: exerciseName)
                    store.updateExercise(exercise, target: target, setCount: setCount, reps: reps, defaultWeight: weight, metValue: metValue)
                    store.updateMuscleDistribution(exercise, shares: muscleDistribution)
                    store.updateExerciseNotes(exercise, notes: notes)
                    store.updateDevice(for: exercise, settings: deviceSettings)
                    store.updateExerciseOptions(
                        exercise,
                        restSeconds: restSeconds,
                        supersetGroup: supersetGroup == 0 ? nil : supersetGroup,
                        isFavorite: isFavorite,
                        weightIncrement: weightIncrement
                    )
                    dismiss()
                }
            }
        }
        .themedPageBackground()
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

/// Circular progress with the percentage in the middle. Replaces the 3pt bar
/// that was almost invisible and the separate percentage label next to it.
private struct ProgressRing: View {
    let progress: Double
    var size: CGFloat = 62
    var lineWidth: CGFloat = 6

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.accentColor.opacity(0.16), lineWidth: lineWidth)

            // No angular gradient here: it wraps the full turn, so its seam
            // (opaque back to translucent) sits exactly at 12 o'clock, where
            // the round line cap of the arc start overlaps it — that was the
            // pale dot at the beginning of the ring. `Color.gradient` shades
            // top-to-bottom instead and has no seam. The arc is also left out
            // entirely at 0, because a round cap on a zero-length trim still
            // paints a dot.
            if clampedProgress > 0 {
                Circle()
                    .trim(from: 0, to: clampedProgress)
                    .stroke(
                        Color.accentColor.gradient,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
            }

            Text("\(Int((progress * 100).rounded()))%")
                .font(.system(size: size * 0.26, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .frame(width: size, height: size)
        .animation(AppMotion.value, value: progress)
        .accessibilityElement()
        .accessibilityLabel("\(Int((progress * 100).rounded())) %")
    }

    private var clampedProgress: Double {
        guard progress.isFinite else { return 0 }
        return min(1, max(0, progress))
    }
}

private struct WorkoutOverviewCard: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage("gympit_trainer_enabled") private var isTrainerEnabled = false
    @AppStorage(MuscleDistributionMode.storageKey) private var muscleDistributionModeRawValue = MuscleDistributionMode.planned.rawValue
    @State private var isDistributionExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: AppLayout.cardSpacing) {
            header

            if !store.plan.isWorkoutStarted {
                // A plain HStack sizes each tile by its own text, so "Calories"
                // came out wider than "Sets". A grid splits the row evenly.
                // Before the start the counters for logged sets and calories
                // are always 0, so the tiles show what is known already.
                StatTileRow {
                    MiniStatTile(title: appLanguage.ui("Übungen"), value: "\(store.plan.exercises.count)", icon: "list.bullet")
                    MiniStatTile(title: appLanguage.ui("Dauer"), value: "≈ \(store.expectedDurationMinutes) min", icon: "timer")
                    if let lastSession = store.lastSession(ofPlanNamed: store.plan.name) {
                        MiniStatTile(title: appLanguage.ui("Zuletzt"), value: lastSession.date.relativeDayText(language: appLanguage), icon: "calendar")
                    } else {
                        MiniStatTile(title: appLanguage.ui("Sätze"), value: "\(plannedSetCount)", icon: "checklist")
                    }
                }
            }

            if !store.plan.exercises.isEmpty {
                Divider().opacity(0.5)

                Button {
                    Haptics.tap()
                    withAnimation(AppMotion.expand) { isDistributionExpanded.toggle() }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "chart.bar.fill")
                            .font(.footnote)
                            .foregroundStyle(Color.accentColor)
                        Text(appLanguage.ui("Muskelverteilung"))
                            .font(.subheadline.weight(.semibold))
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.down")
                            .font(.caption2.weight(.bold))
                            .rotationEffect(.degrees(isDistributionExpanded ? 180 : 0))
                            .foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if isDistributionExpanded {
                    MuscleDistributionView(
                        distribution: distribution,
                        showsCompletedProgress: muscleDistributionMode == .progress
                    )
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
        // No own card background: the Form section already draws one.
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .animation(AppMotion.value, value: progress)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            if store.plan.isWorkoutStarted {
                ProgressRing(progress: progress)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(store.plan.name)
                    .font(store.plan.isWorkoutStarted ? .title3.weight(.bold) : .title.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(headerSubtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                if store.plan.isWorkoutStarted {
                    WorkoutElapsedText(startDate: store.plan.workoutStartedAt)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if store.plan.isWorkoutStarted {
                Button {
                    Haptics.tap()
                    withAnimation(AppMotion.tap) { isTrainerEnabled.toggle() }
                } label: {
                    Image(systemName: "figure.run")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(isTrainerEnabled ? Color.white : Color.secondary)
                        .frame(width: 38, height: 38)
                        .background(
                            Circle().fill(
                                isTrainerEnabled
                                    ? AnyShapeStyle(Color.accentColor)
                                    : AnyShapeStyle(Color(.tertiarySystemGroupedBackground))
                            )
                        )
                }
                .buttonStyle(.pressable)
                .accessibilityLabel(
                    isTrainerEnabled
                        ? appLanguage.ui("Trainer ausschalten")
                        : appLanguage.ui("Trainer einschalten")
                )
            }
        }
    }

    private var progress: Double {
        store.plan.progressFraction
    }

    private var plannedSetCount: Int {
        store.plan.exercises.reduce(0) { $0 + $1.sets.count }
    }

    /// Progress during a workout, the main muscle groups before it.
    private var headerSubtitle: String {
        guard !store.plan.isWorkoutStarted else {
            return "\(store.plan.progressSummary(language: appLanguage)) · \(store.plan.totalCompletedSets) \(appLanguage.ui("Sätze"))"
        }

        return store.plan.muscleProgressDistribution
            .sorted { $0.plannedSets > $1.plannedSets }
            .prefix(3)
            .map { $0.category.localizedName(language: appLanguage) }
            .joined(separator: " · ")
    }

    private var muscleDistributionMode: MuscleDistributionMode {
        MuscleDistributionMode.value(for: muscleDistributionModeRawValue)
    }

    /// "Exercises" counts whole exercises, the other two readings count sets.
    private var distribution: [(category: DeviceCategory, completedSets: Double, plannedSets: Double)] {
        switch muscleDistributionMode {
        case .exercises:
            return store.plan.muscleExerciseDistribution
        case .planned, .progress:
            return store.plan.muscleProgressDistribution
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct WorkoutElapsedText: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let startDate: Date?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            HStack(spacing: 5) {
                Image(systemName: "stopwatch")
                    .font(.caption2)
                Text(timeText(at: timeline.date))
                    .font(.footnote.weight(.semibold).monospacedDigit())
                    .contentTransition(.numericText())
            }
            .foregroundStyle(Color.accentColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color.accentColor.opacity(0.12), in: Capsule())
            .padding(.top, 2)
            .accessibilityLabel("\(appLanguage.ui("Gesamtzeit")) \(timeText(at: timeline.date))")
        }
    }

    /// Beyond an hour the old `minutes:seconds` output ran up to values like
    /// `2938:43`, which nobody can read. Hours now get their own field.
    private func timeText(at date: Date) -> String {
        guard let startDate else { return "0:00" }
        let seconds = max(0, Int(date.timeIntervalSince(startDate)))
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let remainingSeconds = seconds % 60

        if hours > 0 {
            return "\(hours):\(String(format: "%02d", minutes)):\(String(format: "%02d", remainingSeconds))"
        }

        return "\(minutes):\(String(format: "%02d", remainingSeconds))"
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct TrainingSummaryCard: View {
    @EnvironmentObject private var store: WorkoutStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let session: WorkoutSession?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(appLanguage.ui("Training abgeschlossen"), systemImage: "flag.checkered")
                .font(.headline)

            LazyVGrid(columns: summaryColumns, spacing: 10) {
                TrainingSummaryMetric(title: appLanguage.ui("Volumen"), value: totalVolume.formattedWeight(unit: weightUnit), icon: "scalemass")
                TrainingSummaryMetric(title: appLanguage.ui("Sätze"), value: "\(totalSets)", icon: "checkmark.circle")
                TrainingSummaryMetric(title: appLanguage.ui("Zeit"), value: "\(durationMinutes) min", icon: "timer")
                TrainingSummaryMetric(title: appLanguage.ui("Kalorien"), value: "\(calories)", icon: "flame.fill")
                TrainingSummaryMetric(title: appLanguage.ui("Rekorde"), value: "\(recordCount)", icon: "trophy.fill")
                TrainingSummaryMetric(title: appLanguage.ui("Übungen"), value: "\(exerciseCount)", icon: "figure.strengthtraining.traditional")
            }

            Text(appLanguage.ui("Die Einheit ist gespeichert. Dein nächstes Training startet wieder offen."))
                .font(.footnote)
                .foregroundStyle(.secondary)

        }
        // The green tint is applied as the Form row's background, so the
        // section tile itself is coloured instead of a box drawn inside it.
        .padding(.vertical, 6)
    }

    private var summaryColumns: [GridItem] {
        let count = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        return Array(repeating: GridItem(.flexible(minimum: 0), spacing: 10), count: count)
    }

    private var totalVolume: Double {
        session?.totalVolume ?? store.plan.totalVolume
    }

    private var totalSets: Int {
        session?.totalSets ?? store.plan.totalCompletedSets
    }

    private var durationMinutes: Int {
        Int((session?.durationMinutes ?? 0).rounded())
    }

    private var calories: Int {
        session?.calories ?? store.plan.estimatedCalories
    }

    private var exerciseCount: Int {
        session?.exercises.count ?? store.plan.completedExercises.count
    }

    private var recordCount: Int {
        guard let session else { return 0 }
        return session.exercises.reduce(0) { partial, exercise in
            partial + recordFlags(for: exercise, in: session).filter { $0 }.count
        }
    }

    private func recordFlags(for exercise: WorkoutSessionExercise, in session: WorkoutSession) -> [Bool] {
        let previous = store.history
            .filter { $0.date < session.date }
            .compactMap { oldSession in
                oldSession.exercises.first { $0.catalogID == exercise.catalogID }
            }
        // Same rule as on the completion page.
        guard !previous.isEmpty else { return [] }

        let previousMaxWeight = previous.compactMap(\.maximumWeight).max() ?? 0
        let previousVolume = previous.map(\.volume).max() ?? 0
        let currentMaxWeight = exercise.maximumWeight ?? 0

        return [
            currentMaxWeight > previousMaxWeight && currentMaxWeight > 0,
            exercise.volume > previousVolume && exercise.volume > 0
        ]
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct TrainingSummaryMetric: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Text(value)
                .font(.headline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
        .padding(10)
        .systemSurface(Color.primary.opacity(0.055), minimum: AppLayout.compactCornerRadius)
    }
}

private struct WorkoutCompletionSummaryView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage("gympit_app_design") private var appDesignRawValue = AppDesign.ocean.rawValue
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let session: WorkoutSession

    /// One page instead of three to swipe through. The first of them was half
    /// empty while the records were hidden on the last.
    var body: some View {
        let previous = store.lastSession(ofPlanNamed: session.planName, before: session)
        let achievements = CompletionAchievement.build(for: session, history: store.history, language: appLanguage, weightUnit: weightUnit)

        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                hero(previous: previous)

                if store.hasPendingRoutineChanges {
                    RoutineUpdatePrompt()
                }

                statTiles(previous: previous)

                if !achievements.isEmpty {
                    section(title: appLanguage.ui("Neue Rekorde"), icon: "trophy.fill", tint: .orange) {
                        ForEach(achievements) { achievement in
                            CompletionRow(
                                icon: achievement.icon,
                                tint: .orange,
                                title: achievement.title,
                                subtitle: achievement.subtitle,
                                value: achievement.value
                            )
                        }
                    }
                }

                section(title: appLanguage.ui("Übungen"), icon: "dumbbell.fill", tint: currentDesign.accentColor) {
                    ForEach(session.exercises) { exercise in
                        CompletionRow(
                            title: exercise.localizedName(language: appLanguage),
                            subtitle: exerciseSubtitle(exercise),
                            value: exercise.volume > 0 ? exercise.volume.formattedWeight(unit: weightUnit) : "–"
                        )
                    }
                }

                section(title: appLanguage.ui("Highlights"), icon: "sparkles", tint: currentDesign.accentColor) {
                    CompletionRow(title: appLanguage.ui("Schwerster Satz"), subtitle: heaviestSet?.name, value: heaviestSet?.value ?? "-")
                    CompletionRow(title: appLanguage.ui("Wiederholungen"), value: "\(totalReps)")
                    CompletionRow(title: appLanguage.ui("Ø Gewicht pro Wiederholung"), value: averageWeightText)
                    CompletionRow(title: appLanguage.ui("Apple Health"), value: appleHealthStateText(for: session, store: store, language: appLanguage))
                }
            }
            .padding(18)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .background(currentDesign.pageBackground.ignoresSafeArea())
        .safeAreaInset(edge: .bottom) {
            Button {
                Haptics.tap()
                dismiss()
            } label: {
                Text(appLanguage.ui("Fertig"))
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: 620)
                    .frame(height: 52)
                    .background(currentDesign.accentColor, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.pressable)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)
            .background(currentDesign.pageBackground.ignoresSafeArea())
        }
        .tint(currentDesign.accentColor)
    }

    private func hero(previous: WorkoutSession?) -> some View {
        VStack(spacing: 6) {
            Image(systemName: "checkmark")
                .font(.system(size: 26, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background(Color.green.gradient, in: Circle())
                .padding(.bottom, 4)
                .accessibilityHidden(true)

            Text(appLanguage.ui("Training abgeschlossen"))
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            Text("\(session.planName) · \(session.date.text(language: appLanguage, time: .shortened))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Text(session.totalVolume.formattedWeight(unit: weightUnit))
                .font(.system(size: 50, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.top, 12)
            Text(appLanguage.ui("Volumen"))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if let previous {
                volumeComparison(with: previous)
                    .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 14)
    }

    /// Only an increase is coloured. A lighter day is not a mistake and should
    /// not be shown as one.
    private func volumeComparison(with previous: WorkoutSession) -> some View {
        let difference = session.totalVolume - previous.totalVolume
        let isSame = abs(difference) < 0.05
        let text = isSame
            ? appLanguage.ui("wie beim letzten Mal")
            : "\(signed(difference, text: abs(difference).formattedWeight(unit: weightUnit))) \(appLanguage.ui("zum letzten Mal"))"

        return Label(text, systemImage: isSame ? "equal" : (difference > 0 ? "arrow.up.right" : "arrow.down.right"))
            .font(.footnote.weight(.semibold))
            .monospacedDigit()
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(difference > 0 && !isSame ? Color.green.opacity(0.20) : Color.primary.opacity(0.07), in: Capsule())
    }

    private func statTiles(previous: WorkoutSession?) -> some View {
        let minutes = Int(session.durationMinutes.rounded())

        return HStack(spacing: 10) {
            CompletionStatTile(
                icon: "timer",
                value: "\(minutes) min",
                title: appLanguage.ui("Zeit"),
                difference: previous.map { differenceText(minutes - Int($0.durationMinutes.rounded())) }
            )
            CompletionStatTile(
                icon: "checklist",
                value: "\(session.totalSets)",
                title: appLanguage.ui("Sätze"),
                difference: previous.map { differenceText(session.totalSets - $0.totalSets) }
            )
            CompletionStatTile(
                icon: "flame.fill",
                value: "\(session.calories)",
                title: appLanguage.ui("Kalorien"),
                difference: previous.map { differenceText(session.calories - $0.calories) }
            )
        }
    }

    private func section<Rows: View>(
        title: String,
        icon: String,
        tint: Color,
        @ViewBuilder rows: () -> Rows
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text(title)
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(tint)
            }
            .font(.headline)
            .padding(.leading, 4)

            VStack(spacing: 0) {
                rows()
            }
            .padding(.vertical, 4)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func signed(_ difference: Double, text: String) -> String {
        "\(difference > 0 ? "+" : "−")\(text)"
    }

    private func differenceText(_ difference: Int) -> String {
        difference == 0 ? "±0" : signed(Double(difference), text: "\(abs(difference))")
    }

    private func exerciseSubtitle(_ exercise: WorkoutSessionExercise) -> String {
        let sets = "\(exercise.sets.count) \(exercise.sets.count == 1 ? appLanguage.ui("Satz") : appLanguage.ui("Sätze"))"
        // Cardio and bodyweight exercises have no weight to show.
        guard let weight = exercise.maximumWeight, weight > 0 else { return sets }
        return "\(sets) · max. \(weight.formattedWeight(unit: weightUnit))"
    }

    private var totalReps: Int {
        session.exercises.flatMap(\.sets).reduce(0) { $0 + $1.repetitions }
    }

    private var heaviestSet: (name: String, value: String)? {
        let entries = session.exercises.flatMap { exercise in exercise.sets.map { (exercise, $0) } }
        guard let best = entries.max(by: { $0.1.weightKilograms < $1.1.weightKilograms }) else { return nil }
        return (
            best.0.localizedName(language: appLanguage),
            "\(best.1.repetitions) x \(best.1.weightKilograms.formattedWeight(unit: weightUnit))"
        )
    }

    private var averageWeightText: String {
        guard totalReps > 0 else { return "-" }
        return (session.totalVolume / Double(totalReps)).formattedWeight(unit: weightUnit)
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var currentDesign: AppDesign {
        AppDesign.value(for: appDesignRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct CompletionStatTile: View {
    let icon: String
    let value: String
    let title: String
    /// Compared with the previous workout of the same routine.
    let difference: String?

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                // `Color.accentColor` ignores the chosen app colour in a sheet.
                .foregroundStyle(.tint)
                .frame(height: 16)
            Text(value)
                .font(.title2.weight(.bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            if let difference {
                Text(difference)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 6)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct CompletionRow: View {
    var icon: String?
    var tint: Color = .accentColor
    let title: String
    var subtitle: String?
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            if let icon {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                    .frame(width: 24)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            Spacer(minLength: 10)

            Text(value)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}

private struct RoutineUpdatePrompt: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(appLanguage.ui("Zur Routine hinzufügen?"), systemImage: "plus.rectangle.on.rectangle")
                .font(.subheadline.weight(.semibold))

            Text(summaryText)
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Button {
                    store.keepPendingWorkoutExercisesInRoutine()
                } label: {
                    Text(appLanguage.ui("Zur Routine hinzufügen"))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button {
                    store.discardPendingWorkoutExercisesFromRoutine()
                } label: {
                    Text(appLanguage.ui("Nur dieses Training"))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(12)
        .systemSurface(Color(.secondarySystemGroupedBackground), minimum: AppLayout.cornerRadius)
        .systemSurfaceStroke(Color(.separator).opacity(0.22), lineWidth: 0.75, minimum: AppLayout.cornerRadius)
    }

    private var summaryText: String {
        let exerciseCount = store.pendingRoutineExercises.count
        let setExerciseCount = store.pendingRoutineSetExercises.count

        if exerciseCount > 0 && setExerciseCount > 0 {
            return "\(exerciseCount) \(appLanguage.ui("neue Übungen")) · \(setExerciseCount) \(appLanguage.ui("Übungen mit neuen Sätzen"))"
        }
        if exerciseCount > 0 {
            return "\(exerciseCount) \(appLanguage.ui("neue Übungen"))"
        }
        return "\(setExerciseCount) \(appLanguage.ui("Übungen mit neuen Sätzen"))"
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct CompletionAchievement: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    var subtitle: String?
    let value: String

    static func build(for session: WorkoutSession, history: [WorkoutSession], language: AppLanguage, weightUnit: WeightUnit) -> [CompletionAchievement] {
        let previousSessions = history.filter { $0.id != session.id && $0.date < session.date }
        var achievements: [CompletionAchievement] = []

        if let previousVolume = previousSessions.map(\.totalVolume).max(),
           session.totalVolume > previousVolume,
           session.totalVolume > 0 {
            achievements.append(
                CompletionAchievement(
                    icon: "scalemass.fill",
                    title: language.ui("Neues Trainingsvolumen"),
                    value: session.totalVolume.formattedWeight(unit: weightUnit)
                )
            )
        }

        if let previousSets = previousSessions.map(\.totalSets).max(),
           session.totalSets > previousSets {
            achievements.append(
                CompletionAchievement(
                    icon: "checklist.checked",
                    title: language.ui("Meiste Sätze in einem Training"),
                    value: "\(session.totalSets)"
                )
            )
        }

        for exercise in session.exercises {
            let previous = previousSessions.compactMap { oldSession in
                oldSession.exercises.first { $0.catalogID == exercise.catalogID }
            }
            // The first time an exercise is done there is nothing to beat yet.
            guard !previous.isEmpty else { continue }

            let previousMaxWeight = previous.compactMap(\.maximumWeight).max() ?? 0
            let currentMaxWeight = exercise.maximumWeight ?? 0
            if currentMaxWeight > previousMaxWeight && currentMaxWeight > 0 {
                achievements.append(
                    CompletionAchievement(
                        icon: "trophy.fill",
                        title: exercise.localizedName(language: language),
                        subtitle: language.ui("Höchstes Gewicht"),
                        value: currentMaxWeight.formattedWeight(unit: weightUnit)
                    )
                )
            }

            let previousVolume = previous.map(\.volume).max() ?? 0
            if exercise.volume > previousVolume && exercise.volume > 0 {
                achievements.append(
                    CompletionAchievement(
                        icon: "chart.line.uptrend.xyaxis",
                        title: exercise.localizedName(language: language),
                        subtitle: language.ui("Übungsvolumen"),
                        value: exercise.volume.formattedWeight(unit: weightUnit)
                    )
                )
            }
        }

        return Array(achievements.prefix(8))
    }
}

private struct StartTrainingPrompt: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage("gympit_app_design") private var appDesignRawValue = AppDesign.ocean.rawValue
    @AppStorage("gympit_trainer_enabled") private var isTrainerEnabled = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                Haptics.success()
                withAnimation(AppMotion.expand) { store.startWorkout() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                        .accessibilityHidden(true)
                    Text(appLanguage.ui("Training starten"))
                        .font(.headline)
                        .lineLimit(1)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .systemSurface(currentDesign.accentGradient, minimum: AppLayout.compactCornerRadius)
                .shadow(color: Color.accentColor.opacity(0.35), radius: 10, y: 4)
            }
            .buttonStyle(.pressable)

            // The old label stacked an icon-and-title Label above a caption, so
            // the text ended up cramped next to the switch and truncated.
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: AppLayout.tightCornerRadius, style: .continuous)
                        .fill(Color.accentColor.opacity(0.15))
                    Image(systemName: "figure.run")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                }
                .frame(width: 32, height: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(appLanguage.ui("Trainer"))
                        .font(.subheadline.weight(.semibold))
                    Text(appLanguage.ui("Analysiert RPE, Gewicht und Wiederholungen für den nächsten Satz."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Toggle("", isOn: $isTrainerEnabled)
                    .labelsHidden()
                    .tint(Color.accentColor)
            }
            .padding(.top, 4)
        }
        // No own card background: the Form section already draws one.
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var currentDesign: AppDesign {
        AppDesign.value(for: appDesignRawValue)
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct TrainerRecommendationCard: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let exercise: Exercise
    @State private var appliedRecommendation: TrainerRecommendation?

    var body: some View {
        let recommendation = store.trainerRecommendation(for: exercise)

        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Label(appLanguage.ui("Trainer"), systemImage: "figure.run.circle.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color.accentColor)
                Spacer()
                Text(basisText(recommendation.basis))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Text(appLanguage.ui(recommendation.title))
                .font(.headline)

            HStack(spacing: 8) {
                recommendationMetric(
                    title: appLanguage.ui("Gewicht"),
                    value: weightText(recommendation.weightKilograms),
                    icon: "scalemass"
                )
                recommendationMetric(
                    title: appLanguage.ui("Wdh"),
                    value: "\(recommendation.repetitions)",
                    icon: "repeat"
                )
                recommendationMetric(
                    title: appLanguage.ui("Pause"),
                    value: "\(recommendation.restSeconds) s",
                    icon: "timer"
                )
            }

            Text(appLanguage.ui(recommendation.explanation))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            missingRPEHint(for: recommendation)

            ForEach(recommendation.detailKeys, id: \.self) { detailKey in
                Text(appLanguage.ui(detailKey))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if store.hasOpenSet(for: exercise) {
                Button {
                    if store.applyTrainerRecommendation(recommendation, to: exercise) {
                        appliedRecommendation = recommendation
                    }
                } label: {
                    Label(
                        appLanguage.ui(appliedRecommendation == recommendation ? "Empfehlung übernommen" : "Auf nächsten Satz anwenden"),
                        systemImage: appliedRecommendation == recommendation ? "checkmark.circle.fill" : "arrow.down.circle"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 6)
        .onChange(of: recommendation) { oldValue, newValue in
            if oldValue != newValue {
                appliedRecommendation = nil
            }
        }
    }

    @ViewBuilder
    private func missingRPEHint(for recommendation: TrainerRecommendation) -> some View {
        let missingCount = store.loggedSetsMissingRPE(for: exercise)

        if recommendation.requiresRPEInput || missingCount > 0 {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.orange)

                VStack(alignment: .leading, spacing: 2) {
                    Text(missingCount > 0
                         ? "\(appLanguage.ui("RPE fehlt")) (\(missingCount) \(appLanguage.ui("Sätze")))"
                         : appLanguage.ui("RPE fehlt"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.orange)
                    Text(appLanguage.ui(recommendation.missingRPEHint ?? "Tippe im Satz auf RPE und wähle einen Wert von 6 bis 10, damit der Trainer rechnen kann."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .systemSurface(Color.orange.opacity(0.12), minimum: AppLayout.compactCornerRadius)
            .systemSurfaceStroke(Color.orange.opacity(0.3), lineWidth: 1, minimum: AppLayout.compactCornerRadius)
            .accessibilityElement(children: .combine)
        }
    }

    private func recommendationMetric(title: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Label(title, systemImage: icon)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(7)
        .systemSurface(Color(.secondarySystemGroupedBackground), minimum: AppLayout.compactCornerRadius)
    }

    private func basisText(_ basis: TrainerRecommendation.Basis) -> String {
        switch basis {
        case .currentWorkout: appLanguage.ui("Aktueller Verlauf")
        case .previousWorkout: appLanguage.ui("Letztes Training")
        case .plan: appLanguage.ui("Trainingsplan")
        }
    }

    private func weightText(_ kilograms: Double) -> String {
        kilograms > 0 ? kilograms.formattedWeight(unit: weightUnit) : appLanguage.ui("Körpergewicht")
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct TrainingEndButton: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @State private var isConfirming = false

    var body: some View {
        if store.plan.isWorkoutStarted && !store.plan.exercises.isEmpty {
            Button(role: .destructive) {
                Haptics.warning()
                isConfirming = true
            } label: {
                Label(appLanguage.ui("Training beenden"), systemImage: "flag.checkered")
                    .font(.headline)
                    .foregroundStyle(Color.red)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            // Ending a workout cannot be undone and the button sits directly
            // under the exercise list, so it now asks once.
            .confirmationDialog(
                appLanguage.ui("Training beenden"),
                isPresented: $isConfirming,
                titleVisibility: .visible
            ) {
                Button(appLanguage.ui("Jetzt beenden"), role: .destructive) {
                    Haptics.success()
                    store.endWorkout()
                }
                Button(appLanguage.ui("Abbrechen"), role: .cancel) {}
            } message: {
                Text(appLanguage.ui("Die Einheit wird gespeichert und der Plan wieder auf offen gesetzt."))
            }
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct RestTimerCard: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "timer")
                .font(.title2)
                .foregroundStyle(Color.accentColor)

            VStack(alignment: .leading, spacing: 4) {
                Text(appLanguage.ui("Pause"))
                    .font(.headline)
                Text(timeText)
                    .font(.title3.bold())
                    .monospacedDigit()
            }

            Spacer()

            Button("+15") {
                store.addRestTime(15)
            }
            .buttonStyle(.bordered)

            Button {
                store.stopRestTimer()
            } label: {
                Image(systemName: "xmark")
                    .frame(width: 32, height: 32)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(appLanguage.ui("Timer stoppen"))
        }
        .padding(14)
        .systemSurface(Color.accentColor.opacity(0.12), minimum: AppLayout.cornerRadius)
        .systemSurfaceStroke(Color.accentColor.opacity(0.25), lineWidth: 1, minimum: AppLayout.cornerRadius)
    }

    private var timeText: String {
        let minutes = store.restRemainingSeconds / 60
        let seconds = store.restRemainingSeconds % 60
        return "\(minutes):\(String(format: "%02d", seconds))"
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct StickyRestTimerInset: View {
    @ObservedObject var timerState: WorkoutRestTimerState
    @AppStorage("gympit_app_design") private var appDesignRawValue = AppDesign.ocean.rawValue

    var body: some View {
        if timerState.remainingSeconds > 0 {
            StickyRestTimerBar(remainingSeconds: timerState.remainingSeconds)
                .padding(.horizontal, 12)
                .padding(.bottom, 8)
                .background(currentDesign.pageBackground)
        }
    }

    private var currentDesign: AppDesign {
        AppDesign.value(for: appDesignRawValue)
    }
}

private struct StickyRestTimerBar: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let remainingSeconds: Int

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color.orange.opacity(0.22), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: remainingFraction)
                    .stroke(Color.orange, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: "pause.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.orange)
            }
            .frame(width: 30, height: 30)
            .animation(.linear(duration: 0.9), value: remainingSeconds)

            VStack(alignment: .leading, spacing: 0) {
                Text(appLanguage.ui("Pause"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(timeText)
                    .font(.title3.monospacedDigit().weight(.bold))
                    .foregroundStyle(.orange)
                    .contentTransition(.numericText(countsDown: true))
            }

            Spacer()

            Button {
                Haptics.tap()
                store.addRestTime(15)
            } label: {
                Text("+15")
                    .font(.footnote.weight(.bold))
                    .frame(width: 48, height: 36)
                    .systemSurface(Color.primary.opacity(0.07), minimum: AppLayout.compactCornerRadius)
            }
            .buttonStyle(.pressable)

            Button {
                Haptics.tap()
                store.stopRestTimer()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 36)
                    .systemSurface(Color.orange, minimum: AppLayout.compactCornerRadius)
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(appLanguage.ui("Pause überspringen"))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .systemSurface(.regularMaterial, minimum: AppLayout.cornerRadius)
        .systemSurfaceStroke(Color.orange.opacity(0.28), lineWidth: 1, minimum: AppLayout.cornerRadius)
        .shadow(color: Color.black.opacity(0.12), radius: 8, y: 3)
    }

    /// The ring drains as the pause runs out. Without a reference length the
    /// bar only ever showed a number; 90s is the app's default rest time.
    private var remainingFraction: CGFloat {
        let reference = max(remainingSeconds, store.plan.profile.defaultRestSeconds)
        guard reference > 0 else { return 0 }
        return CGFloat(remainingSeconds) / CGFloat(reference)
    }

    private var timeText: String {
        let minutes = remainingSeconds / 60
        let seconds = remainingSeconds % 60
        return "\(minutes):\(String(format: "%02d", seconds))"
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct PreviousPerformanceView: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let exercise: Exercise

    var body: some View {
        if let previous = store.previousSessionExercise(for: exercise) {
            VStack(spacing: 6) {
                StatTile(title: appLanguage.ui("Letztes Mal"), value: previous.bestSetDescription, icon: "clock")
                StatTile(title: appLanguage.ui("Volumen"), value: previous.volume.formattedWeight(unit: weightUnit), icon: "scalemass")
                StatTile(title: appLanguage.ui("Zuletzt erhöht"), value: lastIncreaseText, icon: "arrow.up.circle")
                StatTile(title: appLanguage.ui("Rekord"), value: recordText, icon: "trophy")
            }
        } else {
            InfoRow(
                icon: "sparkles",
                title: appLanguage.ui("Erstes Mal in der Historie"),
                subtitle: appLanguage.ui("Nach dem Abschluss siehst du hier deine letzte Leistung und Rekorde.")
            )
        }
    }

    private var recordText: String {
        guard let best = store.bestWeight(for: exercise) else { return "-" }
        return best.formattedWeight(unit: weightUnit)
    }

    private var lastIncreaseText: String {
        guard let increase = store.lastWeightIncrease(for: exercise) else {
            return appLanguage.ui("Noch nicht")
        }

        let date = increase.date.formatted(
            .dateTime
                .day(.twoDigits)
                .month(.twoDigits)
                .year(.twoDigits)
                .locale(Locale(identifier: appLanguage.localeIdentifier))
        )
        return "\(date) · \(increase.weight.formattedWeight(unit: weightUnit))"
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct ExerciseRecordsView: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let exercise: Exercise
    @State private var scale: RecordTimeScale = .ninetyDays
    @State private var chartMetric: ExerciseChartMetric = .maxWeight
    @State private var selectedChartDate: Date?
    @State private var isEditingExercise = false

    var body: some View {
        // Read once per redraw. The chart asks for them for every single mark.
        let trendPoints = self.trendPoints
        let selectedTrendPoint = selectedTrendPoint(in: trendPoints)

        List {
            ExerciseDetailArtwork(exercise: currentExercise)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            Section(appLanguage.ui("Rekorde")) {
                ForEach(store.recordSummaries(for: currentExercise)) { record in
                    HStack(spacing: 12) {
                        Image(systemName: record.metric.iconName)
                            .foregroundStyle(.yellow)
                            .frame(width: 24)
                        Text(appLanguage.ui(record.metric.rawValue))
                        Spacer()
                        Text(valueText(for: record))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                    }
                }

            }

            Section {
                HStack(spacing: 12) {
                    Image(systemName: "clock.arrow.circlepath")
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(appLanguage.ui("Letztes Gewicht"))
                        Text(latestWeightUsageText)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
            }

            Section {
                Picker(appLanguage.ui("Zeitraum"), selection: $scale) {
                    ForEach(RecordTimeScale.allCases) { scale in
                        Text(appLanguage.ui(scale.rawValue)).tag(scale)
                    }
                }
                .pickerStyle(.segmented)

                Picker(appLanguage.ui("Wert"), selection: $chartMetric) {
                    ForEach(ExerciseChartMetric.allCases) { metric in
                        Text(appLanguage.ui(metric.rawValue)).tag(metric)
                    }
                }
                .pickerStyle(.segmented)

                if trendPoints.isEmpty {
                    Text(appLanguage.ui("Noch kein Verlauf für diese Übung."))
                        .foregroundStyle(.secondary)
                } else {
                    Chart(trendPoints) { point in
                        LineMark(
                            x: .value("Datum", point.date),
                            y: .value(appLanguage.ui(chartMetric.rawValue), chartMetric.value(for: point))
                        )
                        .foregroundStyle(Color.accentColor)

                        // Above a handful of sessions the dots merge into a
                        // thick band; the line alone reads better then.
                        if trendPoints.count <= 12 {
                            PointMark(
                                x: .value("Datum", point.date),
                                y: .value(appLanguage.ui(chartMetric.rawValue), chartMetric.value(for: point))
                            )
                            .foregroundStyle(Color.accentColor)
                        }

                        if point.id == selectedTrendPoint?.id {
                            RuleMark(x: .value("Auswahl", point.date))
                                .foregroundStyle(Color.secondary.opacity(0.55))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))

                            PointMark(
                                x: .value("Datum", point.date),
                                y: .value(appLanguage.ui(chartMetric.rawValue), chartMetric.value(for: point))
                            )
                            .foregroundStyle(Color.accentColor)
                            .symbolSize(90)
                            .annotation(position: .top, spacing: 10) {
                                ChartSelectionLabel(
                                    date: point.date,
                                    value: chartValueText(for: point),
                                    language: appLanguage
                                )
                            }
                        }
                    }
                    .frame(height: 220)
                    .chartYAxisLabel(appLanguage.ui(chartMetric.rawValue))
                    .chartXSelection(value: $selectedChartDate)
                }
            } header: {
                Text(appLanguage.ui("Diagramm"))
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(appLanguage.ui(chartMetric.footerText))
                    Text(appLanguage.ui("Tippe oder streiche über das Diagramm, um einzelne Werte anzuzeigen."))
                }
            }
        }
        .navigationTitle(exercise.localizedName(language: appLanguage))
        .navigationBarTitleDisplayMode(.inline)
        .themedPageBackground()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                // Only offered while the exercise is really part of the open
                // routine. Coming here from the history, the same screen can
                // show an exercise that no plan contains any more — there
                // would be nothing to write the change back to.
                if planExercise != nil {
                    Button {
                        Haptics.tap()
                        isEditingExercise = true
                    } label: {
                        Label(appLanguage.ui("Bearbeiten"), systemImage: "slider.horizontal.3")
                    }
                    .accessibilityLabel(appLanguage.ui("Übung bearbeiten"))
                }
            }
        }
        .navigationDestination(isPresented: $isEditingExercise) {
            if let planExercise {
                ExercisePlanEditor(exercise: planExercise)
            }
        }
        .onChange(of: scale) { _, _ in selectedChartDate = nil }
        .onChange(of: chartMetric) { _, _ in selectedChartDate = nil }
    }

    private var planExercise: Exercise? {
        store.plan.exercises.first { $0.id == exercise.id }
    }

    private var currentExercise: Exercise {
        planExercise ?? exercise
    }

    private var trendPoints: [ExerciseTrendPoint] {
        store.trendPoints(for: currentExercise, scale: scale)
    }

    private func selectedTrendPoint(in points: [ExerciseTrendPoint]) -> ExerciseTrendPoint? {
        guard let selectedChartDate else { return nil }
        return points.min {
            abs($0.date.timeIntervalSince(selectedChartDate)) < abs($1.date.timeIntervalSince(selectedChartDate))
        }
    }

    private func chartValueText(for point: ExerciseTrendPoint) -> String {
        chartMetric.value(for: point).formattedWeight(unit: weightUnit)
    }

    private func valueText(for record: ExerciseRecordSummary) -> String {
        guard let value = record.value else { return "-" }
        switch record.metric {
        case .setVolume, .sessionVolume:
            return value.formattedWeight(unit: weightUnit)
        case .maxWeight, .estimatedOneRepMax:
            return value.formattedWeight(unit: weightUnit)
        }
    }

    private var latestWeightUsageText: String {
        guard let usage = store.latestWeightUsage(for: currentExercise) else {
            return appLanguage.ui("Noch nicht")
        }

        let usageCount: String
        switch usage.consecutiveWorkouts {
        case 1:
            usageCount = appLanguage.ui("im letzten Training")
        default:
            usageCount = String(format: appLanguage.ui("seit %d Trainings"), usage.consecutiveWorkouts)
        }
        return "\(usage.weight.formattedWeight(unit: weightUnit)) · \(usageCount)"
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct ChartSelectionLabel: View {
    let date: Date
    let value: String
    let language: AppLanguage

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.caption.weight(.bold))
                .monospacedDigit()
            Text(date.formatted(
                .dateTime
                    .day(.twoDigits)
                    .month(.twoDigits)
                    .year(.twoDigits)
                    .locale(Locale(identifier: language.localeIdentifier))
            ))
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        // A translucent material let the chart's line and gradient shine
        // through, which made the selected value hard to read. Solid now.
        .background(
            RoundedRectangle(cornerRadius: AppLayout.tightCornerRadius, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .systemSurfaceStroke(Color(.separator).opacity(0.35), lineWidth: 0.75, minimum: AppLayout.tightCornerRadius)
        .shadow(color: Color.black.opacity(0.18), radius: 5, y: 2)
    }
}

private enum ExerciseChartMetric: String, CaseIterable, Identifiable {
    case maxWeight = "Gewicht"
    case setVolume = "Satzvolumen"
    case sessionVolume = "Sitzungsvolumen"

    var id: String { rawValue }

    func value(for point: ExerciseTrendPoint) -> Double {
        switch self {
        case .maxWeight: point.maxWeight
        case .setVolume: point.bestSetVolume
        case .sessionVolume: point.volume
        }
    }

    var footerText: String {
        switch self {
        case .maxWeight:
            "Das Diagramm zeigt das höchste Gewicht pro Training."
        case .setVolume:
            "Das Diagramm zeigt das beste Satzvolumen pro Training."
        case .sessionVolume:
            "Das Diagramm zeigt das Sitzungsvolumen pro Training."
        }
    }
}

private struct ExerciseNotesView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let exercise: Exercise

    @State private var notes: String

    init(exercise: Exercise) {
        self.exercise = exercise
        _notes = State(initialValue: exercise.notes)
    }

    var body: some View {
        Form {
            Section(appLanguage.ui("Übungsnotiz")) {
                TextField(appLanguage.ui("Technik, Gefühl, Schmerzen, Ziel"), text: $notes, axis: .vertical)
                    .lineLimit(5...10)
            }

            if let previous = store.previousSessionExercise(for: exercise), !previous.notes.isEmpty {
                Section(appLanguage.ui("Letzte Notiz")) {
                    Text(previous.notes)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(exercise.localizedName(language: appLanguage))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(appLanguage.ui("Fertig")) {
                    store.updateExerciseNotes(exercise, notes: notes)
                    dismiss()
                }
            }
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private enum ExerciseImageLoader {
    static func image(named name: String) -> UIImage? {
        image(named: name, subdirectory: "ExerciseDetailImages")
    }

    static func detailImage(named name: String) -> UIImage? {
        image(named: name, subdirectory: "ExerciseDetailImages")
    }

    /// Same image with its uniform borders cropped away. Result is cached
    /// because the pixel scan runs on the main thread while a row is built.
    static func trimmedDetailImage(named name: String) -> UIImage? {
        if let cached = trimmedCache[name] {
            return cached
        }

        guard let original = detailImage(named: name) else { return nil }
        let trimmed = trimmingUniformBorder(of: original) ?? original
        trimmedCache[name] = trimmed
        return trimmed
    }

    private static var trimmedCache: [String: UIImage] = [:]

    /// Crops away frame-like borders of a single flat colour. The assets nest
    /// two of them (grey margin, then white card), so the scan repeats until
    /// the picture stops shrinking.
    private static func trimmingUniformBorder(of image: UIImage) -> UIImage? {
        guard var cgImage = image.cgImage else { return nil }

        for _ in 0..<4 {
            guard let box = contentBounds(of: cgImage),
                  box.width > 0, box.height > 0,
                  box.width < cgImage.width || box.height < cgImage.height,
                  let cropped = cgImage.cropping(to: CGRect(x: box.minX, y: box.minY, width: box.width, height: box.height))
            else { break }

            cgImage = cropped
        }

        guard cgImage !== image.cgImage else { return nil }
        return UIImage(cgImage: cgImage, scale: image.scale, orientation: image.imageOrientation)
    }

    /// Bounding box of everything that differs from the top-left pixel, plus a
    /// small margin so the drawing does not touch the edge.
    ///
    /// Measured on a downscaled copy. The borders are wide flat areas, so
    /// finding their edge to the exact pixel is not worth scanning half a
    /// million of them on the main thread while a screen is being built — the
    /// box is widened by one sample step afterwards to make up for it.
    private static func contentBounds(of cgImage: CGImage) -> (minX: Int, minY: Int, width: Int, height: Int)? {
        let width = cgImage.width
        let height = cgImage.height
        guard width > 8, height > 8 else { return nil }

        let sampleLimit = 128
        let step = max(1, (max(width, height) + sampleLimit - 1) / sampleLimit)
        let sampleWidth = max(1, width / step)
        let sampleHeight = max(1, height / step)
        let bytesPerRow = sampleWidth * 4
        var pixels = [UInt8](repeating: 0, count: bytesPerRow * sampleHeight)

        guard let context = CGContext(
            data: &pixels,
            width: sampleWidth,
            height: sampleHeight,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        context.interpolationQuality = .low
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: sampleWidth, height: sampleHeight))

        let backgroundRed = pixels[0]
        let backgroundGreen = pixels[1]
        let backgroundBlue = pixels[2]
        let tolerance: Int = 12

        var minX = sampleWidth, minY = sampleHeight, maxX = -1, maxY = -1

        for y in 0..<sampleHeight {
            let rowStart = y * bytesPerRow
            for x in 0..<sampleWidth {
                let offset = rowStart + x * 4
                let differs =
                    abs(Int(pixels[offset]) - Int(backgroundRed)) > tolerance ||
                    abs(Int(pixels[offset + 1]) - Int(backgroundGreen)) > tolerance ||
                    abs(Int(pixels[offset + 2]) - Int(backgroundBlue)) > tolerance

                if differs {
                    if x < minX { minX = x }
                    if x > maxX { maxX = x }
                    if y < minY { minY = y }
                    if y > maxY { maxY = y }
                }
            }
        }

        guard maxX >= minX, maxY >= minY else { return nil }

        // Back to full resolution, then outwards by one sample step so the
        // rounding of the small copy can never cut into the drawing.
        let padding = step + max(2, min(width, height) / 100)
        let paddedMinX = max(0, minX * step - padding)
        let paddedMinY = max(0, minY * step - padding)
        let paddedMaxX = min(width - 1, (maxX + 1) * step - 1 + padding)
        let paddedMaxY = min(height - 1, (maxY + 1) * step - 1 + padding)

        return (paddedMinX, paddedMinY, paddedMaxX - paddedMinX + 1, paddedMaxY - paddedMinY + 1)
    }

    private static func image(named name: String, subdirectory: String) -> UIImage? {
        if let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: subdirectory),
           let bundledImage = UIImage(contentsOfFile: url.path) {
            return bundledImage
        }

        return UIImage(named: name)
    }
}

/// The bundled exercise PNGs carry their own border baked in: a grey outer
/// margin around a white rounded card, with the drawing inset inside that. On
/// screen it read as a frame around a small picture. `trimmedDetailImage`
/// crops those uniform borders away so the drawing itself fills the space.
private struct ExerciseDetailArtwork: View {
    let exercise: Exercise

    var body: some View {
        if let imageName, let image = ExerciseImageLoader.trimmedDetailImage(named: imageName) {
            Image(uiImage: image)
                .resizable()
                .renderingMode(.original)
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .frame(height: 230)
        }
    }

    private var imageName: String? {
        guard exercise.iconName.hasPrefix("exercise.") else { return nil }
        let id = String(exercise.iconName.dropFirst("exercise.".count))
        return "exercise_\(id.replacingOccurrences(of: "-", with: "_"))"
    }
}

private struct ExerciseArtwork: View {
    let category: DeviceCategory
    var size: CGFloat = 46

    var body: some View {
        MuscleGroupArtwork(category: category, size: size)
            .frame(width: size, height: size)
            .systemSurface(groupBackground)
    }

    private var groupBackground: LinearGradient {
        LinearGradient(
            colors: [foreground.opacity(0.24), foreground.opacity(0.10)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var foreground: Color {
        switch category {
        case .chest: Color.red
        case .back: Color.blue
        case .shoulders: Color.purple
        case .legs: Color.green
        case .arms: Color.orange
        case .core: Color.teal
        case .cardio: Color.pink
        case .freeWeights: Color.indigo
        }
    }
}

private struct MuscleGroupArtwork: View {
    let category: DeviceCategory
    let size: CGFloat

    var body: some View {
        Image(systemName: iconName)
            .symbolRenderingMode(.hierarchical)
            .font(.system(size: iconSize, weight: .bold))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityHidden(true)
    }

    private var iconSize: CGFloat {
        // Without the surrounding stroke the symbol can use the full tile.
        switch category {
        case .arms, .freeWeights:
            size * 0.60
        default:
            size * 0.64
        }
    }

    private var iconName: String {
        switch category {
        case .chest:
            "figure.strengthtraining.traditional"
        case .back:
            "figure.rower"
        case .shoulders:
            "figure.arms.open"
        case .legs:
            "figure.strengthtraining.functional"
        case .arms:
            "dumbbell.fill"
        case .core:
            "figure.core.training"
        case .cardio:
            "heart.fill"
        case .freeWeights:
            "scalemass.fill"
        }
    }

    private var color: Color {
        switch category {
        case .chest: .red
        case .back: .blue
        case .shoulders: .purple
        case .legs: .green
        case .arms: .orange
        case .core: .teal
        case .cardio: .pink
        case .freeWeights: .indigo
        }
    }
}

private enum ActiveExerciseDestination: Hashable, Identifiable {
    case overview
    case notes
    case deviceSettings

    var id: Self { self }
}

private struct ActiveExerciseCard: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let exercise: Exercise
    @State private var destination: ActiveExerciseDestination?
    @State private var isPreviousPerformanceExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                Haptics.tap()
                destination = .overview
            } label: {
                HStack(alignment: .top, spacing: 12) {
                    ExerciseArtwork(category: exercise.category, size: 46)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(appLanguage.ui("Aktuell"))
                            .statusPill(Color.accentColor)

                        Text(exercise.localizedName(language: appLanguage))
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.85)

                        HStack(spacing: 6) {
                            Text(exercise.target)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                            if !exercise.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Image(systemName: "note.text")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .accessibilityLabel(appLanguage.ui("Notiz vorhanden"))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .padding(.top, 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityLabel("\(exercise.localizedName(language: appLanguage)) \(appLanguage.ui("Übersicht öffnen"))")

            HStack(spacing: 8) {
                WeightBadge(title: "Max", value: exercise.maximumWeight)
                WeightBadge(title: "1RM", value: exercise.estimatedOneRepMax)
            }

            ExerciseBadges(exercise: exercise)

            DeviceSummary(device: exercise.device)

            Button {
                Haptics.tap()
                withAnimation(AppMotion.expand) {
                    isPreviousPerformanceExpanded.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "clock.arrow.circlepath")
                    Text(appLanguage.ui("Vorherige Leistung"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.bold))
                        .rotationEffect(.degrees(isPreviousPerformanceExpanded ? 180 : 0))
                        .foregroundStyle(.secondary)
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isPreviousPerformanceExpanded {
                PreviousPerformanceView(exercise: exercise)
                    .padding(.top, 2)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            VStack(spacing: 7) {
                ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                    SetRow(exercise: exercise, set: set, index: index + 1)
                }

                Button {
                    Haptics.tap()
                    withAnimation(AppMotion.expand) { store.addSet(to: exercise) }
                } label: {
                    Label(appLanguage.ui("Satz hinzufügen"), systemImage: "plus")
                        .font(.footnote.weight(.semibold))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .foregroundStyle(Color.accentColor)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppLayout.compactCornerRadius, style: .continuous)
                                .strokeBorder(Color.accentColor.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                        )
                }
                .buttonStyle(.pressable)
            }

            exerciseActionButtons
        }
        // No own card background: the Form section already draws one. The
        // "Aktuell" pill at the top marks this as the exercise in progress.
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .navigationDestination(item: $destination) { destination in
            switch destination {
            case .overview:
                ExerciseRecordsView(exercise: exercise)
            case .notes:
                ExerciseNotesView(exercise: exercise)
            case .deviceSettings:
                DeviceExerciseEditorView(exercise: exercise)
            }
        }
    }

    private var exerciseActionButtons: some View {
        HStack(spacing: 8) {
            CardActionButton(title: appLanguage.ui("Notiz"), icon: "note.text") {
                destination = .notes
            }
            CardActionButton(title: appLanguage.ui("Gerät"), icon: "slider.horizontal.3") {
                destination = .deviceSettings
            }
            .accessibilityLabel(appLanguage.ui("Geräteeinstellungen"))
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

/// Secondary action inside a card. The old `.bordered` buttons were filled with
/// the accent colour and drew more attention than the sets above them.
private struct CardActionButton: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Label(title, systemImage: icon)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .systemSurface(Color.primary.opacity(0.05), minimum: AppLayout.compactCornerRadius)
        }
        .buttonStyle(.pressable)
    }
}

private struct ExerciseRow: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let exercise: Exercise
    let onSelect: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            onSelect()
        } label: {
            HStack(spacing: 12) {
                ExerciseArtwork(category: exercise.category, size: 44)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(exercise.localizedName(language: appLanguage))
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                        if exercise.isFavorite {
                            Image(systemName: "star.fill")
                                .font(.caption2)
                                .foregroundStyle(.yellow)
                        }
                    }
                    HStack(spacing: 6) {
                        Text(exercise.target)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if let group = exercise.supersetGroup {
                            Text("\(appLanguage.ui("Superset")) \(groupLabel(group))")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .trailing, spacing: 2) {
                    Text(appLanguage.ui("Nächster Satz"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(nextWeightText)
                        .font(.callout.weight(.bold))
                        .monospacedDigit()
                }
                .fixedSize(horizontal: true, vertical: false)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .buttonStyle(.pressable)
        .accessibilityLabel("\(exercise.localizedName(language: appLanguage)) \(appLanguage.ui("auswählen"))")
    }

    private var nextWeightText: String {
        guard let nextPlannedWeight else { return "–" }
        return nextPlannedWeight.formattedWeight(unit: WeightUnit.value(for: weightUnitRawValue))
    }

    private func groupLabel(_ group: Int) -> String {
        ["A", "B", "C"].indices.contains(group - 1) ? ["A", "B", "C"][group - 1] : "\(group)"
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var nextPlannedWeight: Double? {
        (exercise.sets.first { !$0.isLogged } ?? exercise.sets.first)?.weight
    }
}

private struct CompletedExerciseRow: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let exercise: Exercise
    @State private var destination: ActiveExerciseDestination?
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Button {
                withAnimation(.snappy(duration: 0.18)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 10) {
                    ExerciseArtwork(category: exercise.category, size: 34)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(exercise.localizedName(language: appLanguage))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Text(summaryText)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    Image(systemName: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.green)
                        .accessibilityHidden(true)

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(exercise.localizedName(language: appLanguage)) \(appLanguage.ui(isExpanded ? "zuklappen" : "bearbeiten"))")

            if isExpanded {
                VStack(spacing: 7) {
                    ForEach(Array(exercise.sets.enumerated()), id: \.element.id) { index, set in
                        SetRow(exercise: exercise, set: set, index: index + 1)
                    }

                    Button {
                        Haptics.tap()
                        withAnimation(AppMotion.expand) {
                            store.addSet(to: exercise, isLogged: true, keepExerciseCompleted: true)
                        }
                    } label: {
                        Label(appLanguage.ui("Satz hinzufügen"), systemImage: "plus")
                            .font(.footnote.weight(.semibold))
                            .lineLimit(1)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .foregroundStyle(Color.accentColor)
                            .overlay(
                                RoundedRectangle(cornerRadius: AppLayout.compactCornerRadius, style: .continuous)
                                    .strokeBorder(Color.accentColor.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            )
                    }
                    .buttonStyle(.pressable)
                }

                completedActionButtons
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .navigationDestination(item: $destination) { destination in
            switch destination {
            case .overview:
                ExerciseRecordsView(exercise: exercise)
            case .notes:
                ExerciseNotesView(exercise: exercise)
            case .deviceSettings:
                DeviceExerciseEditorView(exercise: exercise)
            }
        }
    }

    private var summaryText: String {
        let maxText = exercise.maximumWeight.map { "Max \($0.formattedWeight(unit: weightUnit))" } ?? "Max -"
        return "\(exercise.completedSetsCount) \(appLanguage.ui("Sätze")) · \(maxText)"
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }

    private var completedActionButtons: some View {
        HStack(spacing: 8) {
            CardActionButton(title: appLanguage.ui("Notiz"), icon: "note.text") {
                destination = .notes
            }
            CardActionButton(title: appLanguage.ui("Gerät"), icon: "slider.horizontal.3") {
                destination = .deviceSettings
            }
            .accessibilityLabel(appLanguage.ui("Geräteeinstellungen"))
        }
    }
}

private struct SetRow: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let exercise: Exercise
    let set: ExerciseSet
    var index: Int = 0

    private enum FocusedField: Hashable {
        case reps
        case weight
    }

    @State private var repsText: String = ""
    @State private var weightText: String = ""
    @State private var setType: WorkoutSetType = .normal
    @State private var rpe: Int?
    @FocusState private var focusedField: FocusedField?

    var body: some View {
        let recordFlags = store.personalRecordFlags(for: set, in: exercise)

        HStack(spacing: 6) {
            // Set number and type share one control: the number is what you
            // look for, the type letter only matters when it is not "normal".
            Menu {
                ForEach(WorkoutSetType.allCases) { type in
                    Button(type.title) {
                        setType = type
                        commit(isLogged: currentLoggedState)
                    }
                }
            } label: {
                VStack(spacing: 0) {
                    Text(index > 0 ? "\(index)" : "–")
                        .font(.subheadline.weight(.bold))
                        .monospacedDigit()
                    // "A" (working set) is the default and was printed under
                    // every single row. Only the exceptions are worth showing.
                    if setType != .normal {
                        Text(setType.shortTitle)
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(Color.accentColor)
                    }
                }
                .frame(width: 30, height: AppLayout.minimumTapTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(appLanguage.ui("Satz")) \(index) · \(setType.title)")

            Button {
                let willLog = !currentLoggedState
                if willLog {
                    Haptics.log()
                } else {
                    Haptics.tap()
                }
                // Deliberately no `withAnimation` around the store write. It
                // animated the whole training screen, and every visible set row
                // recomputed its personal-record flags — which walk the full
                // history — on each frame of that animation.
                commit(isLogged: willLog)
            } label: {
                ZStack {
                    Circle()
                        .strokeBorder(set.isLogged ? Color.clear : Color.secondary.opacity(0.5), lineWidth: 1.8)
                        .background(Circle().fill(set.isLogged ? Color.green : Color.clear))
                        .frame(width: 26, height: 26)

                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(.white)
                        .opacity(set.isLogged ? 1 : 0)
                        .scaleEffect(set.isLogged ? 1 : 0.4)
                }
                .frame(width: 38, height: AppLayout.minimumTapTarget)
                .contentShape(Rectangle())
                .animation(AppMotion.tap, value: set.isLogged)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(set.isLogged ? appLanguage.ui("Erfasst") : appLanguage.ui("Offen"))

            FocusedSetInputField(
                title: appLanguage.ui("Wdh"),
                text: $repsText,
                width: 34,
                keyboardType: .numberPad,
                focusedField: $focusedField,
                focusValue: .reps,
                isCompact: true
            ) {
                commit(isLogged: currentLoggedState)
            }

            FocusedSetInputField(
                title: weightUnit.symbol,
                text: $weightText,
                width: 52,
                keyboardType: .decimalPad,
                focusedField: $focusedField,
                focusValue: .weight,
                showsIncreaseHint: exercise.shouldIncreaseWeightNextTime,
                isCompact: true
            ) {
                commit(isLogged: currentLoggedState)
            }

            Spacer(minLength: 0)

            if recordFlags.hasAny {
                Image(systemName: "trophy.fill")
                    .font(.caption)
                    .foregroundStyle(.yellow)
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityLabel("PR")
            }

            Menu {
                Button(appLanguage.ui("Keine RPE")) {
                    rpe = nil
                    commit(isLogged: currentLoggedState)
                }
                ForEach(6...10, id: \.self) { value in
                    Button("RPE \(value)") {
                        rpe = value
                        commit(isLogged: true)
                    }
                }
            } label: {
                Text(rpe.map { "\($0)" } ?? "RPE")
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(rpe == nil ? .secondary : Color.accentColor)
                    .frame(width: 40, height: 34)
                    .background(
                        RoundedRectangle(cornerRadius: AppLayout.tightCornerRadius, style: .continuous)
                            .fill(rpe == nil ? Color.primary.opacity(0.05) : Color.accentColor.opacity(0.14))
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(rpe.map { "RPE \($0)" } ?? appLanguage.ui("Keine RPE"))
        }
        .padding(.horizontal, 6)
        .frame(height: AppLayout.minimumTapTarget + 8)
        .background(
            RoundedRectangle(cornerRadius: AppLayout.compactCornerRadius, style: .continuous)
                .fill(set.isLogged ? Color.green.opacity(0.10) : Color.primary.opacity(0.03))
        )
        .systemSurfaceStroke(strokeColor(recordFlags: recordFlags), lineWidth: recordFlags.hasAny ? 1 : 0.75, minimum: AppLayout.compactCornerRadius)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .onAppear {
            syncFields(from: set)
        }
        .onDisappear {
            commit(isLogged: currentLoggedState)
        }
        .onChange(of: focusedField) { oldValue, newValue in
            if oldValue != nil, oldValue != newValue {
                commit(isLogged: currentLoggedState)
            }
        }
        .onChange(of: set) { _, newSet in
            guard focusedField == nil else { return }
            syncFields(from: newSet)
        }
    }

    /// Takes the flags the body already computed. Recomputing them here meant
    /// walking the workout history a second time for every row.
    private func strokeColor(recordFlags: PersonalRecordFlags) -> Color {
        if recordFlags.hasAny {
            return Color.yellow.opacity(0.45)
        }

        return set.isLogged ? Color.green.opacity(0.30) : Color(.separator).opacity(0.22)
    }

    private func commit(isLogged: Bool) {
        let reps = Int(repsText) ?? set.reps
        let normalizedWeight = weightText.replacingOccurrences(of: ",", with: ".")
        let displayWeight = Double(normalizedWeight)
        let weight = displayWeight.map { weightUnit.kilograms(fromDisplayValue: $0) } ?? set.weight
        store.updateSet(set, in: exercise, type: setType, reps: reps, weight: weight, rpe: rpe, isLogged: isLogged)
    }

    private var currentLoggedState: Bool {
        store.plan.exercises
            .first(where: { $0.id == exercise.id })?
            .sets.first(where: { $0.id == set.id })?
            .isLogged ?? set.isLogged
    }

    private func syncFields(from set: ExerciseSet) {
        repsText = String(set.reps)
        weightText = formatted(set.weight)
        setType = set.type
        rpe = set.rpe
    }

    private func formatted(_ value: Double) -> String {
        formattedWeightInput(value, unit: weightUnit)
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct FocusedSetInputField<FocusValue: Hashable>: View {
    let title: String
    @Binding var text: String
    let width: CGFloat
    let keyboardType: UIKeyboardType
    @FocusState.Binding var focusedField: FocusValue?
    let focusValue: FocusValue
    var showsIncreaseHint = false
    var isCompact = false
    let onSubmit: () -> Void

    var body: some View {
        HStack(spacing: isCompact ? 3 : 4) {
            HStack(spacing: 2) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                if showsIncreaseHint {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.caption2)
                        .foregroundStyle(Color.accentColor)
                }
            }
            .fixedSize(horizontal: true, vertical: false)

            TextField(title, text: $text)
                .keyboardType(keyboardType)
                .textFieldStyle(.plain)
                .submitLabel(.done)
                // The number is the content; the unit next to it is only a hint.
                .font(.callout.weight(.semibold).monospacedDigit())
                .multilineTextAlignment(.trailing)
                .frame(width: width)
                .focused($focusedField, equals: focusValue)
                .onSubmit(onSubmit)
        }
        .padding(.horizontal, isCompact ? 7 : 8)
        .padding(.vertical, isCompact ? 4 : 7)
        .frame(height: isCompact ? 38 : AppLayout.minimumTapTarget)
        .standardFieldFrame(cornerRadius: isCompact ? AppLayout.tightCornerRadius : AppLayout.compactCornerRadius)
        .overlay(
            RoundedRectangle(cornerRadius: isCompact ? AppLayout.tightCornerRadius : AppLayout.compactCornerRadius, style: .continuous)
                .stroke(Color.accentColor, lineWidth: focusedField == focusValue ? 1.6 : 0)
        )
        .animation(AppMotion.tap, value: focusedField == focusValue)
        // The entire field is the tap target, not only the narrow text area.
        .contentShape(Rectangle())
        .simultaneousGesture(setFieldTapGesture { focusedField = focusValue })
        .onChange(of: focusedField) { _, newValue in
            guard newValue == focusValue else { return }
            selectAllTextWhenFocused()
        }
    }
}

private struct SetInputField: View {
    let title: String
    @Binding var text: String
    let width: CGFloat
    let keyboardType: UIKeyboardType
    var showsIncreaseHint = false
    var isCompact = false
    let onSubmit: () -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        content
            .padding(.horizontal, isCompact ? 6 : 8)
            .padding(.vertical, isCompact ? 4 : 7)
            .frame(minHeight: AppLayout.minimumTapTarget)
            .standardFieldFrame(cornerRadius: isCompact ? AppLayout.compactCornerRadius : AppLayout.cornerRadius)
            // The entire field is the tap target, not only the narrow text area.
            .contentShape(Rectangle())
            .simultaneousGesture(setFieldTapGesture { isFocused = true })
            .onChange(of: isFocused) { _, newValue in
                guard newValue else { return }
                selectAllTextWhenFocused()
            }
    }

    private var content: some View {
        HStack(spacing: isCompact ? 3 : 4) {
            HStack(spacing: 2) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                if showsIncreaseHint {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.caption2)
                        .foregroundStyle(.blue)
                }
            }
            .fixedSize(horizontal: true, vertical: false)

            TextField(title, text: $text)
                .keyboardType(keyboardType)
                .textFieldStyle(.plain)
                .multilineTextAlignment(.trailing)
                .frame(width: width)
                .focused($isFocused)
                .onSubmit(onSubmit)
        }
    }
}

private struct DeviceManagementView: View {
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @State private var searchText = ""
    @State private var mode: DeviceManagementMode = .devices

    var body: some View {
        List {
            Section {
                Picker(appLanguage.ui("Ansicht"), selection: $mode) {
                    ForEach(DeviceManagementMode.allCases) { mode in
                        Text(appLanguage.ui(mode.rawValue)).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                Text(mode.helpText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if mode == .devices {
                Section {
                    NavigationLink {
                        MachineCreatorView()
                    } label: {
                        Label(appLanguage.ui("Gerät hinzufügen"), systemImage: "plus.square.dashed")
                    }
                }

                let customDevices = filteredCustomDevices
                if !customDevices.isEmpty {
                    Section(appLanguage.ui("Eigene Geräte")) {
                        ForEach(customDevices) { exercise in
                            HStack(spacing: 10) {
                                if let routine = routine(containing: exercise) {
                                    NavigationLink {
                                        DeviceSettingsRouteView(routine: routine, exerciseID: exercise.id)
                                    } label: {
                                        DeviceExerciseRow(
                                            category: exercise.category,
                                            title: exercise.device.visibleMachineName ?? exercise.localizedName(language: appLanguage),
                                            subtitle: "\(exercise.localizedName(language: appLanguage)) · MET \(exercise.metValue.formatted(.number.precision(.fractionLength(1))))",
                                            badge: appLanguage.ui("Eigenes Gerät")
                                        )
                                    }
                                } else {
                                    DeviceExerciseRow(
                                        category: exercise.category,
                                        title: exercise.device.visibleMachineName ?? exercise.localizedName(language: appLanguage),
                                        subtitle: "\(exercise.localizedName(language: appLanguage)) · MET \(exercise.metValue.formatted(.number.precision(.fractionLength(1))))",
                                        badge: appLanguage.ui("Eigenes Gerät")
                                    )
                                }

                                Button(role: .destructive) {
                                    store.deleteCustomExercise(catalogID: exercise.catalogID)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("\(exercise.localizedName(language: appLanguage)) \(appLanguage.ui("Löschen"))")
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    store.deleteCustomExercise(catalogID: exercise.catalogID)
                                } label: {
                                    Label(appLanguage.ui("Löschen"), systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                ForEach(store.routines) { routine in
                    let exercises = filteredDevices(in: routine)
                    if !exercises.isEmpty {
                        Section("\(routine.name) · \(appLanguage.ui("verwendet"))") {
                            ForEach(exercises) { exercise in
                                NavigationLink {
                                    DeviceSettingsRouteView(routine: routine, exerciseID: exercise.id)
                                } label: {
                                    DeviceExerciseRow(
                                        category: exercise.category,
                                        title: exercise.device.visibleMachineName ?? exercise.localizedName(language: appLanguage),
                                        subtitle: "\(exercise.localizedName(language: appLanguage)) · MET \(exercise.metValue.formatted(.number.precision(.fractionLength(1))))"
                                    )
                                }
                                .swipeActions(edge: .trailing) {
                                    if exercise.isCustom {
                                        Button(role: .destructive) {
                                            store.deleteCustomExercise(catalogID: exercise.catalogID)
                                        } label: {
                                            Label(appLanguage.ui("Löschen"), systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                ForEach(DeviceCategory.allCases) { category in
                    let items = filteredCatalogItems(for: category, kind: .device)
                    if !items.isEmpty {
                        Section("\(category.localizedName(language: appLanguage)) · \(appLanguage.ui("Standardgeräte"))") {
                            ForEach(items) { item in
                                DeviceExerciseRow(
                                    category: item.category,
                                    title: item.device.machineName.isEmpty ? item.localizedName(language: appLanguage) : item.device.machineName,
                                    subtitle: "\(item.localizedName(language: appLanguage)) · MET \(item.metValue.formatted(.number.precision(.fractionLength(1))))",
                                    badge: catalogCount(for: item) > 0 ? "\(catalogCount(for: item))x \(appLanguage.ui("in Routinen"))" : nil
                                )
                            }
                        }
                    }
                }
            } else {
                Section {
                    NavigationLink {
                        DeviceExerciseCreatorView()
                    } label: {
                        Label(appLanguage.ui("Eigene Übung erstellen"), systemImage: "plus.square.dashed")
                    }
                }

                let customExercises = filteredCustomExercises
                if !customExercises.isEmpty {
                    Section(appLanguage.ui("Eigene Übungen")) {
                        ForEach(customExercises) { exercise in
                            HStack(spacing: 10) {
                                if let routine = routine(containing: exercise) {
                                    NavigationLink {
                                        DeviceSettingsRouteView(routine: routine, exerciseID: exercise.id)
                                    } label: {
                                        DeviceExerciseRow(
                                            category: exercise.category,
                                            title: exercise.localizedName(language: appLanguage),
                                            subtitle: "\(exercise.category.localizedName(language: appLanguage)) · MET \(exercise.metValue.formatted(.number.precision(.fractionLength(1))))",
                                            badge: appLanguage.ui("Eigene Übung")
                                        )
                                    }
                                } else {
                                    DeviceExerciseRow(
                                        category: exercise.category,
                                        title: exercise.localizedName(language: appLanguage),
                                        subtitle: "\(exercise.category.localizedName(language: appLanguage)) · MET \(exercise.metValue.formatted(.number.precision(.fractionLength(1))))",
                                        badge: appLanguage.ui("Eigene Übung")
                                    )
                                }

                                Spacer()

                                Button(role: .destructive) {
                                    store.deleteCustomExercise(catalogID: exercise.catalogID)
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("\(exercise.localizedName(language: appLanguage)) \(appLanguage.ui("Löschen"))")
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    store.deleteCustomExercise(catalogID: exercise.catalogID)
                                } label: {
                                    Label(appLanguage.ui("Löschen"), systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                ForEach(DeviceCategory.allCases) { category in
                    let items = filteredCatalogItems(for: category, kind: .exercise)
                    if !items.isEmpty {
                        Section(category.localizedName(language: appLanguage)) {
                            ForEach(items) { item in
                                DeviceExerciseRow(
                                    category: item.category,
                                    title: item.localizedName(language: appLanguage),
                                    subtitle: "\(item.device.machineName) · MET \(item.metValue.formatted(.number.precision(.fractionLength(1))))",
                                    badge: catalogCount(for: item) > 0 ? "\(catalogCount(for: item))x \(appLanguage.ui("in Routinen"))" : nil
                                )
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(appLanguage.ui("Geräte und Übungen"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: appLanguage.ui("Gerät oder Übung suchen"))
        .themedPageBackground()
    }

    private func filteredDevices(in routine: WorkoutPlan) -> [Exercise] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let devices = routine.exercises.filter(\.isDeviceBased)
        guard !query.isEmpty else { return devices }
        return devices.filter {
            $0.localizedName(language: appLanguage).localizedCaseInsensitiveContains(query) ||
            $0.name.localizedCaseInsensitiveContains(query) ||
            $0.device.machineName.localizedCaseInsensitiveContains(query)
        }
    }

    private func filteredCatalogItems(for category: DeviceCategory, kind: ExerciseCatalogItemKind) -> [ExerciseCatalogItem] {
        let items = ExerciseCatalog.all.filter { $0.category == category && $0.kind == kind }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return items }
        return items.filter {
            $0.localizedName(language: appLanguage).localizedCaseInsensitiveContains(query) ||
            $0.name.localizedCaseInsensitiveContains(query) ||
            $0.device.machineName.localizedCaseInsensitiveContains(query)
        }
    }

    private var filteredCustomExercises: [Exercise] {
        var seenCatalogIDs = Set<String>()
        let exercises = store.routines.flatMap(\.exercises).filter { exercise in
            exercise.isCustom && !exercise.isDeviceBased && seenCatalogIDs.insert(exercise.catalogID).inserted
        }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return exercises }
        return exercises.filter {
            $0.localizedName(language: appLanguage).localizedCaseInsensitiveContains(query) ||
            $0.name.localizedCaseInsensitiveContains(query) ||
            $0.device.machineName.localizedCaseInsensitiveContains(query)
        }
    }

    private var filteredCustomDevices: [Exercise] {
        var seenCatalogIDs = Set<String>()
        let devices = store.routines.flatMap(\.exercises).filter { exercise in
            exercise.isCustom && exercise.isDeviceBased && seenCatalogIDs.insert(exercise.catalogID).inserted
        }

        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return devices }
        return devices.filter {
            $0.localizedName(language: appLanguage).localizedCaseInsensitiveContains(query) ||
            $0.name.localizedCaseInsensitiveContains(query) ||
            $0.device.machineName.localizedCaseInsensitiveContains(query)
        }
    }

    private func catalogCount(for item: ExerciseCatalogItem) -> Int {
        store.routines.reduce(0) { partial, routine in
            partial + routine.exercises.filter { $0.catalogID == item.id }.count
        }
    }

    private func routine(containing exercise: Exercise) -> WorkoutPlan? {
        store.routines.first { routine in
            routine.exercises.contains { $0.id == exercise.id }
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private enum DeviceManagementMode: String, CaseIterable, Identifiable {
    case devices = "Geräte"
    case exercises = "Übungen"

    var id: String { rawValue }

    var helpText: String {
        switch self {
        case .devices:
            "Hier findest du Maschinen, Kabelzüge und Cardiogeräte aus deinen Routinen sowie den Gerätekatalog."
        case .exercises:
            "Hier findest du freie Übungen mit Körpergewicht, Kurz-, Langhantel oder Kettlebell und kannst eigene Übungen anlegen."
        }
    }
}

private struct DeviceExerciseRow: View {
    let category: DeviceCategory
    let title: String
    let subtitle: String
    var badge: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            ExerciseArtwork(category: category, size: 38)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let badge {
                    Text(badge)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.green)
                }
            }
        }
    }
}

private struct CustomExerciseIconOption: Identifiable {
    let id: String
    let title: String
    let category: DeviceCategory

    static let all: [CustomExerciseIconOption] = [
        CustomExerciseIconOption(id: "chest-press", title: "Brustpresse", category: .chest),
        CustomExerciseIconOption(id: "incline-press", title: "Schrägbrustpresse", category: .chest),
        CustomExerciseIconOption(id: "pec-deck", title: "Pec Deck", category: .chest),
        CustomExerciseIconOption(id: "cable-fly", title: "Kabelzug Fly", category: .chest),
        CustomExerciseIconOption(id: "machine-fly", title: "Machine Fly", category: .chest),
        CustomExerciseIconOption(id: "cable-chest-press", title: "Kabelzug Brust", category: .chest),
        CustomExerciseIconOption(id: "smith-bench-press", title: "Smith Bankdrücken", category: .chest),
        CustomExerciseIconOption(id: "push-up", title: "Liegestütze", category: .chest),
        CustomExerciseIconOption(id: "lat-pulldown", title: "Latzug", category: .back),
        CustomExerciseIconOption(id: "seated-row", title: "Rudern sitzend", category: .back),
        CustomExerciseIconOption(id: "seated-machine-row", title: "Rudermaschine", category: .back),
        CustomExerciseIconOption(id: "back-extension", title: "Rückenstrecker", category: .back),
        CustomExerciseIconOption(id: "assisted-pullup", title: "Assistierte Klimmzüge", category: .back),
        CustomExerciseIconOption(id: "low-row", title: "Low Row", category: .back),
        CustomExerciseIconOption(id: "t-bar-row-machine", title: "T-Bar Row", category: .back),
        CustomExerciseIconOption(id: "pullover-machine", title: "Pullover Maschine", category: .back),
        CustomExerciseIconOption(id: "cable-row", title: "Kabelrudern", category: .back),
        CustomExerciseIconOption(id: "face-pull", title: "Face Pull", category: .back),
        CustomExerciseIconOption(id: "shoulder-press", title: "Schulterpresse", category: .shoulders),
        CustomExerciseIconOption(id: "lateral-raise", title: "Seitheben", category: .shoulders),
        CustomExerciseIconOption(id: "rear-delt", title: "Reverse Butterfly", category: .shoulders),
        CustomExerciseIconOption(id: "cable-lateral-raise", title: "Seitheben Kabelzug", category: .shoulders),
        CustomExerciseIconOption(id: "front-raise", title: "Frontheben", category: .shoulders),
        CustomExerciseIconOption(id: "shrug-machine", title: "Shrug Maschine", category: .shoulders),
        CustomExerciseIconOption(id: "arnold-press", title: "Arnold Press", category: .shoulders),
        CustomExerciseIconOption(id: "leg-press", title: "Beinpresse", category: .legs),
        CustomExerciseIconOption(id: "leg-extension", title: "Beinstrecker", category: .legs),
        CustomExerciseIconOption(id: "leg-curl", title: "Beinbeuger", category: .legs),
        CustomExerciseIconOption(id: "hip-thrust", title: "Hip Thrust", category: .legs),
        CustomExerciseIconOption(id: "abductor", title: "Abduktor", category: .legs),
        CustomExerciseIconOption(id: "adductor", title: "Adduktor", category: .legs),
        CustomExerciseIconOption(id: "calf-raise", title: "Wadenheben", category: .legs),
        CustomExerciseIconOption(id: "hack-squat", title: "Hack Squat", category: .legs),
        CustomExerciseIconOption(id: "smith-squat", title: "Smith Kniebeuge", category: .legs),
        CustomExerciseIconOption(id: "glute-kickback", title: "Glute Kickback", category: .legs),
        CustomExerciseIconOption(id: "seated-calf-raise", title: "Wadenheben sitzend", category: .legs),
        CustomExerciseIconOption(id: "biceps-curl", title: "Bizepscurl", category: .arms),
        CustomExerciseIconOption(id: "triceps-press", title: "Trizepsdrücken", category: .arms),
        CustomExerciseIconOption(id: "dip-machine", title: "Dip Maschine", category: .arms),
        CustomExerciseIconOption(id: "preacher-curl", title: "Scottcurl", category: .arms),
        CustomExerciseIconOption(id: "hammer-curl", title: "Hammercurl", category: .arms),
        CustomExerciseIconOption(id: "cable-curl", title: "Kabelcurl", category: .arms),
        CustomExerciseIconOption(id: "overhead-triceps", title: "Trizeps über Kopf", category: .arms),
        CustomExerciseIconOption(id: "skull-crusher", title: "Skull Crusher", category: .arms),
        CustomExerciseIconOption(id: "ab-crunch", title: "Bauchpresse", category: .core),
        CustomExerciseIconOption(id: "crunch-press", title: "Crunch Maschine", category: .core),
        CustomExerciseIconOption(id: "rotary-torso", title: "Rumpfrotation", category: .core),
        CustomExerciseIconOption(id: "plank", title: "Plank", category: .core),
        CustomExerciseIconOption(id: "cable-crunch", title: "Cable Crunch", category: .core),
        CustomExerciseIconOption(id: "hanging-leg-raise", title: "Hanging Leg Raise", category: .core),
        CustomExerciseIconOption(id: "roman-chair", title: "Roman Chair", category: .core),
        CustomExerciseIconOption(id: "pallof-press", title: "Pallof Press", category: .core),
        CustomExerciseIconOption(id: "treadmill", title: "Laufband", category: .cardio),
        CustomExerciseIconOption(id: "bike", title: "Fahrrad", category: .cardio),
        CustomExerciseIconOption(id: "cross-trainer", title: "Crosstrainer", category: .cardio),
        CustomExerciseIconOption(id: "rowing", title: "Ruderergometer", category: .cardio),
        CustomExerciseIconOption(id: "stairmaster", title: "Stairmaster", category: .cardio),
        CustomExerciseIconOption(id: "skierg", title: "SkiErg", category: .cardio),
        CustomExerciseIconOption(id: "air-bike", title: "Air Bike", category: .cardio),
        CustomExerciseIconOption(id: "bench-press", title: "Bankdrücken", category: .freeWeights),
        CustomExerciseIconOption(id: "deadlift", title: "Kreuzheben", category: .freeWeights),
        CustomExerciseIconOption(id: "dumbbell-row", title: "Kurzhantelrudern", category: .freeWeights),
        CustomExerciseIconOption(id: "romanian-deadlift", title: "Rumänisches Kreuzheben", category: .freeWeights),
        CustomExerciseIconOption(id: "goblet-squat", title: "Goblet Squat", category: .freeWeights),
        CustomExerciseIconOption(id: "walking-lunge", title: "Ausfallschritte", category: .freeWeights),
        CustomExerciseIconOption(id: "dumbbell-bench-press", title: "Kurzhantel Bankdrücken", category: .freeWeights),
        CustomExerciseIconOption(id: "squat", title: "Kniebeuge", category: .freeWeights)
    ]

    static func defaultID(for category: DeviceCategory) -> String {
        all.first { $0.category == category }?.id ?? all[0].id
    }
}

/// Shows which icon the new exercise will get. There is nothing to choose here:
/// the icon comes from the muscle group, which is picked one section above.
/// The old grid offered all 68 catalogue entries, but the tile it drew for each
/// of them only depends on the group — so every entry of a group looked exactly
/// the same and the choice appeared to do nothing.
private struct CustomExerciseIconPreview: View {
    let category: DeviceCategory
    let appLanguage: AppLanguage

    var body: some View {
        HStack(spacing: 12) {
            ExerciseArtwork(category: category, size: 46)

            VStack(alignment: .leading, spacing: 2) {
                Text(category.localizedName(language: appLanguage))
                    .font(.callout.weight(.semibold))
                Text(appLanguage.ui("Ergibt sich aus der Muskelgruppe."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

private struct DeviceSettingsRouteView: View {
    @EnvironmentObject private var store: WorkoutStore
    let routine: WorkoutPlan
    let exerciseID: UUID

    var body: some View {
        Group {
            if let exercise = store.plan.exercises.first(where: { $0.id == exerciseID }) {
                DeviceExerciseEditorView(exercise: exercise)
            } else {
                ProgressView()
            }
        }
        .onAppear {
            store.selectRoutine(routine)
        }
    }
}

private struct DeviceExerciseEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let exercise: Exercise

    @State private var exerciseName: String
    @State private var target: String
    @State private var muscleDistribution: [MuscleDistributionShare]
    @State private var metValue: Double
    @State private var settings: DeviceSettings
    @State private var weightIncrement: Double

    init(exercise: Exercise) {
        self.exercise = exercise
        _exerciseName = State(initialValue: exercise.name)
        _target = State(initialValue: exercise.target)
        _muscleDistribution = State(initialValue: exercise.effectiveMuscleDistribution)
        _metValue = State(initialValue: exercise.metValue)
        _settings = State(initialValue: exercise.device.withoutDashPlaceholders)
        _weightIncrement = State(initialValue: exercise.weightIncrement)
    }

    var body: some View {
        Form {
            Section(appLanguage.ui("Übung")) {
                TextField(appLanguage.ui("Name der Übung"), text: $exerciseName)
                TextField(appLanguage.ui("Ziel, z. B. 3 x 12"), text: $target)

                Stepper(value: $metValue, in: 1...12, step: 0.1) {
                    SettingsValueRow(title: "MET", value: metValue.formatted(.number.precision(.fractionLength(1))))
                }
            }

            Section(appLanguage.ui("Gewicht")) {
                WeightIncrementField(kilograms: $weightIncrement, appLanguage: appLanguage)
            }

            MuscleDistributionEditor(shares: $muscleDistribution, appLanguage: appLanguage)

            if exercise.isDeviceBased {
                DeviceSettingsFields(settings: $settings)
            }
        }
        .navigationTitle(exercise.localizedName(language: appLanguage))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(appLanguage.ui("Fertig")) {
                    save()
                    dismiss()
                }
            }
        }
    }

    private func save() {
        let reps = exercise.sets.first?.reps ?? 12
        let weight = exercise.sets.first?.weight ?? 0
        store.renameExercise(exercise, name: exerciseName)
        store.updateExercise(
            exercise,
            target: target,
            setCount: exercise.sets.count,
            reps: reps,
            defaultWeight: weight,
            metValue: metValue
        )
        store.updateMuscleDistribution(exercise, shares: muscleDistribution)
        store.updateDevice(for: exercise, settings: settings)
        store.updateExerciseOptions(
            exercise,
            restSeconds: exercise.restSeconds,
            supersetGroup: exercise.supersetGroup,
            isFavorite: exercise.isFavorite,
            weightIncrement: weightIncrement
        )
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct DeviceCatalogEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let item: ExerciseCatalogItem

    @State private var exerciseName: String
    @State private var target: String
    @State private var metValue: Double
    @State private var settings: DeviceSettings

    init(item: ExerciseCatalogItem) {
        self.item = item
        _exerciseName = State(initialValue: item.name)
        _target = State(initialValue: item.target)
        _metValue = State(initialValue: item.metValue)
        _settings = State(initialValue: item.device.withoutDashPlaceholders)
    }

    var body: some View {
        Form {
            Section(appLanguage.ui("Übung")) {
                TextField(appLanguage.ui("Name der Übung"), text: $exerciseName)
                TextField(appLanguage.ui("Ziel, z. B. 3 x 12"), text: $target)

                Stepper(value: $metValue, in: 1...12, step: 0.1) {
                    SettingsValueRow(title: "MET", value: metValue.formatted(.number.precision(.fractionLength(1))))
                }
            }

            DeviceSettingsFields(settings: $settings)
        }
        .navigationTitle(item.localizedName(language: appLanguage))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct DeviceExerciseCreatorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue

    @State private var exerciseName = ""
    @State private var category: DeviceCategory = .freeWeights
    @State private var target = "3 x 12"
    @State private var sets = 3
    @State private var reps = 12
    @State private var weightText = formattedWeightInput(0)
    @State private var metValue = 5.0
    @State private var iconTemplateID = CustomExerciseIconOption.defaultID(for: .freeWeights)
    @State private var muscleDistribution = MuscleDistributionShare.defaultShares(for: .freeWeights)

    var body: some View {
        Form {
            Section(appLanguage.ui("Übung")) {
                TextField(appLanguage.ui("Name der Übung"), text: $exerciseName)
                Picker(appLanguage.ui("Kategorie"), selection: $category) {
                    ForEach(DeviceCategory.allCases) { category in
                        Text(category.localizedName(language: appLanguage)).tag(category)
                    }
                }
                TextField(appLanguage.ui("Ziel, z. B. 3 x 12"), text: $target)

                Stepper(value: $metValue, in: 1...12, step: 0.1) {
                    SettingsValueRow(title: "MET", value: metValue.formatted(.number.precision(.fractionLength(1))))
                }
            }

            Section(appLanguage.ui("Icon")) {
                CustomExerciseIconPreview(category: category, appLanguage: appLanguage)
            }

            MuscleDistributionEditor(shares: $muscleDistribution, appLanguage: appLanguage)

            Section(appLanguage.ui("Startwerte")) {
                Stepper(value: $sets, in: 1...8) {
                    SettingsValueRow(title: appLanguage.ui("Sätze"), value: "\(sets)")
                }
                Stepper(value: $reps, in: 1...50) {
                    SettingsValueRow(title: appLanguage.ui("Wiederholungen"), value: "\(reps)")
                }
                WeightInputRow(title: appLanguage.ui("Gewicht"), text: $weightText)
            }

        }
        .navigationTitle(appLanguage.ui("Neue Übung"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(appLanguage.ui("Hinzufügen")) {
                    store.addCustomExercise(
                        name: exerciseName,
                        category: category,
                        target: target,
                        sets: sets,
                        reps: reps,
                        weight: parsedWeightInput(weightText),
                        metValue: metValue,
                        iconTemplateID: iconTemplateID,
                        device: .empty,
                        usesDedicatedDevice: false,
                        muscleDistribution: muscleDistribution
                    )
                    dismiss()
                }
                .disabled(exerciseName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || MuscleDistributionShare.normalizedShares(muscleDistribution).isEmpty)
            }
        }
        .onChange(of: category) { _, newCategory in
            iconTemplateID = CustomExerciseIconOption.defaultID(for: newCategory)
            muscleDistribution = MuscleDistributionShare.defaultShares(for: newCategory)
        }
        .themedPageBackground()
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct MachineCreatorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: WorkoutStore
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue

    @State private var machineName = ""
    @State private var exerciseName = ""
    @State private var category: DeviceCategory = .chest
    @State private var target = "3 x 12"
    @State private var metValue = 5.0
    @State private var iconTemplateID = CustomExerciseIconOption.defaultID(for: .chest)
    @State private var muscleDistribution = MuscleDistributionShare.defaultShares(for: .chest)
    @State private var seat = ""
    @State private var backrest = ""
    @State private var handle = ""
    @State private var range = ""

    var body: some View {
        Form {
            Section(appLanguage.ui("Gerät")) {
                TextField(appLanguage.ui("Gerätename, z. B. Chest Press"), text: $machineName)
                Picker(appLanguage.ui("Kategorie"), selection: $category) {
                    ForEach(DeviceCategory.allCases) { category in
                        Text(category.localizedName(language: appLanguage)).tag(category)
                    }
                }

                Stepper(value: $metValue, in: 1...12, step: 0.1) {
                    SettingsValueRow(title: "MET", value: metValue.formatted(.number.precision(.fractionLength(1))))
                }
            }

            Section(appLanguage.ui("Übung")) {
                TextField(appLanguage.ui("Übungsname, z. B. Brustpresse"), text: $exerciseName)
                TextField(appLanguage.ui("Ziel, z. B. 3 x 12"), text: $target)
            }

            Section(appLanguage.ui("Icon")) {
                CustomExerciseIconPreview(category: category, appLanguage: appLanguage)
            }

            MuscleDistributionEditor(shares: $muscleDistribution, appLanguage: appLanguage)

            Section(appLanguage.ui("Einstellungen")) {
                TextField(appLanguage.ui("Sitzposition"), text: $seat)
                TextField(appLanguage.ui("Rückenlehne oder Polster"), text: $backrest)
                TextField(appLanguage.ui("Griff oder Handle"), text: $handle)
                TextField(appLanguage.ui("Bewegungsumfang"), text: $range)
            }
        }
        .navigationTitle(appLanguage.ui("Gerät hinzufügen"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(appLanguage.ui("Hinzufügen")) {
                    addMachine()
                    dismiss()
                }
                .disabled(machineName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || MuscleDistributionShare.normalizedShares(muscleDistribution).isEmpty)
            }
        }
        .onChange(of: category) { _, newCategory in
            iconTemplateID = CustomExerciseIconOption.defaultID(for: newCategory)
            muscleDistribution = MuscleDistributionShare.defaultShares(for: newCategory)
        }
        .themedPageBackground()
    }

    private func addMachine() {
        let trimmedMachineName = machineName.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedExerciseName = exerciseName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalExerciseName = trimmedExerciseName.isEmpty ? trimmedMachineName : trimmedExerciseName

        store.addCustomExercise(
            name: finalExerciseName,
            category: category,
            target: target,
            sets: 3,
            reps: 12,
            weight: 0,
            metValue: metValue,
            iconTemplateID: iconTemplateID,
            device: DeviceSettings(
                machineName: trimmedMachineName,
                seat: seat,
                backrest: backrest,
                handle: handle,
                range: range,
                notes: ""
            ),
            usesDedicatedDevice: true,
            muscleDistribution: muscleDistribution
        )
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct DeviceSettingsFields: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @Binding var settings: DeviceSettings

    var body: some View {
        Section(appLanguage.ui("Gerät")) {
            TextField(appLanguage.ui("Gerätename, z. B. Brustpresse"), text: $settings.machineName)
            TextField(appLanguage.ui("Sitzposition"), text: $settings.seat)
            TextField(appLanguage.ui("Rückenlehne oder Polster"), text: $settings.backrest)
            TextField(appLanguage.ui("Griff oder Handle"), text: $settings.handle)
            TextField(appLanguage.ui("Bewegungsumfang"), text: $settings.range)
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private extension DeviceSettings {
    var withoutDashPlaceholders: DeviceSettings {
        DeviceSettings(
            machineName: clean(machineName),
            seat: clean(seat),
            backrest: clean(backrest),
            handle: clean(handle),
            range: clean(range),
            notes: clean(notes)
        )
    }

    private func clean(_ value: String) -> String {
        ["-", "0"].contains(value.trimmingCharacters(in: .whitespacesAndNewlines)) ? "" : value
    }

    var hasVisibleContent: Bool {
        visibleMachineName != nil || !visibleSettingPairs.isEmpty || visibleNotes != nil
    }

    var visibleMachineName: String? {
        visible(machineName)
    }

    var visibleNotes: String? {
        visible(notes)
    }

    var visibleSettingPairs: [(title: String, value: String)] {
        [
            ("Sitz", visible(seat)),
            ("Lehne", visible(backrest)),
            ("Griff", visible(handle)),
            ("Weg", visible(range))
        ].compactMap { title, value in
            value.map { (title, $0) }
        }
    }

    private func visible(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || trimmed == "-" || trimmed == "0" ? nil : trimmed
    }
}

private struct CatalogItemRow: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let item: ExerciseCatalogItem
    var isAdded: Bool = false
    var countInPlan: Int = 0
    let action: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ExerciseArtwork(category: item.category, size: 46)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.localizedName(language: appLanguage))
                    .font(.headline)
                Text("\(item.target) · \(item.device.machineName)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if countInPlan > 0 {
                    Text("\(countInPlan)x \(appLanguage.ui("im Plan"))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.green)
                }
            }

            Spacer()

            Button(action: action) {
                Image(systemName: isAdded ? "checkmark.circle.fill" : "plus.circle.fill")
                    .font(.title3)
                    .foregroundStyle(isAdded ? .green : Color.accentColor)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(item.localizedName(language: appLanguage)) \(appLanguage.ui("Hinzufügen"))")
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct PlanExerciseSettingsRow: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let exercise: Exercise

    var body: some View {
        HStack(spacing: 12) {
            ExerciseArtwork(category: exercise.category, size: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(exercise.localizedName(language: appLanguage))
                Text(planSubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var planSubtitle: String {
        [exercise.target, startWeightText, exercise.device.visibleMachineName].compactMap { value in
            guard let value, !value.isEmpty else { return nil }
            return value
        }.joined(separator: " · ")
    }

    private var startWeightText: String? {
        guard let weight = exercise.sets.first?.weight else { return nil }
        return weight.formattedWeight(unit: weightUnit)
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct DeviceSummary: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let device: DeviceSettings

    var body: some View {
        if device.hasVisibleContent {
            VStack(alignment: .leading, spacing: 6) {
                if let machineName = device.visibleMachineName {
                    HStack(spacing: 6) {
                        Image(systemName: "slider.horizontal.3")
                            .foregroundStyle(.secondary)
                        Text(machineName)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                        Spacer(minLength: 4)
                    }
                }

                let settings = device.visibleSettingPairs
                if !settings.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(settings, id: \.title) { setting in
                            CompactSettingChip(title: appLanguage.ui(setting.title), value: setting.value)
                        }
                    }
                }

                if let notes = device.visibleNotes {
                    Text(notes)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct DeviceSettingsLine: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let device: DeviceSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(device.visibleMachineName ?? appLanguage.ui("Kein Gerät hinterlegt"))
            Text(detailText)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var detailText: String {
        let parts = device.visibleSettingPairs.map { "\(appLanguage.ui($0.title)) \($0.value)" }

        return parts.isEmpty ? appLanguage.ui("Keine Einstellungen hinterlegt") : parts.joined(separator: " · ")
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct SettingChip: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CompactSettingChip: View {
    let title: String
    let value: String

    var body: some View {
        HStack(spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct WeightBadge: View {
    @AppStorage(WeightUnit.storageKey) private var weightUnitRawValue = WeightUnit.kilograms.rawValue
    let title: String
    let value: Double?

    var body: some View {
        HStack(spacing: 5) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(valueText)
                .font(.footnote.weight(.bold))
                .monospacedDigit()
        }
        .lineLimit(1)
        .padding(.horizontal, 9)
        .padding(.vertical, 5)
        .background(Color.primary.opacity(0.05), in: Capsule())
        .accessibilityElement(children: .combine)
    }

    private var valueText: String {
        guard let value else { return "-" }
        return value.formattedWeight(unit: weightUnit)
    }

    private var weightUnit: WeightUnit {
        WeightUnit.value(for: weightUnitRawValue)
    }
}

private struct StatTile: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(Color.accentColor)
                .frame(width: 22)
            Text(title)
                .font(.subheadline)
            Spacer(minLength: 8)
            Text(value)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Lays out three metric tiles in equally wide columns, independent of how
/// long their labels are.
private struct StatTileRow<Content: View>: View {
    @ViewBuilder let content: Content

    private let columns = Array(repeating: GridItem(.flexible(minimum: 0), spacing: 8), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            content
        }
    }
}

/// Compact metric tile. The value is now the loudest element in the tile — it
/// used to be grey and smaller than its own caption.
private struct MiniStatTile: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Color.accentColor)
                // SF Symbols do not all have the same glyph height — "flame"
                // is taller than "list.bullet". Without a fixed box the tiles
                // in a row ended up different heights.
                .frame(height: 15)

            Text(value)
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        // Fills the height of the grid row, so all tiles of a row end up the
        // same size whatever their content measures.
        .frame(maxHeight: .infinity, alignment: .top)
        .systemSurface(Color.primary.opacity(0.05), minimum: AppLayout.compactCornerRadius)
        .accessibilityElement(children: .combine)
    }
}

private struct MuscleDistributionView: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    @AppStorage(MuscleDistributionMode.showsZeroSharesKey) private var showsZeroShares = false
    let distribution: [(category: DeviceCategory, completedSets: Double, plannedSets: Double)]
    let showsCompletedProgress: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if distribution.isEmpty {
                Text(appLanguage.ui("Noch keine Übungen geplant."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if visibleDistribution.isEmpty {
                Text(appLanguage.ui("Alle Muskelgruppen liegen bei 0 %."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(visibleDistribution, id: \.category.id) { entry in
                    HStack(spacing: 8) {
                        Label(entry.category.localizedName(language: appLanguage), systemImage: entry.category.iconName)
                            .font(.caption)
                            .frame(width: 112, alignment: .leading)

                        GeometryReader { proxy in
                            let fraction = barFraction(for: entry)
                            RoundedRectangle(cornerRadius: AppLayout.cornerRadius, style: .continuous)
                                .fill(Color.accentColor.opacity(0.18))
                                .overlay(alignment: .leading) {
                                    // At 0 % the filled bar was left out
                                    // entirely instead of being drawn with
                                    // width 0: a rounded rectangle whose width
                                    // is below its corner radius still renders
                                    // a hairline of antialiased colour at the
                                    // left edge, which read as "a little bit
                                    // done" on a group that was untouched.
                                    if fraction > 0.001 {
                                        RoundedRectangle(cornerRadius: AppLayout.cornerRadius, style: .continuous)
                                            .fill(Color.accentColor)
                                            .frame(width: max(6, proxy.size.width * fraction))
                                    }
                                }
                                // Keeps the fill inside the track when a group
                                // was trained beyond its planned sets.
                                .clipShape(RoundedRectangle(cornerRadius: AppLayout.cornerRadius, style: .continuous))
                        }
                        .frame(height: 8)

                        Text(valueText(for: entry))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(width: showsCompletedProgress ? 78 : 44, alignment: .trailing)
                    }
                }
            }
        }
        .padding(.vertical, 6)
    }

    /// A group that shows 0 % says nothing, and before the first set of a
    /// workout that is every single one of them. They stay hidden until the
    /// setting asks for them.
    private var visibleDistribution: [(category: DeviceCategory, completedSets: Double, plannedSets: Double)] {
        guard !showsZeroShares else { return distribution }
        return distribution.filter { percent(for: $0) >= 0.05 }
    }

    private var maxPlannedSets: Double {
        max(1, distribution.map { $0.plannedSets }.max() ?? 1)
    }

    private var totalPlannedSets: Double {
        max(1, distribution.reduce(0) { $0 + $1.plannedSets })
    }

    private func barFraction(for entry: (category: DeviceCategory, completedSets: Double, plannedSets: Double)) -> CGFloat {
        let raw: CGFloat = showsCompletedProgress
            ? CGFloat(entry.completedSets) / CGFloat(max(1, entry.plannedSets))
            : CGFloat(entry.plannedSets) / CGFloat(maxPlannedSets)
        guard raw.isFinite else { return 0 }
        return min(1, max(0, raw))
    }

    private func percent(for entry: (category: DeviceCategory, completedSets: Double, plannedSets: Double)) -> Double {
        if showsCompletedProgress {
            return entry.plannedSets > 0 ? entry.completedSets / entry.plannedSets * 100 : 0
        }

        return entry.plannedSets / totalPlannedSets * 100
    }

    private func valueText(for entry: (category: DeviceCategory, completedSets: Double, plannedSets: Double)) -> String {
        if showsCompletedProgress {
            return "\(formattedSetCount(entry.completedSets))/\(formattedSetCount(entry.plannedSets)) · \(formattedPercent(percent(for: entry))) %"
        }

        return "\(formattedPercent(percent(for: entry))) %"
    }

    private func formattedSetCount(_ value: Double) -> String {
        if abs(value.rounded() - value) < 0.05 {
            return "\(Int(value.rounded()))"
        }

        return value.formatted(.number.precision(.fractionLength(1)))
    }

    private func formattedPercent(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct ExerciseBadges: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let exercise: Exercise

    var body: some View {
        HStack(spacing: 6) {
            if exercise.isFavorite {
                Label(appLanguage.ui("Favorit"), systemImage: "star.fill")
                    .foregroundStyle(.yellow)
            }

            if let group = exercise.supersetGroup {
                Label("\(appLanguage.ui("Superset")) \(groupLabel(group))", systemImage: "link")
                    .foregroundStyle(Color.accentColor)
            }

            if exercise.isCustom {
                Label(appLanguage.ui("Eigene Übung"), systemImage: "person.crop.square")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.caption.weight(.semibold))
    }

    private func groupLabel(_ group: Int) -> String {
        ["A", "B", "C"].indices.contains(group - 1) ? ["A", "B", "C"][group - 1] : "\(group)"
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

private struct SectionHeader: View {
    let title: String

    var body: some View {
        HStack {
            Text(title)
                .font(.headline)
            Spacer()
        }
    }
}

private struct InfoRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
    }
}

/// The plus used to be a decorative icon, so the one obvious thing to tap on
/// an empty plan did nothing. It now opens the exercise picker.
private struct EmptyPlanView: View {
    @AppStorage(AppLanguage.storageKey) private var appLanguageRawValue = AppLanguage.system.rawValue
    let onAddExercise: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            onAddExercise()
        } label: {
            VStack(spacing: 10) {
                Image(systemName: "plus.circle")
                    .font(.largeTitle)
                    .foregroundStyle(Color.accentColor)
                Text(appLanguage.ui("Noch kein Training zusammengestellt"))
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(appLanguage.ui("Tippe hier, um Übungen und Geräte zu deinem Plan hinzuzufügen."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(appLanguage.ui("Übung hinzufügen"))
    }

    private var appLanguage: AppLanguage {
        AppLanguage.value(for: appLanguageRawValue)
    }
}

/// Settings entry with a tinted icon tile and a one-line summary of what is
/// behind it. The old rows were a plain `Label`, so every screen looked the
/// same and you had to open one to find out what it contained.
private struct SettingsNavRow: View {
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String?

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: AppLayout.tightCornerRadius, style: .continuous)
                    .fill(tint.opacity(0.18))
                Image(systemName: icon)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.body)
                    .foregroundStyle(.primary)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, 3)
    }
}

private struct SettingsValueRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }
}
