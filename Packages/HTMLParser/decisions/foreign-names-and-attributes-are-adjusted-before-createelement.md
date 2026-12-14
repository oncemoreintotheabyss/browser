# Foreign names and attributes are adjusted before `createElement`

The consumer gets `foreignObject`, `viewBox`, and `xlink:href` as a namespaced attribute, never the tokenizer's lowercase forms.
The parse errors for an `xmlns` attribute that disagrees with the element's namespace are not reported.
