import AppKit
import SwiftUI

/// Fenêtre flottante sans bordure qui ne prend jamais le focus.
final class BannerPanel: NSPanel {
    convenience init(contentView: NSView) {
        self.init(contentRect: NSRect(origin: .zero, size: contentView.fittingSize),
                   styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        self.contentView = contentView
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovable = false
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Accepte le premier clic même si l'app n'est pas active.
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
final class BannerManager {
    private struct Entry {
        let meeting: Meeting
        let panel: BannerPanel
    }

    private var entries: [Entry] = []
    private var screen: NSScreen?
    var onSnooze: ((Meeting) -> Void)?

    func show(_ meeting: Meeting) {
        guard !entries.contains(where: { $0.meeting.id == meeting.id }) else { return }
        if entries.isEmpty { screen = Self.screenUnderMouse() }

        let view = BannerView(
            meeting: meeting,
            onJoin: { [weak self] in
                Actions.join(meeting)
                self?.close(meeting.id)
            },
            onMore: { [weak self] in self?.showMenu(for: meeting) },
            onClose: { [weak self] in self?.close(meeting.id) }
        )
        let hosting = FirstMouseHostingView(rootView: view)
        hosting.frame = NSRect(origin: .zero, size: hosting.fittingSize)
        let panel = BannerPanel(contentView: hosting)

        entries.append(Entry(meeting: meeting, panel: panel))
        layout(animated: false)

        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.25
            panel.animator().alphaValue = 1
        }
        NSSound(named: "Glass")?.play()
    }

    func close(_ id: String) {
        guard let index = entries.firstIndex(where: { $0.meeting.id == id }) else { return }
        let panel = entries.remove(at: index).panel
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.2
            panel.animator().alphaValue = 0
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(220))
            panel.orderOut(nil)
        }
        layout(animated: true)
    }

    func closeExpired(now: Date) {
        let expired = entries
            .filter { now >= $0.meeting.start.addingTimeInterval(ReminderEngine.lingerAfterStart) }
            .map(\.meeting.id)
        expired.forEach(close)
    }

    // MARK: - Mise en page (empilement en haut au centre)

    private func layout(animated: Bool) {
        guard let visible = (screen ?? NSScreen.main ?? NSScreen.screens.first)?.visibleFrame else { return }
        // Le contenu SwiftUI a 16 pt de marge transparente (pour l'ombre) tout autour.
        var top = visible.maxY + 8
        for entry in entries {
            let size = entry.panel.frame.size
            let frame = NSRect(x: (visible.midX - size.width / 2).rounded(),
                               y: top - size.height,
                               width: size.width, height: size.height)
            if animated {
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 0.2
                    entry.panel.animator().setFrame(frame, display: true)
                }
            } else {
                entry.panel.setFrame(frame, display: true)
            }
            top -= size.height - 24
        }
    }

    private static func screenUnderMouse() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
    }

    // MARK: - Menu du chevron

    private func showMenu(for meeting: Meeting) {
        let menu = NSMenu()
        menu.addItem(ClosureMenuItem("Rappeler dans 1 min") { [weak self] in
            self?.onSnooze?(meeting)
        })
        menu.addItem(ClosureMenuItem("Ouvrir dans le Calendrier") {
            Actions.openInCalendar(meeting)
        })
        if let link = meeting.link {
            menu.addItem(ClosureMenuItem("Copier le lien") {
                Actions.copy(link.url)
            })
        }
        menu.addItem(.separator())
        menu.addItem(ClosureMenuItem("Ignorer") { [weak self] in
            self?.close(meeting.id)
        })
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }
}
