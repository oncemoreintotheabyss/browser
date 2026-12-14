# Radix 10 keeps using `Double.description`

The generic algorithm gives the same digits (the tests compare them), but needs big-number arithmetic for every call, and radix 10 is by far the hot path.
