# The seven expected failures in `IdnaTestV2.json` are left to the system ICU

Each input holds a code point (U+3F8CD or U+3E8AC) that Unicode 18.0 assigned and the data, regenerated for 18.0 upstream, expects to be valid; ICU 78.1 implements Unicode 17.0, where it is unassigned, and reports `UIDNA_ERROR_DISALLOWED`.
Fixing this means replacing ICU's mapping table with our own, which is the work the ICU decision avoided.
Rejected: masking the disallowed error when the offending code point is unassigned in ICU, which would also accept every code point Unicode 18.0 still leaves unassigned.
They will pass by themselves once the system ICU reaches Unicode 18.0, and the ratchet will then ask for the list to shrink.
