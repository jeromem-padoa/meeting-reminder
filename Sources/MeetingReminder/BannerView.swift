import SwiftUI

struct BannerView: View {
    let meeting: Meeting
    let onJoin: () -> Void
    let onMore: () -> Void
    let onClose: () -> Void

    private static let joinBlue = Color(red: 0.27, green: 0.52, blue: 0.86)

    var body: some View {
        HStack(spacing: 14) {
            ServiceBadge(service: meeting.link?.service)

            VStack(alignment: .leading, spacing: 3) {
                Text(meeting.title)
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1)
                    .truncationMode(.tail)

                TimelineView(.periodic(from: .now, by: 10)) { context in
                    HStack(spacing: 6) {
                        if let link = meeting.link {
                            Image(systemName: "video.fill")
                                .foregroundStyle(link.service.color)
                        }
                        Text(relativeLabel(now: context.date))
                            .foregroundStyle(.red)
                        Text(meeting.timeRange)
                            .foregroundStyle(.secondary)
                    }
                    .font(.system(size: 13))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if meeting.link != nil {
                HStack(spacing: 0) {
                    Button(action: onJoin) {
                        Text("Rejoindre")
                            .font(.system(size: 15, weight: .semibold))
                            .padding(.leading, 20)
                            .padding(.trailing, 14)
                            .frame(height: 40)
                            .contentShape(Rectangle())
                    }
                    Rectangle()
                        .fill(Color.white.opacity(0.35))
                        .frame(width: 1, height: 22)
                    Button(action: onMore) {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 40, height: 40)
                            .contentShape(Rectangle())
                    }
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white)
                .background(Capsule().fill(Self.joinBlue))
            } else {
                Button(action: onMore) {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.primary.opacity(0.08)))
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
            }

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Ignorer")
        }
        .padding(.leading, 16)
        .padding(.trailing, 12)
        .padding(.vertical, 12)
        .frame(width: 500)
        .background(Capsule().fill(Color(nsColor: .windowBackgroundColor)))
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.08), lineWidth: 1))
        .shadow(color: .black.opacity(0.18), radius: 10, y: 3)
        .padding(16) // marge transparente pour l'ombre
    }

    private func relativeLabel(now: Date) -> String {
        let remaining = meeting.start.timeIntervalSince(now)
        if remaining > 30 {
            return "Dans \(Int((remaining / 60).rounded(.up))) min"
        }
        return "Maintenant"
    }
}

struct ServiceBadge: View {
    let service: MeetingService?

    var body: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(service?.color ?? Color.gray)
            .frame(width: 40, height: 40)
            .overlay(
                Image(systemName: service?.symbol ?? "calendar")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white)
            )
            .help(service?.name ?? "Pas de visio")
    }
}
