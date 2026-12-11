import Foundation

var failures = 0
var count = 0

func check(_ keys: String, _ expected: String, modern: Bool = false, vni: Bool = false, line: Int = #line) {
    count += 1
    let got = Composer.compose(Array(keys), modern: modern, method: vni ? .vni : .telex)
    if got != expected {
        failures += 1
        print("FAIL line \(line): \"\(keys)\" -> \"\(got)\", expected \"\(expected)\"")
    }
}

// basic
check("vieetj", "việt")
check("Vieetj", "Việt")
check("VIEETJ", "VIỆT")
check("tieesng", "tiếng")
check("tieengs", "tiếng")
check("ddi", "đi")
check("DDi", "Đi")
check("dduowngf", "đường")
check("nguwowif", "người")
check("nguoiwf", "người")
check("nuwowcs", "nước")
check("trowif", "trời")
check("muwa", "mưa")
check("muaw", "mưa")
check("cuwus", "cứu")
check("tw", "tw")
check("w", "w")
check("tuw", "tư")
check("web", "web")
check("aw", "ă")
check("chuyeenj", "chuyện")
check("gioongs", "giống")
check("toans", "toán")
check("hoafng", "hoàng")
check("quas", "quá")
check("gias", "giá")
check("gif", "gì")
check("giuwx", "giữ")
check("khuya", "khuya")
check("ddaauf", "đầu")
check("xoay", "xoay")
check("ngoaif", "ngoài")
check("yeeu", "yêu")
check("dduwngs", "đứng")

// tone typed early is moved to the right vowel
check("khuyeens", "khuyến")
check("khusyeen", "khuyến")
check("tisene", "tiến")
check("hoaf", "hòa")
check("hofa", "hòa")

// tone style
check("hoaf", "hoà", modern: true)
check("thuys", "thúy")
check("thuys", "thuý", modern: true)
check("khoer", "khỏe")
check("khoer", "khoẻ", modern: true)
check("toanf", "toàn", modern: true)

// tone change / removal
check("asf", "à")
check("asz", "a")

// undo
check("ass", "as")
check("aaa", "aa")
check("ddd", "dd")
check("aww", "aw")
check("xooong", "xoong")

// english stays raw
check("class", "class")
check("windows", "windows")
check("hello", "hello")
check("zoo", "zoo")
check("string", "string")
check("facebook", "facebook")

// VNI
check("Vie65t", "Việt", vni: true)
check("Viet65", "Việt", vni: true)
check("ngu7o7i2", "người", vni: true)
check("nguoi72", "người", vni: true)
check("d9i", "đi", vni: true)
check("D9i", "Đi", vni: true)
check("khuye6n1", "khuyến", vni: true)
check("khu1ye6n", "khuyến", vni: true)
check("tie61ng", "tiếng", vni: true)
check("mu7a", "mưa", vni: true)
check("a8", "ă", vni: true)
check("a6", "â", vni: true)
check("chuye6n5", "chuyện", vni: true)
check("hoa2", "hòa", vni: true)
check("a11", "a1", vni: true)
check("a66", "a6", vni: true)
check("a10", "a", vni: true)
check("windows", "windows", vni: true)
check("tws", "tws", vni: true)
check("dduowngf", "dduowngf", vni: true)
check("abc1", "abc1", vni: true)

// backspace
let e = TelexEngine()
for c in "vieetj" { e.push(c) }
var r = e.backspace()
if r.text != "việ" || !r.composing { failures += 1; print("FAIL backspace: \(r)") }
e.push("t")
if e.output != "việt" { failures += 1; print("FAIL backspace+t: \(e.output)") }
r = e.backspace(); r = e.backspace(); r = e.backspace()
if r.text != "v" || !r.composing { failures += 1; print("FAIL backspace x3: \(r)") }
e.push("a"); e.push("s")
if e.output != "vá" { failures += 1; print("FAIL retype: \(e.output)") }
count += 4

// reopen a finished word: "hăns" + z -> "hăn", later reopened and toned again
let e2 = TelexEngine()
for c in "hansz" { e2.push(c) }
let ok = e2.load("hăn")
e2.push("s")
if !ok || e2.output != "hắn" { failures += 1; print("FAIL load+tone: \(ok) \(e2.output)") }
let e3 = TelexEngine()
if !e3.load("Việt") || e3.push("f") != "Viề" + "t" { failures += 1; print("FAIL load Việt: \(e3.output)") }
if e3.load("as") { failures += 1; print("FAIL load literal 'as' should be refused") }
count += 3

let e4 = TelexEngine()
e4.method = .vni
for c in "Vie65t" { e4.push(c) }
let r4 = e4.backspace()
e4.push("t")
if r4.text != "Việ" || !r4.composing || e4.output != "Việt" { failures += 1; print("FAIL vni backspace: \(r4) \(e4.output)") }
count += 1

print(failures == 0 ? "OK \(count) tests" : "\(failures)/\(count) FAILED")
exit(failures == 0 ? 0 : 1)
