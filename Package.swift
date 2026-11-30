// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "MeetingReminder",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "MeetingReminder",
            path: "Sources/MeetingReminder"
        )
    ]
)
