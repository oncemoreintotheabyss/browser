# Radix digits are the shortest that identify the Number, exactly as the specification now defines them, by the Burger and Dybvig free-format algorithm in exact arithmetic

Number::toString used to leave other radixes implementation-defined; the current text gives one definition for every radix (shortest digits, zero padded), so one generic algorithm implements it.
Rejected: V8's approach of peeling digits off the fraction in `Double` arithmetic until the remainder is below half an ulp, which is faster but accumulates error and is not what the specification says.
Engines differ here today, so outputs for fractions in radixes that are not a power of two may differ from V8 or JavaScriptCore in the last digits, and integers above 2^53 are zero padded rather than exact.
The generic algorithm is checked against `Double.description` in radix 10, where both implement the same definition.
