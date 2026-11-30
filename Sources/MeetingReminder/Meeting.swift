import AppKit
import EventKit
import SwiftUI

enum MeetingService: Equatable {
    case meet, zoom, teams, slack

    var name: String {
        switch self {
        case .meet: return "Google Meet"
        case .zoom: return "Zoom"
        case .teams: return "Microsoft Teams"
        case .slack: return "Slack Huddle"
        }
    }

    var color: Color {
        switch self {
        case .meet: return Color(red: 0.00, green: 0.54, blue: 0.48)
        case .zoom: return Color(red: 0.18, green: 0.55, blue: 1.00)
        case .teams: return Color(red: 0.36, green: 0.37, blue: 0.78)
        case .slack: return Color(red: 0.29, green: 0.08, blue: 0.29)
        }
    }

    var symbol: String {
        switch self {
        case .meet, .zoom: return "video.fill"
        case .teams: return "person.2.fill"
        case .slack: return "headphones"
        }
    }
}

struct MeetingLink: Equatable {
    let url: URL
    let service: MeetingService
}

struct Meeting: Identifiable, Equatable {
    /// Identifiant unique d'une occurrence (les occurrences d'un événement récurrent
    /// partagent le même calendarItemIdentifier, d'où l'ajout de la date de début).
    let id: String
    let calendarItemIdentifier: String
    let eventIdentifier: String?
    let title: String
    let start: Date
    let end: Date
    let link: MeetingLink?

    init(event: EKEvent) {
        calendarItemIdentifier = event.calendarItemIdentifier
        eventIdentifier = event.eventIdentifier
        let rawTitle = event.title ?? ""
        title = rawTitle.isEmpty ? "(Sans titre)" : rawTitle
        start = event.startDate
        end = event.endDate
        link = LinkDetector.find(in: event)
        id = "\(calendarItemIdentifier)|\(Int(start.timeIntervalSince1970))"
    }

    var timeRange: String {
        let style = Date.FormatStyle.dateTime.hour().minute()
        return "\(start.formatted(style)) – \(end.formatted(style))"
    }
}
