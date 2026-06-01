import UIKit

// Handles opening apps using their registered URL schemes.
// Apple restricts background app launching; this uses UIApplication.open to
// bring the target app to the foreground.
struct AppLauncher {

    // Known URL schemes for popular apps.
    // Add more as needed: https://ios.gadgethacks.com/how-to/use-url-schemes
    private static let urlSchemes: [String: String] = [
        "youtube":      "youtube://",
        "telegram":     "tg://",
        "instagram":    "instagram://app",
        "twitter":      "twitter://",
        "x":            "twitter://",
        "facebook":     "fb://",
        "tiktok":       "tiktok://",
        "spotify":      "spotify://",
        "whatsapp":     "whatsapp://",
        "maps":         "maps://",
        "google maps":  "comgooglemaps://",
        "safari":       "https://",
        "settings":     "App-Prefs://",
        "camera":       "camera://",
        "photos":       "photos-redirect://",
        "mail":         "mailto:",
        "messages":     "sms:",
        "phone":        "tel:",
        "facetime":     "facetime://",
        "calendar":     "calshow://",
        "clock":        "clock-alarm://",
        "notes":        "mobilenotes://",
        "reminders":    "x-apple-reminder://",
        "appstore":     "itms-apps://",
        "music":        "music://",
        "netflix":      "nflx://",
        "amazon":       "com.amazon.mobile.shopping.web://",
    ]

    // Returns the human-readable response text alongside a success flag.
    @discardableResult
    static func open(appName: String) -> (success: Bool, message: String) {
        let normalized = appName.lowercased().trimmingCharacters(in: .whitespaces)

        guard let scheme = urlSchemes[normalized],
              let url = URL(string: scheme) else {
            return (false, "I don't know how to open \(appName). You can add its URL scheme in AppLauncher.swift.")
        }

        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
            return (true, "Opening \(appName.capitalized).")
        } else {
            // App may not be installed. Fall back to App Store search.
            let searchURL = URL(string: "itms-apps://search.itunes.apple.com/WebObjects/MZSearch.woa/wa/search?media=software&term=\(normalized.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? normalized)")!
            UIApplication.shared.open(searchURL, options: [:], completionHandler: nil)
            return (false, "\(appName.capitalized) does not appear to be installed. Opening the App Store so you can install it.")
        }
    }
}
