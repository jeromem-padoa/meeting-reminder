import AppKit
import EventKit

/// Icône + compte à rebours dans la barre des menus, et son menu.
@MainActor
final class StatusBarController: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let calendar: CalendarStore
    private var lastTitle: String?
    private var lastSymbol: String?

    init(calendar: CalendarStore) {
        self.calendar = calendar
        super.init()
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        item.button?.imagePosition = .imageLeading
        setSymbol("video")
    }

    // MARK: - Compte à rebours

    func refresh(now: Date) {
        guard calendar.authorized else {
            setSymbol("calendar.badge.exclamationmark")
            setTitle("")
            return
        }
        setSymbol("video")
        if let next = nextMeetingToday(now: now) {
            setTitle(" " + Self.countdown(next.start.timeIntervalSince(now)))
        } else {
            setTitle("")
        }
    }

    private func nextMeetingToday(now: Date) -> Meeting? {
        calendar.meetings.first { $0.start > now && Calendar.current.isDateInToday($0.start) }
    }

    static func countdown(_ interval: TimeInterval) -> String {
        let minutes = max(1, Int((interval / 60).rounded(.up)))
        if minutes < 60 { return "\(minutes) min" }
        return "\(minutes / 60) h \(String(format: "%02d", minutes % 60))"
    }

    private func setTitle(_ title: String) {
        guard title != lastTitle else { return }
        lastTitle = title
        item.button?.title = title
    }

    private func setSymbol(_ name: String) {
        guard name != lastSymbol else { return }
        lastSymbol = name
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "MeetingReminder")
        image?.isTemplate = true
        item.button?.image = image
    }

    // MARK: - Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let now = Date()

        if !calendar.authorized {
            menu.addItem(disabledItem("Accès à l'agenda non autorisé"))
            menu.addItem(ClosureMenuItem("Ouvrir les réglages de confidentialité…") {
                Actions.openPrivacySettings()
            })
        } else {
            let remaining = calendar.meetings.filter {
                $0.end > now && Calendar.current.isDateInToday($0.start)
            }

            if let next = remaining.first(where: { $0.start > now }) {
                let item = ClosureMenuItem("Prochaine : \(next.title) · \(Self.countdown(next.start.timeIntervalSince(now)))") {
                    Actions.joinOrOpen(next)
                }
                item.attributedTitle = NSAttributedString(
                    string: item.title,
                    attributes: [.font: NSFont.menuFont(ofSize: 0).bold()])
                menu.addItem(item)
                menu.addItem(.separator())
            }

            menu.addItem(NSMenuItem.sectionHeader(title: "Aujourd'hui"))
            if remaining.isEmpty {
                menu.addItem(disabledItem("Aucune autre réunion aujourd'hui"))
            }
            for meeting in remaining {
                let ongoing = meeting.start <= now
                let prefix = ongoing ? "● " : ""
                let suffix = meeting.link == nil ? "  (sans visio)" : ""
                let item = ClosureMenuItem("\(prefix)\(meeting.timeRange)   \(meeting.title)\(suffix)") {
                    Actions.joinOrOpen(meeting)
                }
                menu.addItem(item)
            }
        }

        menu.addItem(.separator())

        let calendarsItem = NSMenuItem(title: "Agendas", action: nil, keyEquivalent: "")
        calendarsItem.submenu = buildCalendarsMenu()
        menu.addItem(calendarsItem)

        let login = ClosureMenuItem("Lancer au démarrage") {
            LoginItem.setEnabled(!LoginItem.isEnabled)
        }
        login.state = LoginItem.isEnabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        menu.addItem(ClosureMenuItem("Quitter MeetingReminder", keyEquivalent: "q") {
            NSApp.terminate(nil)
        })
    }

    private func buildCalendarsMenu() -> NSMenu {
        let menu = NSMenu()
        let calendars = calendar.allCalendars
        guard !calendars.isEmpty else {
            menu.addItem(disabledItem("Aucun agenda disponible"))
            return menu
        }
        let disabled = calendar.disabledCalendarIDs
        let bySource = Dictionary(grouping: calendars) { $0.source?.title ?? "Autres" }
        for source in bySource.keys.sorted() {
            menu.addItem(NSMenuItem.sectionHeader(title: source))
            for cal in (bySource[source] ?? []).sorted(by: { $0.title < $1.title }) {
                let enabled = !disabled.contains(cal.calendarIdentifier)
                let item = ClosureMenuItem(cal.title) { [weak self] in
                    self?.calendar.setCalendar(cal, enabled: !enabled)
                }
                item.state = enabled ? .on : .off
                item.image = Self.dot(color: cal.color)
                menu.addItem(item)
            }
        }
        return menu
    }

    private func disabledItem(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private static func dot(color: NSColor?) -> NSImage {
        NSImage(size: NSSize(width: 10, height: 10), flipped: false) { rect in
            (color ?? .gray).setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1)).fill()
            return true
        }
    }
}

private extension NSFont {
    func bold() -> NSFont {
        NSFontManager.shared.convert(self, toHaveTrait: .boldFontMask)
    }
}
