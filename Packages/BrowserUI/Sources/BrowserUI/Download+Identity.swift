import EngineInterface

extension Download {
  /// Tells one download apart from the others in a list: the object
  /// itself, since a download has no identifier of its own.
  var identity: ObjectIdentifier {
    ObjectIdentifier(self)
  }
}
