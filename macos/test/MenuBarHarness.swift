import AppKit
import Combine
import WebKit

// Minimal service stand-in: exercise the real native controller without
// opening a user's library, starting a service, or ejecting a real drive.
final class ArchiveService: ObservableObject {
    struct Disconnection {
        enum State { case finishing, released, unplugged }
        var state: State
        var volume: String
        var note: String?
    }
    @Published var url: URL? = URL(string: "http://menu-bar-test.invalid/")
    @Published var libraryConnection: String?
    var hasConnectedLibrary = true
    var managedApplication = false
    var noLibrarySelected = false
    var libraryOperation: String?
    var error: String?
    var setupError: String?
    var disconnected: Disconnection?
    var setupNeeded = false
    var settingUp = false
    var ejecting = false
    var status = "Starting…"
    var ejectRequested = false
    var ejectFailure: String?
    func localRequest(_ path: String, method: String = "GET") -> URLRequest? {
        guard let url, let target = URL(string: path, relativeTo: url) else { return nil }
        var request = URLRequest(url: target); request.httpMethod = method
        request.setValue("Bearer fixture-token", forHTTPHeaderField: "Authorization")
        return request
    }
    func ejectLibrary(reply: @escaping (String?) -> Void) { ejectRequested = true; reply(ejectFailure) }
}
final class ArchiveWKWebView: WKWebView {}

final class MenuFixture: URLProtocol {
    static var activity = false
    static var activityLabel = "Indexing captures"
    static var activityExtra: [String: Any] = [:]
    static var ejectable = true
    static var failure = ""
    static var indexRequested = false
    static var usageFailure = false
    static var usageRequests = 0
    static var humanWords = 3240
    private static let usageGate = NSLock()
    private static var holdUsage = false
    private static var heldUsage = 0
    private static var canceledUsage = 0
    private var waitingUsage = false
    static func holdNextUsageRequest() { usageGate.withLock { holdUsage = true } }
    static var waitingUsageRequests: Int { usageGate.withLock { heldUsage } }
    static var canceledUsageRequests: Int { usageGate.withLock { canceledUsage } }
    static var indexFailure = false
    static var statusFailure = false
    override class func canInit(with request: URLRequest) -> Bool { request.url?.host == "menu-bar-test.invalid" }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        precondition(request.value(forHTTPHeaderField: "Authorization") == "Bearer fixture-token")
        let path = request.url!.path
        let value: [String: Any]
        if path == "/api/menu-bar/usage" {
            Self.usageRequests += 1
            if Self.usageGate.withLock({
                if !Self.holdUsage { return false }
                Self.holdUsage = false
                Self.heldUsage += 1
                waitingUsage = true
                return true
            }) { return }
            if Self.usageFailure {
                client?.urlProtocol(self, didFailWithError: NSError(domain: NSURLErrorDomain, code: NSURLErrorTimedOut))
                return
            }
            value = ["period": URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "period" })?.value ?? "today", "human_words": Self.humanWords, "tokens": 1200000, "co2e_g": 18.25, "cost_usd": 8.42]
        } else if path == "/api/sync/check" {
            Self.indexRequested = true
            if Self.indexFailure {
                client?.urlProtocol(self, didFailWithError: NSError(domain: NSURLErrorDomain, code: NSURLErrorCannotConnectToHost))
                return
            }
            value = ["accepted": true]
        } else {
            if Self.statusFailure {
                client?.urlProtocol(self, didFailWithError: NSError(domain: NSURLErrorDomain, code: NSURLErrorCannotConnectToHost))
                return
            }
            value = ["settings": MenuBarPreferences.defaults.merging(["cost": true, "backup": true, "space": true, "index": true, "eject": true]) { _, new in new },
                "error": Self.failure, "indexed_at": "2026-10-13T10:40:00Z", "backup_at": "2026-10-13T07:40:00Z",
                "library": ["library_dir": "/Volumes/Archive SSD/Pharos", "activities": Self.activity ? [["kind": "index", "label": Self.activityLabel, "progress": 0.42].merging(Self.activityExtra) { _, extra in extra }] : [], "drive": ["ejectable": Self.ejectable, "name": "Archive SSD"]],
                "storage": ["sizes": ["library_bytes": 12400000000], "free_bytes": 286000000000]]
        }
        let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "application/json"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: try! JSONSerialization.data(withJSONObject: value))
        client?.urlProtocolDidFinishLoading(self)
    }
    override func stopLoading() {
        Self.usageGate.withLock {
            if waitingUsage {
                waitingUsage = false
                Self.heldUsage -= 1
                Self.canceledUsage += 1
            }
        }
    }
}

@main struct MenuBarHarness {
    static func pump(_ predicate: () -> Bool, line: UInt = #line) {
        let end = Date().addingTimeInterval(5)
        while !predicate() && Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
        precondition(predicate(), "Timed out waiting for native menu (line \(line))")
    }
    static func menu(_ controller: MenuBarController) -> NSMenu {
        let item = Mirror(reflecting: controller).children.first { $0.label == "item" }!.value as! NSStatusItem
        return item.menu!
    }
    static func main() {
        let currencyLocale = Locale(identifier: "en_US")
        for (value, expected): (Double, String) in [(0, "$0.00"), (0.0001, "$0.00"), (12.3456, "$12.35"), (99.99, "$99.99"), (99.995, "$100"), (100, "$100"), (1234.56, "$1,235"), (-1234.56, "-$1,235"), (-0.0001, "$0.00")] {
            precondition(MenuBarController.dollars(value, locale: currencyLocale) == expected)
        }
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.accessory)
        URLProtocol.registerClass(MenuFixture.self)
        let suite = "pharos-menu-test-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        precondition(MenuBarPreferences([:]).usagePeriod == "today")
        precondition(MenuBarPreferences(["enabled": true]).usagePeriod == "24h")
        precondition(MenuBarPreferences(["usagePeriod": "today"]).saved["usagePeriod"] as? String == "today")
        let service = ArchiveService()
        // The Mac running this may sit unused; the checks below say when it is.
        MenuBarController.secondsSinceInput = { 0 }
        let controller = MenuBarController(service: service, defaults: defaults)
        let menu = menu(controller)
        pump { menu.items.contains { $0.title == "Pharos · Idle" } && menu.items.contains { $0.attributedTitle?.string.contains("3,240") == true } }
        // The managed broker URL stays the same through a library switch.
        // Old totals must disappear immediately and the 60-second throttle
        // must not defer the new library's usage request.
        let brokerURL = service.url
        let initialUsageRequests = MenuFixture.usageRequests
        let canceledUsageRequests = MenuFixture.canceledUsageRequests
        MenuFixture.holdNextUsageRequest()
        controller.invalidateUsage()
        pump { MenuFixture.waitingUsageRequests == 1 }
        MenuFixture.humanWords = 8765
        service.libraryConnection = "library-b:2:true"
        controller.refresh()
        precondition(service.url == brokerURL)
        precondition(!menu.items.contains { $0.attributedTitle?.string.contains("3,240") == true }, "Library A totals survived the switch")
        pump { MenuFixture.usageRequests >= initialUsageRequests + 2 && MenuFixture.canceledUsageRequests > canceledUsageRequests && menu.items.contains { $0.attributedTitle?.string.contains("8,765") == true } }
        service.hasConnectedLibrary = false
        service.libraryConnection = "library-b:3:false"
        controller.refresh()
        precondition(!menu.items.contains { $0.attributedTitle?.string.contains("8,765") == true }, "Released library totals remain visible")
        let releasedUsageRequests = MenuFixture.usageRequests
        controller.invalidateUsage()
        precondition(MenuFixture.usageRequests == releasedUsageRequests, "Released library fetched usage")
        // A selected library whose service is not up (starting, respawning,
        // stopped for a delivery) is still work, not "no library".
        let neutralDot = Mirror(reflecting: controller).children.first { $0.label == "dot" }!.value as! MenuBarDot
        precondition(menu.items.contains { $0.title == "Pharos · Working" }, "A selected library's service starting must read as Working")
        precondition(menu.items.contains { $0.title == "Waiting for the library…" })
        precondition(neutralDot.color == .systemYellow)
        precondition(menu.items.first { $0.title == "Index changes now" }?.isEnabled != true, "No service to index with")
        // With no library selected the menu is idle, not checking forever.
        service.noLibrarySelected = true
        controller.refresh()
        precondition(menu.items.contains { $0.title == "Pharos · No library connected" }, "No library must not read as Working")
        precondition(neutralDot.color == .systemGray)
        precondition(menu.items.first { $0.title == "Index changes now" }?.isEnabled != true, "No library to index")
        // With nothing selected, a broker operation that writes a drive
        // (creating or recovering a library) is still work.
        service.noLibrarySelected = false
        service.libraryOperation = "Restoring the library from the backup"
        controller.refresh()
        precondition(menu.items.contains { $0.title == "Pharos · Working" }, "A broker operation must read as Working")
        precondition(menu.items.contains { $0.title == "Restoring the library from the backup" })
        precondition(neutralDot.color == .systemYellow)
        service.libraryOperation = nil
        MenuFixture.humanWords = 3240
        service.hasConnectedLibrary = true
        service.libraryConnection = "library-a:4:true"
        controller.refresh()
        pump { menu.items.contains { $0.title == "Pharos · Idle" } && menu.items.contains { $0.attributedTitle?.string.contains("3,240") == true } }
        let visible = menu.items.filter { !$0.isHidden && !$0.isSeparatorItem }.map { String($0.title.split(separator: "\t")[0]) }
        precondition(visible.first == "Open Pharos")
        precondition(!visible.contains("No work running"))
        let words = menu.items.first { $0.title.hasPrefix("Words typed") }!
        let baselineWidth = menu.size.width
        let baselineValueEdge = words.attributedTitle!.size().width
        let titleInsets = MenuBarController.menuTitleInsets(font: menu.font!, submenu: true)
        precondition(baselineWidth - baselineValueEdge <= titleInsets + 2, "Values must reach the menu's trailing text edge before the submenu gutter")
        // A wider native item changes the menu's width without changing usage.
        let wideAction = NSMenuItem(title: String(repeating: "W", count: 40), action: nil, keyEquivalent: "")
        menu.addItem(wideAction)
        controller.refresh()
        let expandedWidth = menu.size.width
        let expandedValueEdge = words.attributedTitle!.size().width
        precondition(expandedWidth > baselineWidth)
        precondition(abs((expandedWidth - baselineWidth) - (expandedValueEdge - baselineValueEdge)) < 2, "Value alignment must follow the full menu width")
        menu.removeItem(wideAction)
        controller.refresh()
        precondition(abs(menu.size.width - baselineWidth) < 2, "Menus must shrink after a wider item goes away")
        let busyLabel = "Manual sync: evaluating findings while checking every captured conversation and its retained tool results"
        MenuFixture.activityLabel = busyLabel
        MenuFixture.activity = true
        controller.refresh()
        pump { menu.items.contains { $0.title.contains("Manual sync:") } }
        let detail = menu.items.first { $0.title.hasPrefix("Manual sync:") }!
        precondition(detail.title.contains("\n"), "Long status must wrap")
        precondition(detail.title.replacingOccurrences(of: "\n", with: " ") == busyLabel + " · stage 42%", "Wrapping must retain the complete status")
        precondition(menu.size.width <= baselineWidth + 2, "Status must not widen the menu")
        // A whole-operation forecast reads as time left, not the stage's.
        MenuFixture.activityLabel = "Capture & index"
        MenuFixture.activityExtra = ["estimated_completion_at": ISO8601DateFormatter().string(from: Date().addingTimeInterval(150)), "estimated_completion_scope": "operation"]
        controller.refresh()
        pump { menu.items.contains { $0.title.replacingOccurrences(of: "\n", with: " ").hasPrefix("Capture & index · stage 42% · about") && $0.title.replacingOccurrences(of: "\n", with: " ").hasSuffix(" min left") } }
        MenuFixture.activityExtra["estimated_completion_scope"] = "stage"
        controller.refresh()
        pump { menu.items.contains { $0.title.replacingOccurrences(of: "\n", with: " ").hasPrefix("Capture & index · stage 42% · about") && $0.title.replacingOccurrences(of: "\n", with: " ").hasSuffix(" min for this stage") } }
        MenuFixture.activityExtra = [:]
        // The broker state the menu derives "no library" and library
        // operations from.
        let library: [String: Any] = ["id": "a", "available": true, "connected": false]
        let idle = ManagedLibraryStatus.answered(["selected": "a", "libraries": [library], "busy": false])!
        precondition(!idle.noLibrary && idle.operation == nil && !idle.connected, "A selected library starting is not no library")
        precondition(ManagedLibraryStatus().noLibrary == false, "Before the broker answers, nothing is known")
        let none = ManagedLibraryStatus.answered(["selected": "", "libraries": [library], "busy": false, "job": ["state": "complete", "phase": "done"]])!
        precondition(none.noLibrary && none.operation == nil)
        let unavailable = ManagedLibraryStatus.answered(["selected": "a", "libraries": [["id": "a", "available": false]]])!
        precondition(unavailable.noLibrary)
        let recovering = ManagedLibraryStatus.answered(["selected": "", "libraries": [], "busy": true, "job": ["state": "running", "phase": "Restoring the backup"]])!
        precondition(!recovering.noLibrary && recovering.operation == "Restoring the backup")
        let busy = ManagedLibraryStatus.answered(["selected": "", "libraries": [], "busy": true])!
        precondition(busy.operation == ManagedLibraryStatus.unanswered)
        precondition(ManagedLibraryStatus.answered(["error": "x"]) == nil, "Not a state document")
        // A failed or timed-out request (the broker holding its lock while it
        // creates a library) keeps "Finishing" until an answer says idle.
        let failed = none.failedRequest(timedOut: true)
        precondition(none.failedRequest(timedOut: false) == none, "A connection or parse error keeps the last answer")
        precondition(ManagedLibraryStatus().failedRequest(timedOut: false).operation == nil, "No phantom operation before the first answer")
        precondition(!failed.noLibrary && failed.operation == ManagedLibraryStatus.unanswered)
        precondition(failed.current(pendingFor: nil) == failed)
        precondition(none.current(pendingFor: 3) == none && none.current(pendingFor: 7).operation == ManagedLibraryStatus.unanswered)
        precondition(recovering.unansweredRequest().operation == "Restoring the backup")
        // /api/app/operations answers while /api/app/state waits on a create:
        // its running operation keeps the menu from saying no library.
        let creating = ["app": ["operations": [["state": "running", "verb": "Creating the library", "label": "Create a library"],
                                               ["state": "succeeded", "verb": "Opening the library"]]]]
        precondition(ManagedLibraryStatus.runningBrokerOperations(creating) == ["Creating the library"])
        precondition(ManagedLibraryStatus.runningBrokerOperations(["error": "x"]) == nil, "Not an operations document")
        let moving = ["app": ["operations": [["state": "running", "verb": "Copying the library", "step": ["name": "Copying conversations"]]]]]
        precondition(ManagedLibraryStatus.runningBrokerOperations(moving) == ["Copying conversations"])
        let whileCreating = none.withBrokerOperations(["Creating the library"])
        precondition(!whileCreating.noLibrary && whileCreating.activeOperation == "Creating the library")
        precondition(whileCreating.withBrokerOperations([]).noLibrary, "Once it ends, no library again")
        precondition(recovering.withBrokerOperations([]).activeOperation == "Restoring the backup", "An older broker's job still counts")
        // A service start waiting for a catalog upgrade carries its step and
        // estimate; ended operations and other ones carry none.
        let upgrading: [String: Any] = ["app": ["operations": [
            ["state": "succeeded", "catalog_upgrade": ["step": 1, "steps": 8, "step_name": "Old"]],
            ["state": "running", "verb": "Starting the library's service", "step": ["name": "Upgrade the library's catalog"],
             "catalog_upgrade": ["step": 3, "steps": 8, "step_name": "Update request timings", "work": ["Build a new index on tool_calls (2.0M rows)"],
                                 "started_at": "2026-11-15T03:01:02.134Z", "label": "about 3–6 min left", "basis": "Estimated from earlier upgrades and table sizes"]]]]]
        var upgradingOperation = ((upgrading["app"] as! [String: Any])["operations"] as! [[String: Any]])
        var upgradeValue = upgradingOperation[1]["catalog_upgrade"] as! [String: Any]
        upgradeValue["segments"] = [["name": "Update tables and indexes", "state": "done", "fraction": 0.3, "seconds": 37.4],
                                    ["name": "Update request timings", "state": "running", "fraction": 0.7]]
        upgradeValue["fraction_done"] = 0.3
        upgradingOperation[1]["catalog_upgrade"] = upgradeValue
        let segmented = CatalogUpgrade.running(["app": ["operations": upgradingOperation]])!
        precondition(segmented.done == 0.3 && segmented.finishedSteps == 1 && segmented.segments[0].seconds == 37.4 && segmented.segments[1].seconds == nil)
        precondition(CatalogUpgrade.duration(37.4) == "37 s" && CatalogUpgrade.duration(197) == "3 min 17 s" && CatalogUpgrade.duration(0.3) == "<1 s")
        let upgrade = CatalogUpgrade.running(upgrading)!
        precondition(upgrade.segments.isEmpty && upgrade.done == 0, "An older broker's upgrade has no bar")
        precondition(upgrade.stepLine == "Step 3 of 8: Update request timings" && upgrade.work == ["Build a new index on tool_calls (2.0M rows)"])
        precondition(upgrade.basis == "Estimated from earlier upgrades and table sizes")
        let started = upgrade.startedAt!
        precondition(upgrade.timeLine(at: started.addingTimeInterval(130)) == "about 3–6 min left · 2 min 10 s so far")
        precondition(CatalogUpgrade.running(creating) == nil && CatalogUpgrade.running(["error": "x"]) == nil)
        precondition(CatalogUpgrade(["label": "No estimate yet"]).timeLine(at: Date()) == "No estimate yet" && CatalogUpgrade([:]).stepLine == nil)
        precondition(ManagedLibraryStatus.runningBrokerOperations(upgrading) == ["Upgrade the library's catalog"])
        // The unified activity flag's line comes from the snapshot's words.
        let indexing: [String: Any] = ["eject": ["verdict": "safe-in"], "operations": [
            ["state": "running", "label": "Index changes", "priority": "foreground", "step": ["index": 3, "count": 6, "name": "Claude Code"], "time": ["label": "about 3–6 min"]],
            ["state": "running", "label": "Index the Search view", "priority": "background"]], "attention": []]
        precondition(UnifiedMenuStatus.from(indexing) == UnifiedMenuStatus(state: .working, detail: "Index changes · step 3 of 6 · Claude Code · about 3–6 min"))
        precondition(UnifiedMenuStatus.from(["eject": ["verdict": "safe", "headline": "Safe to eject"], "operations": [["state": "succeeded", "label": "Back up"]], "attention": []])
            == UnifiedMenuStatus(state: .idle, detail: "Safe to eject"), "Idle, the detail is the verdict's headline")
        let failing: [String: Any] = ["eject": ["verdict": "safe"], "operations": [], "attention": [["severity": "warning", "title": "Interrupted"], ["severity": "error", "title": "The last backup failed"]]]
        precondition(UnifiedMenuStatus.from(failing) == UnifiedMenuStatus(state: .attention, detail: "The last backup failed"), "An error outranks a warning")
        let broker: [String: Any] = ["libraries": [["selected": true, "snapshot": ["eject": ["verdict": "safe"], "operations": []]]],
                                     "app": ["operations": [["state": "running", "label": "Copy library", "state_label": "Copying the library"]]], "attention": []]
        precondition(UnifiedMenuStatus.from(broker)?.state == .working, "A broker operation is work")
        precondition(UnifiedMenuStatus.from(["libraries": [], "app": ["operations": []], "attention": []]) == nil, "No library: the app's own rules decide")
        let font = NSFont.menuFont(ofSize: 13)
        for text in [String(repeating: "conversation/", count: 20), "👩🏽‍💻 日本語の会話を読み込み、ライブラリのインデックスを更新しています。"] {
            let wrapped = MenuBarController.wrappedMenuTitle(text, width: 160, font: font)
            precondition(wrapped.size().width <= 162, "Unbroken and multilingual text must fit")
            precondition(wrapped.string.replacingOccurrences(of: "\n", with: "").replacingOccurrences(of: " ", with: "") == text.replacingOccurrences(of: " ", with: ""))
        }
        if let output = ProcessInfo.processInfo.environment["PHAROS_MENU_SCREENSHOT"] {
            // Capture only this test's native menu; no service or user library.
            DispatchQueue.main.async {
                if let view = NSApp.windows.first(where: { $0.isVisible && $0.level == .popUpMenu })?.contentView,
                   let image = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                    view.displayIfNeeded()
                    view.cacheDisplay(in: view.bounds, to: image)
                    if let data = image.representation(using: .png, properties: [:]) { try! data.write(to: URL(fileURLWithPath: output)) }
                }
                menu.cancelTracking()
            }
            let screen = NSScreen.main!.visibleFrame
            menu.popUp(positioning: nil, at: NSPoint(x: screen.midX, y: screen.maxY - 80), in: nil)
        }
        MenuFixture.activityLabel = "Indexing captures"
        MenuFixture.activity = false
        controller.refresh()
        pump { menu.items.contains { $0.title == "Pharos · Idle" } }
        let indexed = visible.firstIndex { $0.hasPrefix("Indexed ") }!
        precondition(visible[indexed + 1] == "Index changes now")
        precondition(visible.suffix(2) == ["Eject Archive SSD", "Quit Pharos"])
        let metrics = visible.filter { ["Words typed", "Tokens used", "Estimated CO₂e", "Estimated API cost", "Last backup", "Library size"].contains($0) }
        precondition(metrics == ["Words typed", "Tokens used", "Estimated API cost", "Estimated CO₂e", "Last backup", "Library size"])
        controller.applyPreferences(["words": false, "tokens": true, "carbon": true])
        precondition(!menu.items.contains { $0.title.hasPrefix("Words typed") && !$0.isHidden })
        precondition(!menu.items.first { $0.title.hasPrefix("Tokens used") }!.isHidden)
        // The same corrupt/legacy inputs are normalized by JS, Go, and Swift.
        let fixturesURL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("testdata/menu-bar-layout.json")
        let fixtures = try! JSONSerialization.jsonObject(with: Data(contentsOf: fixturesURL)) as! [[String: Any]]
        for fixture in fixtures {
            let prefs = MenuBarPreferences(fixture["saved"] as! [String: Any])
            precondition(prefs.order == fixture["order"] as! [String], fixture["name"] as! String)
            precondition(prefs["enabled"] == fixture["enabled"] as! Bool)
            precondition(MenuBarPreferences(prefs.saved).order == prefs.order, "Order must survive the native cache")
        }
        let shortcuts = [("search", "Search conversations", "/library"), ("analyze", "Analyze usage", "/analyze"),
                         ("optimize", "Optimize", "/findings"), ("capture", "Background Processing", "/settings/sync"),
                         ("health", "Library health", "/settings"), ("sources", "Manage sources", "/settings/sources")]
        precondition(shortcuts.allSatisfy { MenuBarPreferences()[$0.0] } && MenuBarPreferences()["finder"], "Shortcuts default on and remain customizable")
        controller.applyPreferences(["layoutVersion": 2, "order": ["open"] + shortcuts.map { $0.0 } + ["finder", "status", "settings", "quit"]])
        var shortcutOpened = false
        controller.openWindow = { shortcutOpened = true }
        for (_, title, path) in shortcuts {
            let item = menu.items.first { $0.title == title }!
            shortcutOpened = false
            NSApp.sendAction(item.action!, to: item.target, from: item)
            precondition(shortcutOpened, "Shortcut must reopen a closed window")
            precondition(Mirror(reflecting: controller).children.first { $0.label == "pendingPath" }!.value as? String == path)
        }
        controller.openWindow = nil
        let finder = menu.items.first { $0.title == "Show library in Finder" }!
        var revealed: URL?
        controller.revealInFinder = { revealed = $0 }
        precondition(finder.isEnabled)
        NSApp.sendAction(finder.action!, to: finder.target, from: finder)
        precondition(revealed?.path == "/Volumes/Archive SSD/Pharos")
        service.ejecting = true
        controller.refresh()
        precondition(!finder.isEnabled, "Do not reveal a library while ejecting it")
        revealed = nil
        NSApp.sendAction(finder.action!, to: finder.target, from: finder)
        precondition(revealed == nil)
        service.ejecting = false
        // Logs defaults on; it opens Settings → Logs at each source.
        precondition(MenuBarPreferences()["logs"], "Logs defaults on")
        controller.applyPreferences(["layoutVersion": 2, "order": ["open", "logs", "status", "settings", "quit"]])
        let logs = menu.items.first { $0.title.hasPrefix("Logs & crash reports") && !$0.isHidden }!
        let logSources = logs.submenu!.items.filter { !$0.isSeparatorItem }
        precondition(logs.image != nil && logSources.map(\.title) == MenuBarController.logSources.map(\.1))
        controller.openWindow = {}
        NSApp.sendAction(logSources.last!.action!, to: logSources.last!.target, from: logSources.last!)
        precondition(Mirror(reflecting: controller).children.first { $0.label == "pendingPath" }!.value as? String == "/settings/logs?log_source=crashes")
        controller.openWindow = nil
        controller.applyPreferences(["layoutVersion": 2, "order": ["quit", "tokens", "space", "open", "status", "settings", "words"]])
        let reordered = menu.items.filter { !$0.isHidden && !$0.isSeparatorItem }.map { String($0.title.split(separator: "\t")[0]) }
        precondition(reordered.first == "Quit Pharos")
        precondition(reordered.firstIndex(of: "Tokens used")! < reordered.firstIndex(of: "Library size")!)
        precondition(reordered.firstIndex(of: "Library size")! < reordered.firstIndex(of: "Open Pharos")!)
        precondition(reordered.last == "Words typed")
        precondition(defaults.dictionary(forKey: "menuBarPreferences")?["order"] as? [String] == ["quit", "tokens", "space", "open", "status", "settings", "words"])
        precondition(menu.items.filter { $0.isSeparatorItem }.isEmpty, "Explicit layouts must not gain automatic dividers")
        controller.applyPreferences(["layoutVersion": 2, "order": ["open", "separator:4", "status", "separator:1", "settings", "quit"]])
        precondition(menu.items.filter { $0.isSeparatorItem }.count == 2, "Render each saved divider")
        let openPosition = menu.items.firstIndex { $0.title == "Open Pharos" }!
        precondition(menu.items[openPosition + 1].isSeparatorItem)
        controller.applyPreferences(["layoutVersion": 2, "order": ["open", "status", "settings", "quit"]])
        precondition(menu.items.filter { $0.isSeparatorItem }.isEmpty, "All dividers can be removed")
        controller.applyPreferences(["order": ["eject", "open", "status", "settings", "quit"]])
        MenuFixture.ejectable = false
        controller.refresh()
        pump { !menu.items.contains { $0.title.hasPrefix("Eject ") } }
        precondition(menu.items.first?.isSeparatorItem == false, "Unavailable actions must not leave an empty section")
        MenuFixture.ejectable = true
        controller.applyPreferences(["enabled": false])
        precondition(defaults.dictionary(forKey: "menuBarPreferences")?["enabled"] as? Bool == false)
        controller.applyPreferences(MenuBarPreferences.defaults.merging(["cost": true, "backup": true, "space": true, "index": true, "eject": true]) { _, new in new })
        let reopenedMenu = Self.menu(controller)
        let dot = Mirror(reflecting: controller).children.first { $0.label == "dot" }!.value as! MenuBarDot
        MenuFixture.usageFailure = true
        controller.invalidateUsage()
        pump { reopenedMenu.items.contains { $0.title == "Usage unavailable" && !$0.isHidden } }
        precondition(reopenedMenu.items.contains { $0.title == "Pharos · Idle" })
        precondition(dot.color == .systemGreen)
        precondition(reopenedMenu.items.first { $0.title == "View error…" }!.isHidden)
        MenuFixture.activity = true
        controller.refresh()
        pump { reopenedMenu.items.contains { $0.title == "Pharos · Working" } }
        precondition(dot.color == .systemYellow)
        precondition(reopenedMenu.items.first { $0.title == "View error…" }!.isHidden)
        MenuFixture.activity = false
        controller.refresh()
        pump { reopenedMenu.items.contains { $0.title == "Pharos · Idle" } }
        // An unused Mac's menu bar asks for no usage; the fetches below show
        // it asking again once someone is back.
        let watched = MenuFixture.usageRequests
        MenuBarController.secondsSinceInput = { 600 }
        controller.invalidateUsage()
        precondition(MenuFixture.usageRequests == watched, "An unused Mac fetched usage")
        MenuBarController.secondsSinceInput = { 0 }
        controller.applyPreferences(["words": false, "tokens": false, "carbon": false, "cost": false])
        let usageRequests = MenuFixture.usageRequests
        controller.invalidateUsage()
        precondition(MenuFixture.usageRequests == usageRequests)
        precondition(dot.color == .systemGreen)
        precondition(!reopenedMenu.items.contains { $0.title == "Usage unavailable" && !$0.isHidden })
        precondition(reopenedMenu.items.first { $0.title == "View error…" }!.isHidden)
        MenuFixture.usageFailure = false
        controller.applyPreferences(MenuBarPreferences.defaults.merging(["cost": true, "backup": true, "space": true, "index": true, "eject": true]) { _, new in new })
        controller.invalidateUsage()
        pump { reopenedMenu.items.contains { $0.attributedTitle?.string.contains("3,240") == true } }
        MenuFixture.activity = true
        controller.refresh()
        pump { reopenedMenu.items.contains { $0.title == "Pharos · Working" } }
        precondition(!reopenedMenu.items.first { $0.title == "Index changes now" }!.isEnabled)
        MenuFixture.failure = "Source permission denied"
        controller.refresh()
        pump { reopenedMenu.items.contains { $0.title == "Pharos · Needs attention" } }
        precondition(!reopenedMenu.items.first { $0.title == "View error…" }!.isHidden)
        MenuFixture.activity = false; MenuFixture.failure = ""
        controller.refresh()
        pump { reopenedMenu.items.contains { $0.title == "Pharos · Idle" } }
        var opened = false
        controller.openWindow = { opened = true }
        controller.showWindow(path: "/settings/preferences")
        precondition(opened, "Menu must reopen a closed main window")
        // SwiftUI can retain an NSWindow after closing its scene. Opening
        // that stale window directly can leave it without its web content.
        let closedWindow = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 200), styleMask: .titled, backing: .buffered, defer: false)
        closedWindow.isReleasedWhenClosed = false
        closedWindow.close()
        controller.window = closedWindow
        opened = false
        controller.showWindow()
        precondition(opened, "A retained closed window must reopen through SwiftUI")
        controller.window = nil
        let index = reopenedMenu.items.first { $0.title == "Index changes now" }!
        NSApp.sendAction(index.action!, to: index.target, from: index)
        pump { MenuFixture.indexRequested }
        let eject = reopenedMenu.items.first { $0.title.hasPrefix("Eject Archive") }!
        NSApp.sendAction(eject.action!, to: eject.target, from: eject)
        precondition(service.ejectRequested, "Eject must use the existing release flow")
        pump { index.isEnabled }
        for action in [index, eject] {
            MenuFixture.statusFailure = true
            MenuFixture.indexFailure = true
            service.ejectFailure = "Library is busy; cannot eject."
            NSApp.sendAction(action.action!, to: action.target, from: action)
            pump { Mirror(reflecting: controller).children.first { $0.label == "actionError" }!.value as? String != nil }
            precondition(dot.color == .systemRed)
            controller.applyPreferences(["index": false, "eject": false])
            MenuFixture.statusFailure = false
            pump {
                controller.refresh()
                return reopenedMenu.items.contains { $0.title == "Pharos · Idle" }
            }
            precondition(dot.color == .systemGreen)
            precondition(reopenedMenu.items.first { $0.title == "View error…" }!.isHidden)
            precondition(index.isHidden && eject.isHidden)
            MenuFixture.indexFailure = false
            service.ejectFailure = nil
            controller.applyPreferences(MenuBarPreferences.defaults.merging(["cost": true, "backup": true, "space": true, "index": true, "eject": true]) { _, new in new })
        }
        precondition(MenuBarPreferences(["enabled": 0])["enabled"], "Numbers are not booleans")
        precondition(MenuBarController.mass(1234) == "1.23 kg")
        for (input, expected) in [(999.0, "999"), (999.7, "1K"), (1234.0, "1.23K"), (999400.0, "999K"), (999700.0, "1M"), (1234567.0, "1.23M"), (999700000.0, "1B"), (999700000000.0, "1T")] {
            precondition(MenuBarController.compact(input) == expected)
        }
        for (input, expected) in [(999.4, "999 g"), (999.7, "1 kg"), (999700.0, "1 t"), (999700000.0, "1000 t"), (0.0000001, "0.0000001 g")] {
            precondition(MenuBarController.mass(input) == expected)
        }
        precondition(MenuBarController.date("2026-10-13T10:40:00.123Z") != nil)
        if CommandLine.arguments.count > 1 {
            let image = MenuBarLighthouse.image()
            let data = NSBitmapImageRep(data: image.tiffRepresentation!)!.representation(using: .png, properties: [:])!
            try! data.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
        }
        print("Native menu: library switching/release and request cancellation, custom order, migration, visibility, status precedence/recovery, closed window reopening, index/eject actions, template icon, wrapping and trailing value alignment passed")
    }
}
