# The model keeps numbers as the text they were written with (`.integer("0x1F")`), since an `unsigned long long` constant does not fit an `Int64` and a decimal does not round-trip through `Double`

Converting to the constant's type is the binding's job.
