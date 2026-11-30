import Foundation

/// Décide quand afficher et masquer les bandeaux.
@MainActor
final class ReminderEngine {
    static let leadTime: TimeInterval = 120        // 2 min avant
    static let lingerAfterStart: TimeInterval = 300 // disparaît 5 min après le début
    static let snoozeDelay: TimeInterval = 60

    private let banners: BannerManager
    /// Occurrences déjà affichées ou ignorées (id → début), pour ne pas les réafficher.
    private var handled: [String: Date] = [:]
    private var snoozedUntil: [String: Date] = [:]

    init(banners: BannerManager) {
        self.banners = banners
    }

    func evaluate(meetings: [Meeting], now: Date) {
        banners.closeExpired(now: now)

        for meeting in meetings {
            let showAt = meeting.start.addingTimeInterval(-Self.leadTime)
            let hideAt = meeting.start.addingTimeInterval(Self.lingerAfterStart)
            guard now >= showAt, now < hideAt else { continue }

            if let until = snoozedUntil[meeting.id] {
                if now < until { continue }
                snoozedUntil[meeting.id] = nil
                handled[meeting.id] = nil
            }
            guard handled[meeting.id] == nil else { continue }

            handled[meeting.id] = meeting.start
            banners.show(meeting)
        }

        // Ménage : on oublie ce qui date de plus d'un jour.
        let limit = now.addingTimeInterval(-86_400)
        handled = handled.filter { $0.value > limit }
    }

    func snooze(_ meeting: Meeting) {
        snoozedUntil[meeting.id] = Date().addingTimeInterval(Self.snoozeDelay)
        banners.close(meeting.id)
    }
}
