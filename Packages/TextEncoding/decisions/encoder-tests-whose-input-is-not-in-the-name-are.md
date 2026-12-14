# Encoder tests whose input is not in the name are ported to `Tests/Fixtures/WPTEncode/`

, one JSON file per upstream file, with the input as scalar values and the expectation percent-decoded to bytes (by a throwaway script, as with the other ported fixtures).
They are left out of the name-driven run.
`iso2022jp-encode-form-errors-stateful.html` also checks the submitted bytes decode back; its fixture says what to, under `decoded`.
