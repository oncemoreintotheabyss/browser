import Infra
import ScriptEngineInterface

/// `Infra`'s forgiving-base64, as a WPT page's `atob()` and `btoa()` ask for it through
/// `ScriptEngineInterface`'s seam.
struct PageBase64: Base64Encoding {
  func forgivingBase64Decode(_ data: String) -> [UInt8]? {
    ForgivingBase64.decode(data)
  }

  func forgivingBase64Encode(_ data: [UInt8]) -> String {
    ForgivingBase64.encode(data)
  }
}
