# Columns count UTF-16 code units

A code point outside the Basic Multilingual Plane is two columns wide.
Rejected: counting code points, which is more natural in Swift but disagrees with html5lib-tests and with how JavaScript-facing tools count.
