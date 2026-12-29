import AppKit
final class Delegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        CommandLine.arguments.contains("--decline") ? .terminateCancel : .terminateNow
    }
}
let delegate = Delegate()
let app = NSApplication.shared
app.delegate = delegate
app.setActivationPolicy(.regular)
let w = NSWindow(contentRect:NSRect(x:200,y:300,width:320,height:140), styleMask:[.titled],backing:.buffered,defer:false)
w.title = "AI off day · 自动隐藏测试"
w.makeKeyAndOrderFront(nil)
app.activate()
app.run()
