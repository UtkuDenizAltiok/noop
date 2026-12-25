import Foundation
import WhoopProtocol

/// "Check for updates": one call to the project's PUBLIC releases API (GitHub), reading the latest
/// version number and comparing it to the installed one. Nothing about the user is sent, and it never
/// installs anything — on iOS no API permits that for a sideloaded app.
///
/// TWO callers share this, and the distinction matters to anyone auditing what the app does on its own:
///  - the Settings button, which runs only when tapped;
///  - `UpdateWatch`, the #1659 daily check, which runs at most once a day after onboarding and the Terms
///    gate. It is ON by default and switching it off in Settings stops the request entirely.
///
/// This header previously said the read happened ONLY on a tap. That stopped being true the moment the
/// automatic caller was added, and a false claim here is worse than none: it is the file someone opens to
/// answer "does this app poll?". Documented for real in docs/PRIVACY_SECURITY.md §1.1c.
///
/// (Uses the network-client entitlement, which is otherwise only for the opt-in, off-by-default AI Coach.)
@MainActor
final class UpdateChecker: ObservableObject {

    enum State: Equatable {
        case idle
        case checking
        case upToDate(version: String)
        case available(version: String, url: URL, notes: String)
        case failed
    }

    @Published var state: State = .idle

    private static let endpoint = URL(string: "https://api.github.com/repos/UtkuDenizAltiok/noop/releases/tags/testing-latest")!

    /// One release read. Shared by the button and the automatic check (#1659) so there is exactly one
    /// copy of the endpoint, the headers and the parsing — a second copy is how the two would drift into
    /// disagreeing about what "latest" means.
    struct Release: Equatable {
        let version: String
        let url: URL
        let notes: String
    }

    static let page = "https://github.com/UtkuDenizAltiok/noop/releases/tag/testing-latest"

    /// The rolling tag stays the same across builds. Accept only the release header generated
    /// after packaging and require the matching platform file to be available.
    static func release(from data: Data, iPhone: Bool) -> Release? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              json["tag_name"] as? String == "testing-latest", json["html_url"] as? String == page,
              json["draft"] as? Bool == false,
              let body = json["body"] as? String,
              let assets = json["assets"] as? [[String: Any]] else { return nil }
        let lines = body.components(separatedBy: "\n")
        let header = (lines.first ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let fields = header.components(separatedBy: " ")
        guard fields.count == 11, fields[0] == "NOOP", fields[2] == "·", fields[3] == "iPhone",
              fields[5] == "·", fields[6] == "macOS", fields[8] == "·", fields[9] == "Android" else { return nil }
        let version = fields[1]
        let parts = version.components(separatedBy: ".")
        let builds = [fields[4], fields[7], fields[10]]
        guard parts.count == 3, (parts + builds).allSatisfy({ part in
            !part.isEmpty && part.count <= 9 && part.allSatisfy { $0.isASCII && $0.isNumber }
        }), builds.allSatisfy({ (Int($0) ?? 0) > 0 }) else { return nil }
        let file = iPhone ? "NOOP-ios-unsigned-v\(version).ipa" : "NOOP-macos-v\(version).zip"
        guard assets.contains(where: {
            $0["name"] as? String == file && $0["state"] as? String == "uploaded" && ($0["size"] as? Int ?? 0) > 0
        }), let url = URL(string: page) else { return nil }
        return Release(version: "\(version) (\(iPhone ? builds[0] : builds[1]))",
                       url: url, notes: cleanNotes(lines.dropFirst().joined(separator: "\n")))
    }

    static func fetchLatest() async -> Release? {
        do {
            var req = URLRequest(url: Self.endpoint, timeoutInterval: 12)
            req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            #if os(iOS)
            return release(from: data, iPhone: true)
            #else
            return release(from: data, iPhone: false)
            #endif
        } catch {
            return nil
        }
    }

    func check(currentVersion: String) {
        guard state != .checking else { return }
        state = .checking
        Task {
            guard let release = await Self.fetchLatest() else {
                state = .failed
                return
            }
            state = UpdateAvailability.isNewer(release.version, than: currentVersion)
                ? .available(version: release.version, url: release.url, notes: release.notes)
                : .upToDate(version: release.version)
        }
    }

    /// Turn a GitHub release body into a short, readable "what's new" for an inline preview: drop the
    /// "Downloads"/footer boilerplate, strip the heaviest markdown markers, and cap the length.
    static func cleanNotes(_ body: String) -> String {
        var s = body.components(separatedBy: "Downloads").first ?? body
        for marker in ["**", "## ", "# "] { s = s.replacingOccurrences(of: marker, with: "") }
        s = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.count > 700 { s = String(s.prefix(700)).trimmingCharacters(in: .whitespacesAndNewlines) + "…" }
        return s
    }
}
