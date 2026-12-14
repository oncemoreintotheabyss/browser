# `toFixed`, `toExponential` and `toPrecision` round the exact decimal expansion of the Number

The specification defines them on the mathematical value, so the Number is expanded exactly with big-natural arithmetic (`ExactDecimal`, at most 767 digits) and rounded half up by looking at one digit.
Rejected: `String(format:)`, which needs Foundation, rounds ties to even instead of up, and writes exponents differently; it is used in the tests as an independent check everywhere except on ties.
Rejected: a fast path through shortest digits, which gives wrong answers when the cut falls inside the shortest digits' rounding error (`(1.005).toFixed(2)`).
