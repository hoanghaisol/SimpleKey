import Foundation

// MARK: - Model

enum InputMethod: String, CaseIterable { case telex, vni }

enum Mark: Equatable { case none, circumflex, breve, horn, stroke }

enum Tone: Int {
    case none = 0, acute, grave, hook, tilde, dot

    init?(telexKey k: Character) {
        switch k {
        case "s": self = .acute
        case "f": self = .grave
        case "r": self = .hook
        case "x": self = .tilde
        case "j": self = .dot
        default: return nil
        }
    }

    var telexKey: Character? {
        switch self {
        case .none: return nil
        case .acute: return "s"
        case .grave: return "f"
        case .hook: return "r"
        case .tilde: return "x"
        case .dot: return "j"
        }
    }
}

struct VChar: Equatable {
    var base: Character          // lowercase a-z
    var mark: Mark = .none
    var upper = false

    var isVowel: Bool { VChar.vowels.contains(base) }
    static let vowels: Set<Character> = ["a", "e", "i", "o", "u", "y"]
}

// MARK: - Character tables

enum VN {
    /// base-with-mark -> forms for tones: none, acute, grave, hook, tilde, dot
    static let table: [String: [Character]] = [
        "a": Array("aáàảãạ"), "ă": Array("ăắằẳẵặ"), "â": Array("âấầẩẫậ"),
        "e": Array("eéèẻẽẹ"), "ê": Array("êếềểễệ"),
        "i": Array("iíìỉĩị"),
        "o": Array("oóòỏõọ"), "ô": Array("ôốồổỗộ"), "ơ": Array("ơớờởỡợ"),
        "u": Array("uúùủũụ"), "ư": Array("ưứừửữự"),
        "y": Array("yýỳỷỹỵ"),
    ]

    static func key(_ base: Character, _ mark: Mark) -> String {
        switch (base, mark) {
        case ("a", .breve): return "ă"
        case ("a", .circumflex): return "â"
        case ("e", .circumflex): return "ê"
        case ("o", .circumflex): return "ô"
        case ("o", .horn): return "ơ"
        case ("u", .horn): return "ư"
        case ("d", .stroke): return "đ"
        default: return String(base)
        }
    }

    static func render(_ c: VChar, tone: Tone) -> String {
        let k = key(c.base, c.mark)
        var s = k
        if tone != .none, let forms = table[k] { s = String(forms[tone.rawValue]) }
        return c.upper ? s.uppercased() : s
    }

    struct Info { let base: Character; let mark: Mark; let tone: Tone }

    /// lowercase rendered char -> decomposition
    static let reverse: [Character: Info] = {
        var r: [Character: Info] = [:]
        for c in "abcdefghijklmnopqrstuvwxyz0123456789" { r[c] = Info(base: c, mark: .none, tone: .none) }
        r["đ"] = Info(base: "d", mark: .stroke, tone: .none)
        let marks: [String: (Character, Mark)] = [
            "a": ("a", .none), "ă": ("a", .breve), "â": ("a", .circumflex),
            "e": ("e", .none), "ê": ("e", .circumflex), "i": ("i", .none),
            "o": ("o", .none), "ô": ("o", .circumflex), "ơ": ("o", .horn),
            "u": ("u", .none), "ư": ("u", .horn), "y": ("y", .none),
        ]
        for (k, forms) in table {
            let (b, m) = marks[k]!
            for (i, ch) in forms.enumerated() { r[ch] = Info(base: b, mark: m, tone: Tone(rawValue: i)!) }
        }
        return r
    }()
}

// MARK: - Spelling rules

enum Spelling {
    static let initials: Set<String> = [
        "", "b", "c", "ch", "d", "đ", "g", "gh", "gi", "h", "k", "kh", "l", "m", "n",
        "ng", "ngh", "nh", "p", "ph", "qu", "r", "s", "t", "th", "tr", "v", "x",
    ]
    static let finals = ["c", "ch", "m", "n", "ng", "nh", "p", "t"]

    static let nuclei: [[(Character, Mark)]] = [
        "a", "ă", "â", "e", "ê", "i", "o", "ô", "ơ", "u", "ư", "y",
        "ai", "ao", "au", "ay", "âu", "ây", "eo", "êu", "ia", "iê", "iu",
        "oa", "oă", "oe", "oi", "ôi", "ơi", "oo", "ua", "uâ", "uê", "ui", "uô", "uơ",
        "ưa", "ưi", "ươ", "ưu", "uy", "yê",
        "iêu", "yêu", "oai", "oay", "oeo", "uây", "uôi", "ươi", "ươu", "uya", "uyê", "uyu",
    ].map { s in s.map { ch in let i = VN.reverse[ch]!; return (i.base, i.mark) } }

    /// Returns (nucleusStart, nucleusEnd). chars[..<start] = initial, chars[end...] = final.
    static func split(_ c: [VChar]) -> (Int, Int) {
        var i = 0
        while i < c.count && !c[i].isVowel { i += 1 }
        if i == 1 && c[0].base == "q" && i < c.count && c[i].base == "u" && c[i].mark == .none {
            i += 1                                   // "qu": u belongs to the initial
        } else if i == 1 && c[0].base == "g" && i + 1 < c.count && c[i].base == "i"
                    && c[i].mark == .none && c[i + 1].isVowel {
            i += 1                                   // "gi" + vowel: i belongs to the initial
        }
        var j = i
        while j < c.count && c[j].isVowel { j += 1 }
        return (i, j)
    }

    static func isValid(_ c: [VChar]) -> Bool {
        let (s, e) = split(c)
        for ch in c where !ch.isVowel {
            if ch.mark != .none && !(ch.base == "d" && ch.mark == .stroke) { return false }
        }
        let initial = c[..<s].map { VN.key($0.base, $0.mark) }.joined()
        if s == e {
            // no nucleus yet: only consonants typed (or "qu")
            return e == c.count && initials.contains { $0.hasPrefix(initial) }
        }
        guard initials.contains(initial) else { return false }
        let nuc = Array(c[s..<e])
        guard nuclei.contains(where: { matches(nuc, $0) }) else { return false }
        let fin = c[e...].map { VN.key($0.base, $0.mark) }.joined()
        return fin.isEmpty || finals.contains { $0.hasPrefix(fin) }
    }

    /// Typed nucleus matches a pattern if bases agree and each typed mark equals the
    /// pattern mark or is still unmarked (allows in-progress typing like "uo" -> "ươ").
    private static func matches(_ nuc: [VChar], _ p: [(Character, Mark)]) -> Bool {
        guard nuc.count == p.count else { return false }
        for (v, q) in zip(nuc, p) {
            if v.base != q.0 { return false }
            if v.mark != .none && v.mark != q.1 { return false }
        }
        return true
    }
}

// MARK: - Word state

struct Word {
    var chars: [VChar] = []
    var tone: Tone = .none
    /// set after an undo (e.g. "ss", "aaa", "ww"): remaining keys are typed literally
    var literal = false
    var method: InputMethod = .telex

    var hasVowel: Bool { chars.contains { $0.isVowel } }

    mutating func apply(_ key: Character) {
        let lower = Character(key.lowercased())
        let up = key != lower
        if literal { chars.append(VChar(base: lower, upper: up)); return }
        if method == .vni { applyVNI(key, up); return }

        if let t = Tone(telexKey: lower), hasVowel {
            if tone == t { tone = .none; appendLiteral(lower, up) } else { tone = t }
            return
        }
        switch lower {
        case "z" where hasVowel && tone != .none:
            tone = .none
            return
        case "d":
            if applyStroke(up) { return }
        case "a", "e", "o":
            if applyCircumflex(lower, up) { return }
        case "w":
            if applyHorn(up) { return }
        default:
            break
        }
        chars.append(VChar(base: lower, upper: up))
    }

    /// VNI: 1-5 tones, 0 remove tone, 6 â ê ô, 7 ơ ư, 8 ă, 9 đ.
    private mutating func applyVNI(_ key: Character, _ up: Bool) {
        if key.isASCII, let d = key.wholeNumberValue {
            switch d {
            case 1...5 where hasVowel:
                let t = Tone(rawValue: d)!
                if tone == t { tone = .none; appendLiteral(key, false) } else { tone = t }
                return
            case 0 where hasVowel && tone != .none:
                tone = .none
                return
            case 6:
                if applyCircumflexAny() { return }
            case 7:
                if applyHorn(up, literal: "7", bases: ["u", "o"]) { return }
            case 8:
                if applyHorn(up, literal: "8", bases: ["a"]) { return }
            case 9:
                if applyStroke(up, literal: "9") { return }
            default:
                break
            }
        }
        chars.append(VChar(base: Character(key.lowercased()), upper: up))
    }

    /// VNI "6": circumflex on the last a/e/o of the nucleus that gives a valid spelling.
    private mutating func applyCircumflexAny() -> Bool {
        let (s, e) = Spelling.split(chars)
        let r = (s..<e).filter { "aeo".contains(chars[$0].base) }
        for i in r.reversed() where chars[i].mark != .circumflex {
            var t = self
            t.chars[i].mark = .circumflex
            if Spelling.isValid(t.chars) { self = t; return true }
        }
        if r.contains(where: { chars[$0].mark == .circumflex }) {
            for i in r where chars[i].mark == .circumflex { chars[i].mark = .none }
            appendLiteral("6", false)
            return true
        }
        return false
    }

    private mutating func appendLiteral(_ c: Character, _ up: Bool) {
        chars.append(VChar(base: c, upper: up))
        literal = true
    }

    private mutating func applyStroke(_ up: Bool, literal lit: Character = "d") -> Bool {
        guard let first = chars.first, first.base == "d" else { return false }
        if first.mark == .stroke { chars[0].mark = .none; appendLiteral(lit, up); return true }
        if chars.dropFirst().contains(where: { $0.base == "d" }) { return false }
        var t = self
        t.chars[0].mark = .stroke
        guard Spelling.isValid(t.chars) else { return false }
        self = t
        return true
    }

    private mutating func applyCircumflex(_ base: Character, _ up: Bool) -> Bool {
        let (s, e) = Spelling.split(chars)
        guard let idx = (s..<e).last(where: { chars[$0].base == base }) else { return false }
        if chars[idx].mark == .circumflex { chars[idx].mark = .none; appendLiteral(base, up); return true }
        var t = self
        t.chars[idx].mark = .circumflex
        guard Spelling.isValid(t.chars) else { return false }
        self = t
        return true
    }

    private mutating func applyHorn(_ up: Bool, literal lit: Character = "w",
                                    bases: Set<Character> = ["u", "o", "a"]) -> Bool {
        let (s, e) = Spelling.split(chars)
        let r = s..<e
        // "uo" -> "ươ"
        for i in r where bases.contains("u") && i + 1 < e && chars[i].base == "u" && chars[i + 1].base == "o"
            && !(chars[i].mark == .horn && chars[i + 1].mark == .horn) {
            var t = self
            t.chars[i].mark = .horn
            t.chars[i + 1].mark = .horn
            if Spelling.isValid(t.chars) { self = t; return true }
        }
        // single vowel, last to first
        for i in r.reversed() {
            guard bases.contains(chars[i].base) else { continue }
            let target: Mark
            switch chars[i].base {
            case "u", "o": target = .horn
            case "a": target = .breve
            default: continue
            }
            if chars[i].mark == target { continue }
            var t = self
            t.chars[i].mark = target
            if Spelling.isValid(t.chars) { self = t; return true }
        }
        // nothing new to apply: undo existing horn/breve
        let undoable: (VChar) -> Bool = { c in
            bases.contains(c.base) && (c.mark == .horn || c.mark == .breve)
        }
        if r.contains(where: { undoable(chars[$0]) }) {
            for i in r where undoable(chars[i]) { chars[i].mark = .none }
            appendLiteral(lit, up)
            return true
        }
        return false  // no standalone "w" -> "ư": type "uw"
    }

    /// Vietnamese tone placement. `modern`: oà/oè/uỳ instead of òa/òe/ùy.
    func tonePosition(modern: Bool) -> Int? {
        let (s, e) = Spelling.split(chars)
        if s == e { return chars.lastIndex(where: { $0.isVowel }) }
        let nuc = Array(s..<e)
        if let m = nuc.last(where: { [.circumflex, .breve, .horn].contains(chars[$0].mark) }) { return m }
        switch nuc.count {
        case 1:
            return nuc[0]
        case 2:
            if e < chars.count { return nuc[1] }                       // has final consonant
            let pair = String([chars[nuc[0]].base, chars[nuc[1]].base])
            if modern && ["oa", "oe", "uy"].contains(pair) { return nuc[1] }
            return nuc[0]
        default:
            return nuc[1]
        }
    }

    func render(modern: Bool) -> String {
        let pos = tone == .none ? nil : tonePosition(modern: modern)
        var out = ""
        for (i, c) in chars.enumerated() { out += VN.render(c, tone: i == pos ? tone : .none) }
        return out
    }
}

// MARK: - Composer

enum Composer {
    /// Deterministic: raw telex keys of one word -> displayed text.
    /// The whole word is recomputed on every key, so the tone mark always lands on the
    /// correct vowel (e.g. "khusyeen" -> "khuyến"). Non-Vietnamese spellings stay raw.
    static func compose(_ keys: [Character], modern: Bool, method: InputMethod = .telex) -> String {
        var w = Word()
        w.method = method
        for k in keys {
            w.apply(k)
            // once the word stops being Vietnamese, the whole word is plain text
            if !w.literal && !Spelling.isValid(w.chars) { return String(keys) }
        }
        return w.render(modern: modern)
    }

    /// Vietnamese text -> telex keys that compose back to it (nil if impossible).
    static func encode(_ s: String, method: InputMethod = .telex) -> [Character]? {
        let vni = method == .vni
        var keys: [Character] = []
        var toneKey: Character?
        for ch in s {
            let lower = Character(ch.lowercased())
            let up = ch != lower
            guard let info = VN.reverse[lower] else { return nil }
            let b = up ? Character(info.base.uppercased()) : info.base
            keys.append(b)
            switch info.mark {
            case .circumflex: keys.append(vni ? "6" : b)
            case .stroke: keys.append(vni ? "9" : b)
            case .horn: keys.append(vni ? "7" : "w")
            case .breve: keys.append(vni ? "8" : "w")
            case .none: break
            }
            if info.tone != .none {
                let t: Character = vni ? Character(String(info.tone.rawValue)) : info.tone.telexKey!
                if toneKey != nil { return nil }
                toneKey = t
            }
        }
        if let t = toneKey { keys.append(t) }
        return keys
    }
}

// MARK: - Engine

final class TelexEngine {
    var modern = false
    var method: InputMethod = .telex
    private(set) var keys: [Character] = []

    var isEmpty: Bool { keys.isEmpty }
    var output: String { Composer.compose(keys, modern: modern, method: method) }

    func reset() { keys.removeAll() }

    /// Loads an existing word so it can be edited further. False if it can't be
    /// represented exactly (then nothing changes).
    func load(_ word: String) -> Bool {
        guard let k = Composer.encode(word, method: method), Composer.compose(k, modern: modern, method: method) == word else { return false }
        keys = k
        return true
    }

    @discardableResult
    func push(_ c: Character) -> String {
        keys.append(c)
        return output
    }

    /// Deletes the last displayed character.
    /// Returns the new text and whether composition continues; if not, caller commits the text.
    func backspace() -> (text: String, composing: Bool) {
        var out = output
        guard !out.isEmpty else { reset(); return ("", false) }
        out.removeLast()
        if out.isEmpty { reset(); return ("", false) }
        if let k = Composer.encode(out, method: method), Composer.compose(k, modern: modern, method: method) == out {
            keys = k
            return (out, true)
        }
        reset()
        return (out, false)
    }
}
