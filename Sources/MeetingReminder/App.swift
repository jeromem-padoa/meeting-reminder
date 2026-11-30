import AppKit

@main
struct MeetingReminderMain {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let calendar = CalendarStore()
    private let banners = BannerManager()
    private lazy var engine = ReminderEngine(banners: banners)
    private var statusBar: StatusBarController?
    private var timer: Timer?
    private var tickCount = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusBar = StatusBarController(calendar: calendar)
        banners.onSnooze = { [weak self] meeting in self?.engine.snooze(meeting) }
        calendar.onChange = { [weak self] in self?.tick() }

        LoginItem.enableOnFirstLaunch()
        calendar.requestAccessIfNeeded()
        calendar.reload()

        let timer = Timer(timeInterval: 5, target: self, selector: #selector(timerFired),
                          userInfo: nil, repeats: true)
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(didWake),
            name: NSWorkspace.didWakeNotification, object: nil)
    }

    @objc private func timerFired() {
        tickCount += 1
        // Rechargement complet toutes les minutes (la fenêtre de recherche avance avec le temps),
        // en plus des notifications de changement d'EventKit.
        if tickCount % 12 == 0 {
            calendar.reload()
        } else {
            tick()
        }
    }

    @objc private func didWake() {
        calendar.store.refreshSourcesIfNecessary()
        calendar.reload()
    }

    private func tick() {
        let now = Date()
        engine.evaluate(meetings: calendar.meetings, now: now)
        statusBar?.refresh(now: now)
    }
}
