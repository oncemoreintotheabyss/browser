# Intl.NumberFormat writes the styles it cannot yet as the decimal style

The constructor reads and checks every option, and `resolvedOptions` shows them, but a currency or unit style, or a scientific, engineering, or compact notation, is written as the decimal style in standard notation until the Intl package has their patterns (#2725, #2726).
Rejected: throwing for them, which would break every page that formats a price for the digits it could have shown.
The currency style's default fraction digits are 2 for every currency until the Intl package has ISO 4217's minor units (#2725).
The optional legacy constructor mode (ChainNumberFormat and UnwrapNumberFormat with `Intl.FallbackSymbol`) is not supported: calling Intl.NumberFormat as a function makes a new object.
Its available locales are the host's, with regions, since CLDR's number data falls back to the root for every locale.
