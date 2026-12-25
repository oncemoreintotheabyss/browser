# Date.parse reads the Date Time String Format strictly, then a small fallback

A string in the format with a field out of range (`2019-02-30`, `24:01`) does not reach the fallback, and neither does a dashed date past its month's end in the fallback.
The fallback reads what `toString` and `toUTCString` print and the common `Month day year`, `M/D/Y`, `Y/M/D` (when the first number is past 31 or has three digits or more), and `Y-M-D` forms, skipping text in parentheses and rejecting any word it does not know, so `Date.parse` round-trips every string Date makes.
`Y-M-D` takes one- or two-digit months, days, hours, minutes, and seconds before a time separated by a space (`1997-3-8 1:1:1`), in local time unless an offset follows, as other browsers read it; with a `T` it is the format or nothing.
Two-digit years are 1950 to 2049.
