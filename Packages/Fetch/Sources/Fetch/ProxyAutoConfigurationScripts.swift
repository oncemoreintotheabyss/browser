import Foundation

/// The proxy auto-configuration scripts settings point at, fetched once per URL and kept. The
/// fetch goes direct, since the script is what says which proxy to use; one that fails is
/// tried again next time, and until then the settings' own proxies apply.
actor ProxyAutoConfigurationScripts {
  private var scripts: [URL: ProxyAutoConfiguration] = [:]
  private let session: URLSession

  init() {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.connectionProxyDictionary = [:]
    configuration.timeoutIntervalForRequest = 10
    session = URLSession(configuration: configuration)
  }

  /// `settings` with its auto-configuration script fetched, when it names one.
  func resolve(_ settings: ProxySettings) async -> ProxySettings {
    guard settings.autoConfiguration == nil, let url = settings.autoConfigurationURL else {
      return settings
    }
    var resolved = settings
    resolved.autoConfiguration = await script(at: url)
    return resolved
  }

  private func script(at url: URL) async -> ProxyAutoConfiguration? {
    if let script = scripts[url] { return script }
    guard let (data, _) = try? await session.data(from: url),
      let text = String(data: data, encoding: .utf8)
    else { return nil }
    let script = ProxyAutoConfiguration(script: text)
    scripts[url] = script
    return script
  }
}
