# `MIMEType` holds an essence, not a full record

Parameters never make the standard's parser fail, so the essence can be parsed exactly without parsing them, and sniffing images needs nothing else.
The parser keeps to the standard's code-point steps, not Swift characters, since "\r\n" is one `Character`.
A full MIME type record (parameters, serialization) belongs in its own package when the loader needs one; this type should then give way to it.
The name was checked against Foundation, SwiftUI, ImageIO, CoreGraphics, and UniformTypeIdentifiers (whose type is `UTType`): none declares `MIMEType`.
