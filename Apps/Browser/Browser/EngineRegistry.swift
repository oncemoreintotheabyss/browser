import EngineInterface
import SwiftEngine
import WebKitEngine

/// The engines this app was built with. A tab can be rendered by any of them.
///
/// To add an engine, add its package to the project and one line here.
struct EngineRegistry {
  /// The first engine is the one a new tab uses unless another is chosen.
  let engines: [any Engine] = [
    WebKitEngine(),
    SwiftEngine(),
  ]
}
