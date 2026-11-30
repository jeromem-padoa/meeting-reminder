import AppKit
import EventKit

/// Lit les événements depuis le Calendrier de macOS (dont le compte Google synchronisé).
@MainActor
final class CalendarStore: NSObject {
    let store = EKEventStore()
    private(set) var authorized = false
    private(set) var meetings: [Meeting] = []
    var onChange: (() -> Void)?

    private let disabledKey = "disabledCalendarIDs"

    /// On mémorise les agendas *désactivés* : un nouvel agenda est donc actif par défaut.
    var disabledCalendarIDs: Set<String> {
        get { Set(UserDefaults.standard.stringArray(forKey: disabledKey) ?? []) }
        set { UserDefaults.standard.set(Array(newValue), forKey: disabledKey) }
    }

    override init() {
        super.init()
        NotificationCenter.default.addObserver(
            self, selector: #selector(storeChanged),
            name: .EKEventStoreChanged, object: store)
    }

    @objc private func storeChanged() {
        reload()
    }

    func requestAccessIfNeeded() {
        guard EKEventStore.authorizationStatus(for: .event) == .notDetermined else { return }
        NSApp.activate()
        Task { @MainActor in
            _ = try? await store.requestFullAccessToEvents()
            store.reset()
            reload()
        }
    }

    var allCalendars: [EKCalendar] {
        guard authorized else { return [] }
        return store.calendars(for: .event)
    }

    func setCalendar(_ calendar: EKCalendar, enabled: Bool) {
        var disabled = disabledCalendarIDs
        if enabled {
            disabled.remove(calendar.calendarIdentifier)
        } else {
            disabled.insert(calendar.calendarIdentifier)
        }
        disabledCalendarIDs = disabled
        reload()
    }

    func reload() {
        authorized = EKEventStore.authorizationStatus(for: .event) == .fullAccess
        guard authorized else {
            meetings = []
            onChange?()
            return
        }

        let now = Date()
        let cal = Calendar.current
        let startOfDay = cal.startOfDay(for: now)
        let endOfDay = cal.date(byAdding: .day, value: 1, to: startOfDay) ?? now.addingTimeInterval(86_400)
        let from = min(startOfDay, now.addingTimeInterval(-600))
        let to = max(endOfDay, now.addingTimeInterval(3_600))

        let disabled = disabledCalendarIDs
        let calendars = store.calendars(for: .event).filter { !disabled.contains($0.calendarIdentifier) }
        guard !calendars.isEmpty else {
            meetings = []
            onChange?()
            return
        }

        let predicate = store.predicateForEvents(withStart: from, end: to, calendars: calendars)
        meetings = store.events(matching: predicate)
            .filter { !$0.isAllDay && $0.status != .canceled && !Self.isDeclined($0) }
            .map(Meeting.init(event:))
            .sorted { $0.start < $1.start }
        onChange?()
    }

    private static func isDeclined(_ event: EKEvent) -> Bool {
        guard let me = event.attendees?.first(where: { $0.isCurrentUser }) else { return false }
        return me.participantStatus == .declined
    }
}
