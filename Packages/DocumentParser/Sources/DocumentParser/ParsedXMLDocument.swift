import DOM
import XMLSyntax

/// What parsing an XML document gave: the document, and the well-formedness error that stopped
/// the parse, if one did.
///
/// After an error the document holds what was built before it; reporting the error, in the
/// page or to a script, is the caller's.
public struct ParsedXMLDocument: Sendable {
  public var document: NodeID
  public var error: XMLSyntaxError?

  public init(document: NodeID, error: XMLSyntaxError?) {
    self.document = document
    self.error = error
  }
}
