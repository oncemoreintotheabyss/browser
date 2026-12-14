# Keywords outside `StyleOutput` are matched and then dropped or mapped

`font-variant` in `font`, `white-space-trim` in `white-space`, `text-wrap-style` in `text-wrap`, and every `background` part but the color are matched against their grammar, so an invalid shorthand is still dropped, and then discarded because `StyleOutput` has nowhere to put them.
Generic font families `StyleOutput` has no case for (`math`, `ui-serif` and the other `ui-` families, `generic()`) are left out of the family list, which is what font matching would do with them anyway.
`word-break: break-word` is `normal` (its effect on `overflow-wrap` cannot be expressed).
`font-style: left` and `right`, `font-size: math`, `display: ruby` and `run-in`, and `content` images, counters, and `leader()` are not supported and make their declaration invalid.
