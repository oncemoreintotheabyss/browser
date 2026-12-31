import Foundation
import Infra
import JSNumerics
import WebURL

/// What "report a violation" sends and fires (section 5.5), as data. The caller fires the
/// `securitypolicyviolation` event with these fields and queues the reports.
///
/// https://w3c.github.io/webappsec-csp/#report-violation
public struct CSPViolationReport: Sendable, Hashable, Codable {
  public var documentURL: String
  public var referrer: String
  public var blockedURL: String
  public var effectiveDirective: String
  public var originalPolicy: String
  public var sourceFile: String?
  public var sample: String
  public var disposition: String
  public var statusCode: Int
  public var lineNumber: Int
  public var columnNumber: Int

  public init(_ violation: CSPViolation) {
    documentURL = violation.url.map(Self.stripped) ?? ""
    referrer = violation.referrer.map(Self.stripped) ?? ""
    blockedURL = Self.blockedURI(violation.resource)
    effectiveDirective = violation.effectiveDirective
    originalPolicy = violation.policy.serialized
    sourceFile = violation.sourceFile.map(Self.stripped)
    sample = violation.sample
    disposition = violation.disposition.rawValue
    statusCode = violation.status
    lineNumber = violation.lineNumber
    columnNumber = violation.columnNumber
  }

  /// Strip URL for use in reports: the scheme alone for a URL that is not HTTP(S); otherwise
  /// the URL without fragment, username, or password.
  ///
  /// https://w3c.github.io/webappsec-csp/#strip-url-for-use-in-reports
  public static func stripped(_ url: WebURL) -> String {
    guard Scheme.isHTTP(url.scheme) else { return url.scheme }

    var copy = url
    copy.attributes.username = ""
    copy.attributes.password = ""
    return copy.serialized(excludingFragment: true)
  }

  /// https://w3c.github.io/webappsec-csp/#obtain-violation-blocked-uri
  static func blockedURI(_ resource: CSPViolation.Resource) -> String {
    switch resource {
    case .eval: "eval"
    case .inline: "inline"
    case .origin(let origin): origin
    case .trustedTypesPolicy: "trusted-types-policy"
    case .trustedTypesSink: "trusted-types-sink"
    case .url(let url): stripped(url)
    case .wasmEval: "wasm-eval"
    }
  }

  /// The deprecated serialization for `report-uri`: `{"csp-report": {...}}` with the legacy
  /// hyphenated keys, sent as `application/csp-report`.
  ///
  /// https://w3c.github.io/webappsec-csp/#deprecated-serialize-violation
  public var deprecatedSerialization: Data {
    var body: InfraValue.OrderedMap = [
      "document-uri": .string(documentURL),
      "referrer": .string(referrer),
      "blocked-uri": .string(blockedURL),
      "effective-directive": .string(effectiveDirective),
      "violated-directive": .string(effectiveDirective),
      "original-policy": .string(originalPolicy),
      "disposition": .string(disposition),
      "status-code": .number(Double(statusCode)),
      "script-sample": .string(sample),
    ]
    if let sourceFile {
      body["source-file"] = .string(sourceFile)
      body["line-number"] = .number(Double(lineNumber))
      body["column-number"] = .number(Double(columnNumber))
    }
    let report: InfraValue.OrderedMap = ["csp-report": .orderedMap(body)]
    let bytes = InfraValue.orderedMap(report).serializeToJSONBytes { numberToString($0) }
    return Data(bytes)
  }
}

extension CSPViolation {
  /// The URLs a `report-uri` directive names, resolved against the violation's URL, when the
  /// policy has no `report-to`, which overrides it. Each gets a `POST` of
  /// `CSPViolationReport.deprecatedSerialization`.
  public var reportURIEndpoints: [WebURL] {
    guard !policy.contains("report-to"), let directive = policy.directive(named: "report-uri")
    else {
      return []
    }

    return directive.value.compactMap { WebURL($0, base: url) }
  }

  /// The reporting endpoint group a `report-to` directive names, for the Reporting API.
  public var reportToGroup: String? {
    policy.directive(named: "report-to")?.value.first
  }
}
