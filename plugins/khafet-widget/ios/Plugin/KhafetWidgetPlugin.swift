import Foundation
import UIKit
import Capacitor
import WidgetKit

/// جسر ويدجت المالك: يحفظ رمز الأرقام في الخزنة المشتركة، يحدّث الويدجت، ويسلّم الرابط اللي فتح التطبيق لطبقة الويب.
@objc(KhafetWidgetPlugin)
public class KhafetWidgetPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "KhafetWidgetPlugin"
    public let jsName = "KhafetWidget"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "state", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "save", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "clear", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "reload", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "take", returnType: CAPPluginReturnPromise)
    ]
    private var pending: String?
    private var lastURL: URL?

    override public func load() {
        let c = NotificationCenter.default
        c.addObserver(self, selector: #selector(opened(_:)), name: .capacitorOpenURL, object: nil)
        c.addObserver(self, selector: #selector(ping), name: Notification.Name("khWidgetLink"), object: nil)
        c.addObserver(self, selector: #selector(ping), name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    @objc private func opened(_ n: Notification) {
        guard let url = (n.object as? [String: Any?])?["url"] as? URL else { return }
        remember(url)
        notifyListeners("link", data: [:])
    }

    @objc private func ping() {
        if pending != nil || KhVault.get("link") != nil { notifyListeners("link", data: [:]) }
    }

    /// khafetpartners://complaints أو khafetpartners://today
    private func remember(_ url: URL) {
        guard url.scheme == "khafetpartners", let h = url.host, ["complaints", "today"].contains(h) else { return }
        lastURL = url
        pending = h
    }

    @objc func take(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            // التطبيق كان مقفل تمامًا: الرابط وصل قبل ما تجهز الإضافة
            if self.lastURL == nil, let u = ApplicationDelegateProxy.shared.lastURL { self.remember(u) }
            var link = self.pending
            self.pending = nil
            if let v = KhVault.get("link") {
                KhVault.set("link", nil)
                let p = v.split(separator: "|")
                if p.count == 2, let at = Double(p[1]), Date().timeIntervalSince1970 - at < 120 { link = String(p[0]) }
            }
            call.resolve(link == nil ? [:] : ["link": link!])
        }
    }

    @objc func state(_ call: CAPPluginCall) {
        var ok = false
        if #available(iOS 17.0, *) { ok = true }
        call.resolve(["supported": ok, "hasToken": KhVault.get("token") != nil])
    }

    @objc func save(_ call: CAPPluginCall) {
        guard let t = call.getString("token"), let u = call.getString("url"), let k = call.getString("key"), u.hasPrefix("https://") else { call.reject("missing"); return }
        let ok = KhVault.set("url", u) && KhVault.set("key", k) && KhVault.set("token", t)
        refresh()
        if ok { call.resolve() } else { call.reject("keychain") }
    }

    @objc func clear(_ call: CAPPluginCall) {
        let t = KhVault.get("token")
        KhVault.set("token", nil)
        KhVault.set("link", nil)
        refresh()
        call.resolve(t == nil ? [:] : ["token": t!])
    }

    @objc func reload(_ call: CAPPluginCall) {
        refresh()
        call.resolve()
    }

    private func refresh() {
        if #available(iOS 14.0, *) { WidgetCenter.shared.reloadAllTimelines() }
    }
}
