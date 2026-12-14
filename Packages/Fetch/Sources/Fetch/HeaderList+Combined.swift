extension HeaderList {
  /// The list as a request puts it on the wire: each header "combined" into the result, so
  /// one header per name, where and under the name of its first header, values joined with
  /// `, `. Unlike "sort and combine", names keep their case and order and `Set-Cookie` is not
  /// kept apart (it only means something in a response), as browsers send them.
  ///
  /// https://fetch.spec.whatwg.org/#concept-header-list-combine
  func combinedInOrder() -> HeaderList {
    var combined = HeaderList()
    for header in headers {
      combined.combine(name: header.name, value: header.value)
    }
    return combined
  }
}
