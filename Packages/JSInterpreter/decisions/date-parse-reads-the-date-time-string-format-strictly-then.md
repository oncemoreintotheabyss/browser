# Date.parse reads the Date Time String Format strictly, then a small fallback

A string in the format with a field out of range (`2019-02-30`, `24:01`) does not reach the fallback.
The fallback reads what `toString` and `toUTCString` print and the common `Month day year` and `M/D/Y` forms, skipping text in parentheses and rejecting any word it does not know, so `Date.parse` round-trips every string Date makes.
Two-digit years are 1950 to 2049.
