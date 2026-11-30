import AppKit
import ServiceManagement

/// NSMenuItem qui exécute une closure.
final class ClosureMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(_ title: String, keyEquivalent: String = "", handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(fire), keyEquivalent: keyEquivalent)
        target = self
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) non supporté")
    }

    @objc private func fire() {
        handler()
    }
}

@MainActor
enum Actions {
    /// Ouvre toujours le lien dans le navigateur par défaut.
    static func join(_ meeting: Meeting) {
        guard let url = meeting.link?.url else { return }
        NSWorkspace.shared.open(url)
    }

    static func joinOrOpen(_ meeting: Meeting) {
        if meeting.link != nil {
            join(meeting)
        } else {
            openInCalendar(meeting)
        }
    }

    static func openInCalendar(_ meeting: Meeting) {
        let identifier = meeting.eventIdentifier ?? meeting.calendarItemIdentifier
        if let encoded = identifier.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
           let url = URL(string: "ical://ekevent/\(encoded)?method=show&options=more"),
           NSWorkspace.shared.open(url) {
            return
        }
        NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Calendar.app"))
    }

    static func copy(_ url: URL) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(url.absoluteString, forType: .string)
    }

    static func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
            NSWorkspace.shared.open(url)
        }
    }
}

@MainActor
enum LoginItem {
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("MeetingReminder – lancement au démarrage : \(error.localizedDescription)")
        }
    }

    /// Active le lancement au démarrage une seule fois, au tout premier lancement.
    static func enableOnFirstLaunch() {
        let key = "didConfigureLoginItem"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        setEnabled(true)
    }
}
