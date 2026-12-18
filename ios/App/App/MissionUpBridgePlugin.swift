import Foundation
import UIKit
import WebKit
import Capacitor
import UserNotifications
import StoreKit

/// MissionUpBridgePlugin — iOS counterpart of the Android shell's native
/// surface for MissionUp: `AlarmBridge` (the native alarm leg) +
/// `AndroidBridge` (setSubScreen / openStore / getInstallInfo) +
/// `ReviewBridge` (Play In-App Review). A document-start user script
/// defines all three objects with the exact JS-facing names/signatures
/// the shipped web core calls. MissionUp is $0.99 PAID-UPFRONT with NO
/// in-app products: the shipped core has no billing surface at all (0
/// BillingBridge / pro_unlock hits, verified by grep), so this port
/// ships NO StoreKit paywall and NO billing bridge — SKStoreReviewController
/// backs only the review gate.
///
/// ALARM MAPPING (honest): Android arms AlarmManager.setAlarmClock
/// exact alarms that fire through Doze, start a looping ringtone +
/// vibration service, and launch a full-screen intent over the lock
/// screen. iOS has NO equivalent. Each JS scheduleAlarm(id,
/// triggerAtMillis, label, mission) becomes ONE one-shot
/// UNUserNotificationCenter request (UNTimeIntervalNotificationTrigger
/// to the same instant, identifier "missionup-<id>", default sound,
/// id/label/mission in userInfo). Tapping the alert (or a foreground
/// delivery) stores the pending alarm and pushes
/// `window.__onAlarmFire(json)` in the Android shape, so the page's
/// mission overlay opens unchanged; dismissAlarm clears the pending +
/// delivered requests for that id. What iOS CANNOT do, and this port
/// does not claim: no full-screen takeover, no sound/vibration looping
/// until dismissal (the system plays the notification sound once), no
/// bypass of Silent mode / Focus / Do Not Disturb, and no alert at all
/// if the user force-quits the app or denies notification permission.
/// Repeating alarms need no native calendar logic: the page always
/// passes the NEXT occurrence and re-arms after each dismissal, exactly
/// as on Android. Pending notification requests persist across restarts
/// by themselves, so no BootReceiver mirror is needed; the saveAlarms
/// mirror is still kept in UserDefaults so getAlarms can restore the
/// list after a fresh WebView store, mirroring SharedPreferences.
///
/// Synchronous Android getters (getAlarms / getPendingAlarm /
/// canScheduleExact / getInstallInfo) cannot cross Capacitor's async
/// bridge, so they are served from JS caches that native seeds at
/// document start from UserDefaults and refreshes on every change —
/// the fleet mirror pattern (cf. MedReminder notifStatus).
/// canScheduleExact maps to notification authorization (authorized /
/// provisional = true): iOS has no exact-alarm permission, and
/// notification permission is the real gate for the alert.
/// openExactAlarmSettings requests authorization while it is still
/// undetermined, and opens the app's system Settings page after that.
@objc(MissionUpBridgePlugin)
public class MissionUpBridgePlugin: CAPPlugin, CAPBridgedPlugin,
    UNUserNotificationCenterDelegate {

    public let identifier = "MissionUpBridgePlugin"
    public let jsName = "MissionUpBridge"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "saveAlarms", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "scheduleAlarm", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cancelAlarm", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "dismissAlarm", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "syncState", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestExactAccess", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "openStore", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "requestReview", returnType: CAPPluginReturnPromise)
    ]

    private static let shimJS = #"""
(function(){
  if (window.AlarmBridge) return;
  function plugin(){ return window.Capacitor && window.Capacitor.Plugins && window.Capacitor.Plugins.MissionUpBridge; }
  function callNative(name, opts){ var p = plugin(); if (p && p[name]) { try { var r = p[name](opts || {}); if (r && r.catch) r.catch(function(){}); } catch(e){} } }
  window.AlarmBridge = {
    saveAlarms: function(json){ window.__muAlarms = json || ''; callNative('saveAlarms', {json: json || ''}); },
    getAlarms: function(){ return window.__muAlarms || ''; },
    scheduleAlarm: function(id, triggerAtMillis, label, mission){ callNative('scheduleAlarm', {id: String(id), triggerMs: triggerAtMillis, label: label || 'Alarm', mission: mission || 'math'}); },
    cancelAlarm: function(id){ callNative('cancelAlarm', {id: String(id)}); },
    canScheduleExact: function(){ callNative('syncState', {}); return !!window.__muExact; },
    openExactAlarmSettings: function(){ callNative('requestExactAccess', {}); },
    getPendingAlarm: function(){ return window.__muPending || ''; },
    dismissAlarm: function(id){ callNative('dismissAlarm', {id: String(id || '')}); }
  };
  window.AndroidBridge = {
    setSubScreen: function(sub){ window.__muSubScreen = sub; },
    openStore: function(pkg){ callNative('openStore', {pkg: pkg || ''}); },
    getInstallInfo: function(){ var t = window.__fiTime || Date.now(); return JSON.stringify({firstInstallTime: t, lastUpdateTime: t}); }
  };
  window.ReviewBridge = {
    requestReview: function(){ callNative('requestReview', {}); }
  };
})();
"""#

    private let alarmsKey = "mu_alarms"
    private let pendingKey = "mu_pending"
    private let fiKey = "mu_fiTime"

    private func alarmIdentifier(_ id: String) -> String { "missionup-\(id)" }

    override public func load() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: fiKey) == nil {
            defaults.set(Date().timeIntervalSince1970 * 1000.0, forKey: fiKey)
        }
        if let webView = bridge?.webView {
            let ucs = webView.configuration.userContentController
            ucs.addUserScript(WKUserScript(source: MissionUpBridgePlugin.shimJS,
                                           injectionTime: .atDocumentStart, forMainFrameOnly: true))
            let alarms = defaults.string(forKey: alarmsKey) ?? ""
            let pending = defaults.string(forKey: pendingKey) ?? ""
            let fi = Int64(defaults.double(forKey: fiKey))
            // Seed the synchronous caches before the page's own scripts run.
            // __muExact starts optimistic-true (matching the Android shim's
            // fallback) and is corrected by syncState within the first second.
            let seed = "window.__muAlarms=\(jsStringLiteral(alarms));"
                + "window.__muPending=\(jsStringLiteral(pending));"
                + "window.__fiTime=\(fi);window.__muExact=true;"
            ucs.addUserScript(WKUserScript(source: seed,
                                           injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        UNUserNotificationCenter.current().delegate = self
        NotificationCenter.default.addObserver(self, selector: #selector(appDidBecomeActive),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
        for delay in [1.0, 3.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                self?.refreshState()
            }
        }
    }

    @objc private func appDidBecomeActive() {
        refreshState()
        eval("window.__onNativeResume&&window.__onNativeResume()")
    }

    private func eval(_ js: String) {
        DispatchQueue.main.async { [weak self] in
            self?.bridge?.webView?.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    private func jsStringLiteral(_ s: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: [s]),
              let arr = String(data: data, encoding: .utf8),
              arr.count >= 2 else { return "\"\"" }
        return String(arr.dropFirst().dropLast())
    }

    /// Push the current caches (alarms mirror, pending alarm, exact-access
    /// = notification authorization) into the page.
    private func refreshState() {
        let defaults = UserDefaults.standard
        let alarms = defaults.string(forKey: alarmsKey) ?? ""
        let pending = defaults.string(forKey: pendingKey) ?? ""
        eval("window.__muAlarms=\(jsStringLiteral(alarms));window.__muPending=\(jsStringLiteral(pending))")
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            let ok: Bool
            switch settings.authorizationStatus {
            case .authorized, .provisional, .ephemeral: ok = true
            default: ok = false
            }
            self?.eval("window.__muExact=\(ok ? "true" : "false")")
        }
    }

    // MARK: - AlarmBridge

    @objc func saveAlarms(_ call: CAPPluginCall) {
        UserDefaults.standard.set(call.getString("json") ?? "", forKey: alarmsKey)
        call.resolve()
    }

    @objc func scheduleAlarm(_ call: CAPPluginCall) {
        let id = call.getString("id") ?? ""
        let triggerMs = call.getDouble("triggerMs") ?? 0
        let label = call.getString("label") ?? "Alarm"
        let mission = call.getString("mission") ?? "math"
        let interval = triggerMs / 1000.0 - Date().timeIntervalSince1970
        guard !id.isEmpty, interval > 0 else { call.resolve(); return }
        let content = UNMutableNotificationContent()
        content.title = label.isEmpty ? "MissionUp" : label
        content.body = "Time to wake up — complete your \(mission) mission to dismiss."
        content.sound = .default
        content.userInfo = ["id": id, "label": label, "mission": mission]
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: alarmIdentifier(id),
                                            content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
        call.resolve()
    }

    @objc func cancelAlarm(_ call: CAPPluginCall) {
        let id = call.getString("id") ?? ""
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [alarmIdentifier(id)])
        center.removeDeliveredNotifications(withIdentifiers: [alarmIdentifier(id)])
        call.resolve()
    }

    @objc func dismissAlarm(_ call: CAPPluginCall) {
        let id = call.getString("id") ?? ""
        let center = UNUserNotificationCenter.current()
        if !id.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: [alarmIdentifier(id)])
            center.removeDeliveredNotifications(withIdentifiers: [alarmIdentifier(id)])
        }
        // Clear the stored pending alarm when it is the one dismissed
        // (an empty id is the page's practice-dismissal path: clear anyway).
        let defaults = UserDefaults.standard
        if let pending = defaults.string(forKey: pendingKey), !pending.isEmpty {
            var clear = id.isEmpty
            if !clear,
               let data = pending.data(using: .utf8),
               let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let pid = obj["id"] as? String {
                clear = (pid == id)
            }
            if clear {
                defaults.removeObject(forKey: pendingKey)
                eval("window.__muPending=''")
            }
        }
        call.resolve()
    }

    @objc func syncState(_ call: CAPPluginCall) {
        refreshState()
        call.resolve()
    }

    @objc func requestExactAccess(_ call: CAPPluginCall) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { [weak self] settings in
            if settings.authorizationStatus == .notDetermined {
                center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in
                    self?.refreshState()
                }
            } else {
                DispatchQueue.main.async {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url, options: [:], completionHandler: nil)
                    }
                }
                self?.refreshState()
            }
        }
        call.resolve()
    }

    // MARK: - AndroidBridge / ReviewBridge

    @objc func openStore(_ call: CAPPluginCall) {
        // Android opens the sibling's Play listing; the iOS equivalent is
        // an App Store search for the sibling by name (its listing may
        // not be live yet — search is the honest best route).
        let pkg = call.getString("pkg") ?? ""
        let term: String
        switch pkg {
        case "com.mergifystudios.focustimer": term = "Focus Timer"
        case "com.mergifystudios.breathonce": term = "BreathOnce"
        default: term = "MissionUp"
        }
        let encoded = term.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "MissionUp"
        if let url = URL(string: "https://apps.apple.com/us/search?term=\(encoded)") {
            DispatchQueue.main.async {
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        }
        call.resolve()
    }

    @objc func requestReview(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            if #available(iOS 14.0, *),
               let scene = UIApplication.shared.connectedScenes
                   .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
                SKStoreReviewController.requestReview(in: scene)
            } else {
                SKStoreReviewController.requestReview()
            }
        }
        call.resolve()
    }

    // MARK: - Alarm delivery -> page

    /// Build the pending-alarm JSON in the Android shape the page parses
    /// ({id, label, mission}), store it for getPendingAlarm, and push it
    /// through __onAlarmFire.
    private func fireAlarm(userInfo: [AnyHashable: Any]) {
        let id = (userInfo["id"] as? String) ?? ""
        guard !id.isEmpty else { return }
        let obj: [String: Any] = [
            "id": id,
            "label": (userInfo["label"] as? String) ?? "Alarm",
            "mission": (userInfo["mission"] as? String) ?? "math"
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: obj),
              let json = String(data: data, encoding: .utf8) else { return }
        UserDefaults.standard.set(json, forKey: pendingKey)
        eval("window.__muPending=\(jsStringLiteral(json));window.__onAlarmFire&&window.__onAlarmFire(\(jsStringLiteral(json)))")
    }

    public func userNotificationCenter(_ center: UNUserNotificationCenter,
                                       willPresent notification: UNNotification,
                                       withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        fireAlarm(userInfo: notification.request.content.userInfo)
        if #available(iOS 14.0, *) { completionHandler([.banner, .list, .sound]) }
        else { completionHandler([.alert, .sound]) }
    }

    public func userNotificationCenter(_ center: UNUserNotificationCenter,
                                       didReceive response: UNNotificationResponse,
                                       withCompletionHandler completionHandler: @escaping () -> Void) {
        fireAlarm(userInfo: response.notification.request.content.userInfo)
        completionHandler()
    }
}
