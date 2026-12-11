// Registers and enables the input method so it shows in Keyboard > Input Sources.
import Carbon
import Foundation

let path = CommandLine.arguments[1]
let id = CommandLine.arguments[2]

let status = TISRegisterInputSource(URL(fileURLWithPath: path) as CFURL)
print("register: \(status == noErr ? "ok" : "error \(status)")")

let filter = [kTISPropertyInputSourceID as String: id] as CFDictionary
let list = (TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource]) ?? []
if list.isEmpty {
    print("input source not found yet: log out/in, then add it in System Settings > Keyboard > Input Sources")
}
for src in list {
    let st = TISEnableInputSource(src)
    print("enable: \(st == noErr ? "ok" : "error \(st)")")
}
