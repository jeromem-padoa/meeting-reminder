import EventKit
import Foundation

/// Trouve le lien de visio d'un événement : champ URL, puis lieu, puis description.
enum LinkDetector {
    private static let urlRegex = try! NSRegularExpression(
        pattern: #"https?://[^\s<>"'\)\]]+"#, options: [.caseInsensitive])

    static func find(in event: EKEvent) -> MeetingLink? {
        var sources: [String] = []
        if let url = event.url?.absoluteString { sources.append(url) }
        if let location = event.location { sources.append(location) }
        if let notes = event.notes { sources.append(notes) }
        for text in sources {
            if let link = firstLink(in: text) { return link }
        }
        return nil
    }

    static func firstLink(in text: String) -> MeetingLink? {
        let range = NSRange(text.startIndex..., in: text)
        for match in urlRegex.matches(in: text, range: range) {
            guard let r = Range(match.range, in: text) else { continue }
            var candidate = String(text[r]).replacingOccurrences(of: "&amp;", with: "&")
            while let last = candidate.last, ".,;:!?".contains(last) {
                candidate.removeLast()
            }
            guard let url = URL(string: candidate), let service = classify(url) else { continue }
            return MeetingLink(url: url, service: service)
        }
        return nil
    }

    static func classify(_ url: URL) -> MeetingService? {
        guard let host = url.host?.lowercased() else { return nil }
        let path = url.path.lowercased()

        if host == "meet.google.com" {
            return path.count > 1 ? .meet : nil
        }
        if host == "zoom.us" || host.hasSuffix(".zoom.us") {
            let prefixes = ["/j/", "/my/", "/w/", "/s/", "/wc/"]
            return prefixes.contains(where: { path.hasPrefix($0) }) ? .zoom : nil
        }
        if host == "teams.microsoft.com" || host == "teams.live.com" {
            if path.contains("meetup-join") || path.hasPrefix("/meet/") || path.hasPrefix("/l/meet") {
                return .teams
            }
            return nil
        }
        if host == "app.slack.com" && path.hasPrefix("/huddle/") {
            return .slack
        }
        return nil
    }
}
