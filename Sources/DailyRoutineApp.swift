import SwiftUI
import UserNotifications

@main
struct DailyRoutineApp: App {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var phase

    init() {
        UNUserNotificationCenter.current().delegate = ReminderDelegate.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Theme.accent)
                .onChange(of: phase) { _, new in
                    if new == .active { Reminders.refresh(store) }
                }
        }
    }
}

enum Theme {
    static let accent = Color(red: 0.86, green: 0.33, blue: 0.16)

    /// Sky colours for the header, by hour of the day.
    static func sky(_ date: Date) -> [Color] {
        switch Day.calendar.component(.hour, from: date) {
        case 5..<8: return [Color(red: 0.20, green: 0.25, blue: 0.45), Color(red: 0.72, green: 0.36, blue: 0.30)]
        case 8..<16: return [Color(red: 0.05, green: 0.33, blue: 0.53), Color(red: 0.10, green: 0.46, blue: 0.62)]
        case 16..<19: return [Color(red: 0.35, green: 0.18, blue: 0.40), Color(red: 0.75, green: 0.33, blue: 0.20)]
        default: return [Color(red: 0.05, green: 0.08, blue: 0.20), Color(red: 0.14, green: 0.20, blue: 0.40)]
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: Store
    /// The build passes "-tab 2" to photograph each screen; normally this is 0.
    @State private var tab = UserDefaults.standard.integer(forKey: "tab")

    private var showProblem: Binding<Bool> {
        Binding(get: { store.problem != nil }, set: { if !$0 { store.problem = nil } })
    }

    var body: some View {
        TabView(selection: $tab) {
            TodayView().tabItem { Label("Today", systemImage: "checkmark.circle") }.tag(0)
            PlanView().tabItem { Label("Exercise", systemImage: "figure.walk") }.tag(1)
            ProgressScreen().tabItem { Label("Progress", systemImage: "chart.bar") }.tag(2)
            SettingsView().tabItem { Label("Settings", systemImage: "gearshape") }.tag(3)
        }
        .alert("Something went wrong", isPresented: showProblem) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.problem ?? "")
        }
    }
}
