# A deprecated extension value maps to its preferred value, not its alias

In the BCP 47 data, `islamicc` is deprecated with `preferred="islamic-civil"` and also lists `islamic-civil` as its alias.
Mapping every alias to its value would turn `islamic-civil` into `islamicc`; a value with a preferred value maps only to it, and its aliases are dropped.
This follows the definitions of the Unicode Locale Extension Data Files over the letter of UTS 35's section 3.2.1, as test262 does.
