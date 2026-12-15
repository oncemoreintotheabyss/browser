import WebURL

/// HTML's "is a registrable domain suffix of or is equal to", with this package's public suffix
/// list.
/// https://html.spec.whatwg.org/multipage/browsers.html#is-a-registrable-domain-suffix-of-or-is-equal-to
struct RegistrableDomainSuffix {
  var publicSuffixList: PublicSuffixList

  func isSuffixOrEqual(_ hostSuffixString: String, of originalHost: WebURL.Host) -> Bool {
    guard !hostSuffixString.isEmpty else { return false }
    guard let hostSuffix = WebURL.Host(parsing: hostSuffixString) else { return false }
    guard hostSuffix != originalHost else { return true }
    guard case .domain(let suffix) = hostSuffix, case .domain(let original) = originalHost else {
      return false
    }
    guard original.hasSuffix("." + suffix) else { return false }

    let suffixPublicSuffix = publicSuffixList.publicSuffix(of: suffix)
    let originalPublicSuffix = publicSuffixList.publicSuffix(of: original)
    return suffix != suffixPublicSuffix && !originalPublicSuffix.hasSuffix("." + suffix)
  }
}
