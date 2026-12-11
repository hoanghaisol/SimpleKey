import Cocoa

enum HotkeyChoice: String, CaseIterable {
    case shiftCmd, shiftCtrl

    var flags: NSEvent.ModifierFlags {
        switch self {
        case .shiftCmd: return [.shift, .command]
        case .shiftCtrl: return [.shift, .control]
        }
    }

    var title: String {
        switch self {
        case .shiftCmd: return "⇧ Shift + ⌘ Cmd"
        case .shiftCtrl: return "⇧ Shift + ⌃ Ctrl"
        }
    }
}

/// Toggle fires when the chosen modifiers are pressed together and released
/// with no other key in between.
final class Hotkey {
    static let shared = Hotkey()
    private var armed = false
    private var keyDownsAtArm: UInt32 = 0

    /// System-wide keyDown counter. Some shortcuts (Cmd+Shift+4...) never reach the
    /// input method, so comparing this counter catches them. Needs no permission.
    private func keyDowns() -> UInt32 {
        CGEventSource.counterForEventType(.combinedSessionState, eventType: .keyDown)
    }

    func cancel() { armed = false }

    /// Returns true when the toggle should fire.
    func flagsChanged(_ e: NSEvent) -> Bool {
        let f = e.modifierFlags.intersection([.shift, .command, .control, .option])
        let target = AppState.shared.hotkey.flags
        if f == target {
            armed = true
            keyDownsAtArm = keyDowns()
            return false
        }
        if f.isEmpty {
            defer { armed = false }
            return armed && keyDowns() == keyDownsAtArm
        }
        if !target.isSuperset(of: f) { armed = false }
        return false
    }
}

final class AppState: NSObject {
    static let shared = AppState()

    private let defaults = UserDefaults.standard
    private var statusItem: NSStatusItem?

    private(set) var vietnamese: Bool
    private(set) var hotkey: HotkeyChoice
    private(set) var modernTone: Bool
    private(set) var inputMethod: InputMethod

    private override init() {
        defaults.register(defaults: ["vietnamese": true, "hotkey": HotkeyChoice.shiftCmd.rawValue, "modernTone": false])
        vietnamese = defaults.bool(forKey: "vietnamese")
        hotkey = HotkeyChoice(rawValue: defaults.string(forKey: "hotkey") ?? "") ?? .shiftCmd
        modernTone = defaults.bool(forKey: "modernTone")
        inputMethod = InputMethod(rawValue: defaults.string(forKey: "inputMethod") ?? "") ?? .telex
        super.init()
    }

    func setup() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        refresh()
    }

    func toggle() {
        vietnamese.toggle()
        defaults.set(vietnamese, forKey: "vietnamese")
        refresh()
    }

    private func refresh() {
        guard let item = statusItem else { return }
        item.button?.title = ""
        item.button?.image = vietnamese
            ? badge("V", NSColor(srgbRed: 0.85, green: 0.15, blue: 0.13, alpha: 1))
            : badge("E", NSColor(srgbRed: 0.45, green: 0.47, blue: 0.50, alpha: 1))
        item.button?.toolTip = vietnamese ? "SimpleKey: Tiếng Việt" : "SimpleKey: English"
        item.menu = buildMenu()
    }

    /// Colored rounded badge with a bold white letter, sized for the menu bar.
    private func badge(_ letter: String, _ color: NSColor) -> NSImage {
        let img = NSImage(size: NSSize(width: 24, height: 18), flipped: false) { rect in
            color.setFill()
            NSBezierPath(roundedRect: rect, xRadius: 4.5, yRadius: 4.5).fill()
            let s = NSAttributedString(string: letter, attributes: [
                .font: NSFont.systemFont(ofSize: 14, weight: .heavy),
                .foregroundColor: NSColor.white])
            let size = s.size()
            s.draw(at: NSPoint(x: (rect.width - size.width) / 2, y: (rect.height - size.height) / 2))
            return true
        }
        img.isTemplate = false
        return img
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        let on = NSMenuItem(title: "Tiếng Việt (V)", action: #selector(toggleAction), keyEquivalent: "")
        on.target = self
        on.state = vietnamese ? .on : .off
        menu.addItem(on)

        menu.addItem(.separator())
        let methodHeader = NSMenuItem(title: "Kiểu gõ", action: nil, keyEquivalent: "")
        methodHeader.isEnabled = false
        menu.addItem(methodHeader)
        for m in InputMethod.allCases {
            let item = NSMenuItem(title: m == .telex ? "Telex" : "VNI", action: #selector(setMethod(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = m.rawValue
            item.state = m == inputMethod ? .on : .off
            item.indentationLevel = 1
            menu.addItem(item)
        }

        menu.addItem(.separator())
        let header = NSMenuItem(title: "Phím tắt bật/tắt", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        for choice in HotkeyChoice.allCases {
            let item = NSMenuItem(title: choice.title, action: #selector(setHotkey(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = choice.rawValue
            item.state = choice == hotkey ? .on : .off
            item.indentationLevel = 1
            menu.addItem(item)
        }

        menu.addItem(.separator())
        let modern = NSMenuItem(title: "Đặt dấu kiểu mới (hoà, thuý)", action: #selector(toggleModern), keyEquivalent: "")
        modern.target = self
        modern.state = modernTone ? .on : .off
        menu.addItem(modern)

        return menu
    }

    @objc private func toggleAction() { toggle() }

    @objc private func setHotkey(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let c = HotkeyChoice(rawValue: raw) else { return }
        hotkey = c
        defaults.set(raw, forKey: "hotkey")
        refresh()
    }

    @objc private func setMethod(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let m = InputMethod(rawValue: raw) else { return }
        inputMethod = m
        defaults.set(raw, forKey: "inputMethod")
        refresh()
    }

    @objc private func toggleModern() {
        modernTone.toggle()
        defaults.set(modernTone, forKey: "modernTone")
        refresh()
    }
}
