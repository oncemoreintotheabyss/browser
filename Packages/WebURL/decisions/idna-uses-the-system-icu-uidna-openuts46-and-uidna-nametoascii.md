# IDNA uses the system ICU: `uidna_openUTS46` and `uidna_nameToASCII` from the `ICU` module, present in `usr/include/unicode/uidna.h` of both the macOS 27.2 and iOS 27.2 SDKs

Options: `UIDNA_CHECK_BIDI`, `UIDNA_CHECK_CONTEXTJ`, `UIDNA_NONTRANSITIONAL_TO_ASCII`, `UIDNA_NONTRANSITIONAL_TO_UNICODE`, and no `UIDNA_USE_STD3_RULES`.
ICU has no switches for CheckHyphens or VerifyDnsLength, so the errors those produce (empty label, label or name too long, leading or trailing hyphen, hyphens in positions 3 and 4) are masked out afterwards, as the standard sets both to false.
Rejected: writing UTS #46 mapping tables and Punycode by hand.
