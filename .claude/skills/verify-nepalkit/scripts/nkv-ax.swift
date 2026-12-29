// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Dibas Sigdel
// Drives one NepalKit process through the Accessibility API, by pid, so it
// never touches another copy (the release app or another session's build).
// Elements are addressed by role and name. A name matches an element's
// description, title, identifier, value or placeholder; a trailing * matches a prefix;
// "after:<text>" names the first element of the role after that visible text,
// for controls with no label of their own. Role "*" matches any role. The search covers every window of the pid
// (the popover included) and its status item.
//
//   nkv-ax <pid> trusted                        exit 0 when this process may use AX
//   nkv-ax <pid> statusitem                     print the menu bar title
//   nkv-ax <pid> statusframe                    the status item's screen rectangle, x,y,w,h
//   nkv-ax <pid> click-status                   open or close the popover
//   nkv-ax <pid> open-popover                   open the popover unless it is open; it closes on its own
//   nkv-ax <pid> windows                        AX windows: role, title, frame
//   nkv-ax <pid> windowids                      on-screen CG window ids, for screencapture -l
//   nkv-ax <pid> tree [window]                  dump every window, or one (title, id, or prefix*)
//   nkv-ax <pid> find <role> <name>             print the first match, exit 1 if none
//   nkv-ax <pid> wait <role> <name> [seconds]   poll until it exists (default 10 s)
//   nkv-ax <pid> gone <role> <name> [seconds]   poll until it no longer exists
//   nkv-ax <pid> press <role> <name>            AXPress
//   nkv-ax <pid> set <role> <name> <text>       focus, then set AXValue
//   nkv-ax <pid> pick <role> <name> <item>      open a pop-up button and press a menu item
//   nkv-ax <pid> select <role> <name>           select it, or the row that holds it (sidebars, lists)
//   nkv-ax <pid> close <window>                 press its close button (title, id, or prefix*)
//   nkv-ax <pid> menu <menu> <item>             press an app menu item; the app has a menu bar only while a window is open
//   nkv-ax <pid> clip-save <file>               save every format on the user's clipboard
//   nkv-ax <pid> clip-restore <file>            put it back and delete the file
import AppKit
import ApplicationServices
import CoreGraphics
import Foundation

let args = CommandLine.arguments
guard args.count >= 3, let pid = pid_t(args[1]) else {
    FileHandle.standardError.write(Data("usage: nkv-ax <pid> <command> [args]\n".utf8))
    exit(2)
}
let app = AXUIElementCreateApplication(pid)
AXUIElementSetMessagingTimeout(app, 5)

func fail(_ message: String, code: Int32 = 1) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(code)
}

func attr(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    return AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success ? value : nil
}

func text(_ element: AXUIElement, _ name: String) -> String {
    switch attr(element, name) {
    case let string as String: string
    case let number as NSNumber: number.stringValue
    default: ""
    }
}

func children(_ element: AXUIElement) -> [AXUIElement] {
    (attr(element, kAXChildrenAttribute) as? [AXUIElement]) ?? []
}

func windows() -> [AXUIElement] {
    (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
}

func statusItems() -> [AXUIElement] {
    guard let bar = attr(app, "AXExtrasMenuBar") else { return [] }
    return children(bar as! AXUIElement)
}

func flatten(_ element: AXUIElement, depth: Int = 0, into list: inout [(AXUIElement, Int)]) {
    guard list.count < 5000 else { return }
    list.append((element, depth))
    for child in children(element) { flatten(child, depth: depth + 1, into: &list) }
}

func everything() -> [AXUIElement] {
    var list: [(AXUIElement, Int)] = []
    for root in windows() + statusItems() { flatten(root, into: &list) }
    return list.map(\.0)
}

func names(_ element: AXUIElement) -> [String] {
    [kAXDescriptionAttribute, kAXTitleAttribute, kAXIdentifierAttribute, kAXValueAttribute, kAXPlaceholderValueAttribute]
        .map { text(element, $0) }
}

func matches(_ element: AXUIElement, role: String, name: String) -> Bool {
    guard role == "*" || text(element, kAXRoleAttribute) == role else { return false }
    if name.hasSuffix("*") {
        let prefix = String(name.dropLast())
        return names(element).contains { !$0.isEmpty && $0.hasPrefix(prefix) }
    }
    return names(element).contains(name)
}

func find(_ role: String, _ name: String) -> AXUIElement? {
    let all = everything()
    guard name.hasPrefix("after:") else { return all.first { matches($0, role: role, name: name) } }
    // An unlabeled control: the first of its role after the visible text that labels it.
    guard let label = all.firstIndex(where: { names($0).contains(String(name.dropFirst(6))) }) else { return nil }
    return all[(label + 1)...].first { role == "*" || text($0, kAXRoleAttribute) == role }
}

func describe(_ element: AXUIElement) -> String {
    let role = text(element, kAXRoleAttribute)
    let parts = names(element)
    let enabled = (attr(element, kAXEnabledAttribute) as? Bool) == false ? " [disabled]" : ""
    let selected = (attr(element, kAXSelectedAttribute) as? Bool) == true ? " [selected]" : ""
    let placeholder = parts[4].isEmpty ? "" : " placeholder=\"\(parts[4])\""
    return "\(role) desc=\"\(parts[0])\" title=\"\(parts[1])\" id=\"\(parts[2])\" value=\"\(parts[3])\"\(placeholder)\(enabled)\(selected)"
}

func require(_ role: String, _ name: String) -> AXUIElement {
    guard let element = find(role, name) else { fail("not found: \(role) \"\(name)\"") }
    return element
}

func poll(seconds: Double, until done: () -> Bool) -> Bool {
    let deadline = Date.now.addingTimeInterval(seconds)
    while Date.now < deadline {
        if done() { return true }
        usleep(250_000)
    }
    return done()
}

func frame(_ element: AXUIElement) -> CGRect {
    var origin = CGPoint.zero
    var size = CGSize.zero
    if let value = attr(element, kAXPositionAttribute) {
        AXValueGetValue(value as! AXValue, .cgPoint, &origin)
    }
    if let value = attr(element, kAXSizeAttribute) {
        AXValueGetValue(value as! AXValue, .cgSize, &size)
    }
    return CGRect(origin: origin, size: size)
}

func perform(_ element: AXUIElement, _ action: String) {
    let result = AXUIElementPerformAction(element, action as CFString)
    guard result == .success else { fail("\(action) failed: \(result.rawValue) on \(describe(element))") }
}

let command = args[2]
let rest = Array(args.dropFirst(3))

switch command {
case "trusted":
    let trusted = AXIsProcessTrusted()
    print(trusted ? "trusted" : "not trusted: grant Accessibility to the app that runs this shell")
    exit(trusted ? 0 : 1)
case "statusitem":
    guard let item = statusItems().first else { fail("no status item for pid \(pid)") }
    print(text(item, kAXTitleAttribute).isEmpty ? text(item, kAXDescriptionAttribute) : text(item, kAXTitleAttribute))
case "statusframe":
    guard let item = statusItems().first else { fail("no status item for pid \(pid)") }
    let box = frame(item)
    print("\(Int(box.minX)),\(Int(box.minY)),\(Int(box.width)),\(Int(box.height))")
case "click-status":
    guard let item = statusItems().first else { fail("no status item for pid \(pid)") }
    perform(item, kAXPressAction)
case "open-popover":
    let isOpen = { find("AXRadioGroup", "Destination") != nil }
    // Just after a window closes, the popover can open and close again, so it must stay open.
    var staysOpen = isOpen()
    for _ in 0 ..< 3 where !staysOpen {
        guard let item = statusItems().first else { fail("no status item for pid \(pid)") }
        if !isOpen() { perform(item, kAXPressAction) }
        _ = poll(seconds: 2, until: isOpen)
        usleep(300_000)
        staysOpen = isOpen()
    }
    guard staysOpen else { fail("the popover did not open") }
    print("popover open")
case "windows":
    for window in windows() {
        let box = frame(window)
        print("\(text(window, kAXRoleAttribute)) \(text(window, kAXSubroleAttribute)) title=\"\(text(window, kAXTitleAttribute))\" "
            + "frame=\(Int(box.minX)),\(Int(box.minY)),\(Int(box.width)),\(Int(box.height))")
    }
case "windowids":
    let info = (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]]) ?? []
    for window in info where (window[kCGWindowOwnerPID as String] as? Int32) == pid {
        let id = window[kCGWindowNumber as String] as? Int ?? 0
        let layer = window[kCGWindowLayer as String] as? Int ?? 0
        let name = window[kCGWindowName as String] as? String ?? ""
        let bounds = window[kCGWindowBounds as String] as? [String: Double] ?? [:]
        let size = "\(Int(bounds["Width"] ?? 0))x\(Int(bounds["Height"] ?? 0))"
        print("\(id) layer=\(layer) size=\(size) name=\"\(name)\"")
    }
case "tree":
    let roots = rest.isEmpty ? windows() + statusItems() : windows().filter { matches($0, role: "AXWindow", name: rest[0]) }
    if roots.isEmpty { fail("no window named \"\(rest.first ?? "")\"") }
    for root in roots {
        var list: [(AXUIElement, Int)] = []
        flatten(root, into: &list)
        for (element, depth) in list {
            print(String(repeating: "  ", count: depth) + describe(element))
        }
    }
case "find":
    guard rest.count == 2 else { fail("usage: find <role> <name>", code: 2) }
    print(describe(require(rest[0], rest[1])))
case "wait", "gone":
    guard rest.count >= 2 else { fail("usage: \(command) <role> <name> [seconds]", code: 2) }
    let seconds = rest.count > 2 ? Double(rest[2]) ?? 10 : 10
    let wantPresent = command == "wait"
    let done = poll(seconds: seconds) { (find(rest[0], rest[1]) != nil) == wantPresent }
    guard done else { fail("timed out after \(seconds) s: \(rest[0]) \"\(rest[1])\" \(wantPresent ? "never appeared" : "is still there")") }
    if wantPresent, let element = find(rest[0], rest[1]) { print(describe(element)) } else { print("gone") }
case "press":
    guard rest.count == 2 else { fail("usage: press <role> <name>", code: 2) }
    let element = require(rest[0], rest[1])
    perform(element, kAXPressAction)
    print("pressed \(describe(element))")
case "set":
    guard rest.count == 3 else { fail("usage: set <role> <name> <text>", code: 2) }
    let element = require(rest[0], rest[1])
    AXUIElementSetAttributeValue(element, kAXFocusedAttribute as CFString, kCFBooleanTrue)
    let result = AXUIElementSetAttributeValue(element, kAXValueAttribute as CFString, rest[2] as CFString)
    guard result == .success else { fail("set failed: \(result.rawValue)") }
    print("set \(describe(element))")
case "pick":
    guard rest.count == 3 else { fail("usage: pick <role> <name> <item>", code: 2) }
    let element = require(rest[0], rest[1])
    perform(element, kAXPressAction)
    var item: AXUIElement?
    _ = poll(seconds: 3) {
        var list: [(AXUIElement, Int)] = []
        flatten(element, into: &list)
        item = list.map(\.0).first { text($0, kAXRoleAttribute) == "AXMenuItem" && text($0, kAXTitleAttribute) == rest[2] }
        return item != nil
    }
    guard let item else {
        perform(element, kAXCancelAction)
        fail("no menu item \"\(rest[2])\" under \(describe(element))")
    }
    perform(item, kAXPressAction)
    print("picked \"\(rest[2])\" in \(describe(element))")
case "select":
    guard rest.count == 2 else { fail("usage: select <role> <name>", code: 2) }
    var element: AXUIElement? = require(rest[0], rest[1])
    while let current = element, text(current, kAXRoleAttribute) != "AXRow", attr(current, kAXParentAttribute) != nil,
          text(current, kAXRoleAttribute) != "AXWindow" {
        element = (attr(current, kAXParentAttribute) as! AXUIElement)
    }
    let target = element.flatMap { text($0, kAXRoleAttribute) == "AXRow" ? $0 : nil } ?? require(rest[0], rest[1])
    let result = AXUIElementSetAttributeValue(target, kAXSelectedAttribute as CFString, kCFBooleanTrue)
    guard result == .success else { fail("select failed: \(result.rawValue) on \(describe(target))") }
    print("selected \(describe(target))")
case "close":
    guard let title = rest.first, let window = windows().first(where: { matches($0, role: "AXWindow", name: title) }) else {
        fail("no window named \"\(rest.first ?? "")\"")
    }
    guard let button = attr(window, kAXCloseButtonAttribute) else { fail("window has no close button") }
    perform(button as! AXUIElement, kAXPressAction)
    print("closed \(title)")
case "menu":
    guard rest.count == 2 else { fail("usage: menu <menu> <item>", code: 2) }
    guard let bar = attr(app, kAXMenuBarAttribute) else { fail("no app menu bar; open a window first") }
    guard let menu = children(bar as! AXUIElement).first(where: { text($0, kAXTitleAttribute) == rest[0] }) else { fail("no menu \"\(rest[0])\"") }
    var items: [(AXUIElement, Int)] = []
    flatten(menu, into: &items)
    guard let item = items.map(\.0).first(where: { text($0, kAXRoleAttribute) == "AXMenuItem" && text($0, kAXTitleAttribute) == rest[1] }) else {
        fail("no item \"\(rest[1])\" in \(rest[0])")
    }
    perform(item, kAXPressAction)
    print("pressed \(rest[0]) > \(rest[1])")
case "clip-save":
    guard let path = rest.first else { fail("usage: clip-save <file>", code: 2) }
    let items = (NSPasteboard.general.pasteboardItems ?? []).map { item in
        Dictionary(uniqueKeysWithValues: item.types.compactMap { type in item.data(forType: type).map { (type.rawValue, $0) } })
    }
    guard let data = try? PropertyListEncoder().encode(items),
          FileManager.default.createFile(atPath: path, contents: data, attributes: [.posixPermissions: 0o600])
    else { fail("could not save the clipboard to \(path)") }
    print("saved \(items.count) clipboard item(s)")
case "clip-restore":
    guard let path = rest.first, let data = FileManager.default.contents(atPath: path),
          let saved = try? PropertyListDecoder().decode([[String: Data]].self, from: data)
    else { fail("no saved clipboard at \(rest.first ?? "")") }
    let items = saved.map { formats in
        let item = NSPasteboardItem()
        for (type, value) in formats { item.setData(value, forType: NSPasteboard.PasteboardType(type)) }
        return item
    }
    NSPasteboard.general.clearContents()
    guard items.isEmpty || NSPasteboard.general.writeObjects(items) else { fail("could not restore the clipboard from \(path)") }
    try? FileManager.default.removeItem(atPath: path)
    print("restored \(items.count) clipboard item(s)")
default:
    fail("unknown command \(command)", code: 2)
}
