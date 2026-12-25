# Keywords outside `StyleOutput` are matched and then dropped or mapped

Every `background` part but the color is matched against its grammar, so an invalid shorthand is still dropped, and then discarded because `StyleOutput` has nowhere to put it.
Generic font families `StyleOutput` has no case for (`math`, `ui-serif` and the other `ui-` families, `generic()`) are left out of the family list, which is what font matching would do with them anyway.
`word-break: break-word` is `normal` (its effect on `overflow-wrap` cannot be expressed).
`font-style: left` and `right`, `font-size: math`, `display: ruby` and `run-in`, `content` images, counters, and `leader()`, and the alternates of `font-variant` (`historical-forms` and the functions) are not supported and make their declaration invalid.
