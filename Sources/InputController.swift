import Carbon
import Cocoa
import InputMethodKit

/// One instance per client text field (created by IMKServer).
///
/// The word being typed is shown as marked text (preedit) owned by the system, not
/// emulated with fake backspaces like event-tap based tools (OpenKey). Clicking elsewhere,
/// moving the cursor or switching apps makes the system commit it, so the buffer can never
/// get out of sync with the document.
@objc(SimpleKeyInputController)
final class InputController: IMKInputController {
    private let engine = TelexEngine()
    /// previous key was a Backspace handled by the app (we were not composing)
    private var afterBackspace = false
    /// engine was reset while the app may still show our marked text
    private var orphanMarked = false

    override func recognizedEvents(_ sender: Any!) -> Int {
        Int(NSEvent.EventTypeMask([.keyDown, .flagsChanged]).rawValue)
    }

    override func handle(_ event: NSEvent!, client sender: Any!) -> Bool {
        guard let event = event, let client = sender as? IMKTextInput else { return false }

        if event.type == .flagsChanged {
            // Finish the word as soon as Cmd/Ctrl goes down, i.e. in a separate event before
            // the shortcut key. Committing inside the shortcut's own keyDown makes Chromium
            // apps (VS Code, Chrome) swallow it, or apply it to the marked word only.
            if !event.modifierFlags.intersection([.command, .control]).isEmpty {
                commit(client)
            }
            if Hotkey.shared.flagsChanged(event) {
                commit(client)
                AppState.shared.toggle()
            }
            return false
        }
        guard event.type == .keyDown else { return false }
        Hotkey.shared.cancel()
        let wasAfterBackspace = afterBackspace
        afterBackspace = false

        guard AppState.shared.vietnamese else { commit(client); return false }
        engine.modern = AppState.shared.modernTone
        if engine.method != AppState.shared.inputMethod {
            commit(client)
            engine.method = AppState.shared.inputMethod
        }

        let mods = event.modifierFlags.intersection([.command, .control, .option])
        if !mods.intersection([.command, .control]).isEmpty {
            // Shortcut (Cmd+A, Ctrl+...): don't touch the text, or apps like Chrome treat
            // the key as consumed by the IME and skip the shortcut. The app finalizes the
            // marked text itself; if it doesn't, adoptMarkedText() picks it up next key.
            if !engine.isEmpty { orphanMarked = true }
            engine.reset()
            return false
        }

        if orphanMarked {
            orphanMarked = false
            adoptMarkedText(client)
        }

        if !mods.isEmpty { // Option+key produces a symbol
            commit(client)
            return false
        }

        if event.keyCode == 51 { // Delete (backspace)
            guard !engine.isEmpty else { afterBackspace = true; return false }
            let r = engine.backspace()
            if r.composing {
                setMarked(r.text, client)
            } else if r.text.isEmpty {
                setMarked("", client)
            } else {
                insert(r.text, client)
            }
            return true
        }

        let vni = engine.method == .vni
        if let s = event.characters, s.count == 1, let c = s.first, c.isASCII,
           c.isLetter || (vni && c.isNumber) {
            // Reopen the previous word only right after backspacing into it: app-reported
            // cursor/selection is unreliable in some editors (VS Code after Cmd+A).
            let replace = engine.isEmpty && wasAfterBackspace ? resumeWordBeforeCursor(client) : nil
            if engine.isEmpty && c.isNumber { return false } // digit outside a word: plain digit
            setMarked(engine.push(c), client, replacing: replace)
            return true
        }

        // space, punctuation, digits, enter, arrows...: finish the word, let the key through
        commit(client)
        return false
    }

    override func commitComposition(_ sender: Any!) {
        commit(sender as? IMKTextInput)
    }

    override func composedString(_ sender: Any!) -> Any! {
        engine.output
    }

    override func deactivateServer(_ sender: Any!) {
        commit(sender as? IMKTextInput)
        super.deactivateServer(sender)
    }

    // MARK: helpers

    private func commit(_ client: IMKTextInput?) {
        guard !engine.isEmpty else { return }
        let text = engine.output
        engine.reset()
        insert(text, client)
    }

    private func insert(_ text: String, _ client: IMKTextInput?) {
        client?.insertText(text, replacementRange: NSRange(location: NSNotFound, length: NSNotFound))
    }

    /// Marked text left in the document after a shortcut (engine was reset): take it back.
    private func adoptMarkedText(_ client: IMKTextInput) {
        guard engine.isEmpty else { return }
        let r = client.markedRange()
        guard r.location != NSNotFound, r.length > 0,
              let text = client.attributedSubstring(from: r)?.string, !text.isEmpty else { return }
        if !engine.load(text.precomposedStringWithCanonicalMapping) {
            insert(text, client) // can't edit it: just finalize as-is
        }
    }

    /// Typing a letter right after an existing word (e.g. after backspacing over the space)
    /// reopens that word for editing, so tones can still be added/changed. The word is read
    /// from the document itself, so nothing can get out of sync. Returns the document range
    /// the new marked text must replace, or nil.
    private func resumeWordBeforeCursor(_ client: IMKTextInput) -> NSRange? {
        let sel = client.selectedRange()
        guard sel.location != NSNotFound, sel.length == 0, sel.location > 0 else { return nil }
        let marked = client.markedRange()
        if marked.location != NSNotFound && marked.length > 0 { return nil }
        let start = max(0, sel.location - 16)
        guard let before = client.attributedSubstring(
                from: NSRange(location: start, length: sel.location - start))?.string else { return nil }
        var word = ""
        for ch in before.reversed() {
            guard ch.isLetter else { break }
            word.insert(ch, at: word.startIndex)
        }
        guard !word.isEmpty, engine.load(word.precomposedStringWithCanonicalMapping) else { return nil }
        let len = word.utf16.count
        return NSRange(location: sel.location - len, length: len)
    }

    private func setMarked(_ text: String, _ client: IMKTextInput, replacing: NSRange? = nil) {
        // Plain strings get the client's default marked style (often a highlight).
        // "Converted text" style = underline only, no background.
        let range = NSRange(location: 0, length: text.utf16.count)
        var attrs: [NSAttributedString.Key: Any] = [:]
        if let m = mark(forStyle: kTSMHiliteConvertedText, at: range) {
            for (k, v) in m {
                if let key = k as? NSAttributedString.Key { attrs[key] = v }
                else if let key = k as? String { attrs[NSAttributedString.Key(key)] = v }
            }
        }
        if attrs.isEmpty { attrs[.underlineStyle] = NSUnderlineStyle.single.rawValue }
        client.setMarkedText(
            NSAttributedString(string: text, attributes: attrs),
            selectionRange: NSRange(location: text.utf16.count, length: 0),
            replacementRange: replacing ?? NSRange(location: NSNotFound, length: NSNotFound))
    }
}
