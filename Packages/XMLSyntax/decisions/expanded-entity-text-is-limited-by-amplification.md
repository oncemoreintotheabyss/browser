# Expanded entity text is limited by amplification

Once entity expansion has produced 8 MiB of text, the expanded text may not exceed 100 times the bytes of input read so far; going past that is a fatal error.
These are expat's billion laughs defaults (`EXPAT_BILLION_LAUGHS_ATTACK_PROTECTION_MAXIMUM_AMPLIFICATION_DEFAULT` and `_ACTIVATION_THRESHOLD_DEFAULT` in `internal.h`), which Firefox ships.
libxml2 is stricter: an amplification factor of 5 after 1,000,000 bytes (`XML_MAX_AMPLIFICATION_DEFAULT`, `XML_PARSER_ALLOWED_EXPANSION`).
A ratio against input, not a fixed total, lets a large honest document use entities freely while a small hostile one cannot grow by orders of magnitude; the threshold keeps small documents with a few big entities working.
Rejected: libxml2's factor of 5, which rejects documents Firefox accepts, for no gain in safety at these sizes.
