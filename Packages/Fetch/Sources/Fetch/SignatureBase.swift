import Infra
import WebSecurity
import WebURL

/// HTTP Message Signatures' signature base for a response's signature: one line per covered
/// component, then the `@signature-params` line. Request-derived components (`;req`) come
/// from the request the response answers; the response's own derived component is
/// `@status`. Nil when a component cannot be given, which fails the signature.
///
/// https://www.rfc-editor.org/rfc/rfc9421.html#name-creating-the-signature-base
struct SignatureBase {
  let request: Request
  let response: Response

  /// The signature base for `components` and their parameters, as the signature's
  /// `Signature-Input` member gives them.
  func base(for components: StructuredField.InnerList) -> String? {
    var lines: [String] = []
    var seen: Set<StructuredField.Item> = []
    for component in components.items {
      guard seen.insert(component).inserted,
        let identifier = StructuredField.List([.item(component)]).serialized,
        let value = value(of: component)
      else { return nil }
      lines.append(identifier + ": " + value)
    }
    guard let parameters = StructuredField.List([.innerList(components)]).serialized else {
      return nil
    }
    lines.append("\"@signature-params\": " + parameters)
    return lines.joined(separator: "\n")
  }

  /// A component's value: a derived component's, or a field's.
  private func value(of component: StructuredField.Item) -> String? {
    guard case .string(let name) = component.value, name == name.asciiLowercased() else {
      return nil
    }
    let names = component.parameters.members.map(\.key)
    if name.hasPrefix("@") { return derivedValue(name, parameters: names) }
    return fieldValue(name, parameters: names)
  }

  /// A derived component's value. A request's component must be marked `req`, and none
  /// takes another parameter; `@query-param` is not supported.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9421.html#name-derived-components
  private func derivedValue(_ name: String, parameters: [String]) -> String? {
    if name == "@status" { return parameters.isEmpty ? String(response.status) : nil }
    guard parameters == ["req"] else { return nil }
    let url = request.currentURL
    switch name {
    case "@authority": return HTTP1Request.hostValue(of: url).asciiLowercased()
    case "@method": return request.method.description
    case "@path": return url.path.serialized.isEmpty ? "/" : url.path.serialized
    case "@query": return "?" + (url.query ?? "")
    case "@request-target": return HTTP1Request.target(of: url, isAbsoluteForm: false)
    case "@scheme": return url.scheme.asciiLowercased()
    case "@target-uri": return String(url.serialized.prefix { $0 != "#" })
    default: return nil
    }
  }

  /// A field's value from the response's headers, or the request's with `req`: its values
  /// combined, or with `sf` the dictionary it holds, serialized again. A field that is not
  /// there gives no value; `bs`, `key`, and `tr` are not supported.
  ///
  /// https://www.rfc-editor.org/rfc/rfc9421.html#name-http-fields
  private func fieldValue(_ name: String, parameters: [String]) -> String? {
    let unknown = parameters.filter { $0 != "req" && $0 != "sf" }
    guard unknown.isEmpty else { return nil }
    let headers = parameters.contains("req") ? request.headerList : response.headerList
    guard let combined = headers.get(name) else { return nil }
    guard parameters.contains("sf") else { return combined }
    return StructuredField.Dictionary(parsing: combined)?.serialized
  }
}
