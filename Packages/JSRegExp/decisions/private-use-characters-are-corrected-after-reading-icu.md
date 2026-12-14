# Private use characters are corrected after reading ICU

Apple's ICU gives some characters in U+F700 to U+F8FF (Apple's corporate use, such as the Apple logo) a General_Category, Script, and binary properties of their own; the Unicode Character Database, and test262, say every private use character is `gc=Co`, `sc=Zzzz`, with no binary property but `Any` and `Assigned`.
`ICUProperties` applies that to the three private use ranges.
