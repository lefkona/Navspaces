import Foundation

/// The build's id, shown in the menu under the version: the release, then the
/// local time the build was made, as `<release>_yyyyMMddHHmmss`
/// (e.g. `0.1.0_20261209232807`). `scripts/bundle.sh` writes it to the
/// Info.plist as `NavspacesBuildID`.
public enum BuildID {
    /// The Info.plist key that holds it.
    public static let infoKey = "NavspacesBuildID"

    /// The id, if `raw` is one: three dot-separated numbers, an underscore and
    /// 14 digits, nothing else. Anything else gives nil, so the menu shows no line.
    public static func validated(_ raw: Any?) -> String? {
        guard let text = raw as? String, text.count <= 40,
              text.range(of: #"^[0-9]{1,4}\.[0-9]{1,4}\.[0-9]{1,4}_[0-9]{14}\z"#, options: .regularExpression) != nil
        else { return nil }
        return text
    }
}
