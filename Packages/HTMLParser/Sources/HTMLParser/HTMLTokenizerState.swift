/// The tokenizer states that something outside the tokenizer may switch it to.
///
/// The tokenizer starts in ``data``. Tree construction switches it after certain start tags
/// (`<title>` to ``rcdata``, `<style>` to ``rawtext``, `<script>` to ``scriptData``,
/// `<plaintext>` to ``plaintext``), and fragment parsing picks the first state from the
/// context element. All the other states of the specification are internal to the tokenizer.
public enum HTMLTokenizerState: Equatable, Sendable {
  /// Text inside `<![CDATA[ ... ]]>` in foreign content.
  case cdataSection

  /// Ordinary content: tags, comments, and character references are recognized.
  case data

  /// Everything up to the end of the input is text.
  case plaintext

  /// Text in which only the appropriate end tag is recognized, as in `<style>`.
  case rawtext

  /// Text in which character references and the appropriate end tag are recognized, as in
  /// `<title>` and `<textarea>`.
  case rcdata

  /// Script text: like ``rawtext``, with the legacy `<!--` escapes.
  case scriptData
}
