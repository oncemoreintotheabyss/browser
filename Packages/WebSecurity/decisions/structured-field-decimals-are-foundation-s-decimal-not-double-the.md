# Structured field decimals are Foundation's `Decimal`, not `Double`: the RFC's decimals are exact (12 integer and 3 fractional digits), and serialization rounds ties to even on the decimal digits (`0.5015` is `0.502`), which a binary double gets wrong

The test harness reads a JSON decimal as its shortest round-trip digits, as the suite's README says.
