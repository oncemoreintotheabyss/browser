# `MIMEType` keeps its name and moved here from DocumentLoader, with its tests and conformance data

It is the standard's own term and is checked against Foundation (whose `MIMEType` is only a property of `URLResponse`), SwiftUI, and UniformTypeIdentifiers (`UTType`).
DocumentLoader and Images keep `public typealias MIMEType` so their callers compile unchanged.
