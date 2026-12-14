# A delta-seconds value is clamped to 2^31 and an age or lifetime is computed in clamped whole seconds

(RFC 9111 section 1.2.2).
Before, a huge `Age` or `max-age` made the conversion from `Double` trap, and the test process hung.
