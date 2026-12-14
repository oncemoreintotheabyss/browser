# Media features have fixed answers but the viewport and the color scheme

`MediaEnvironment` carries the viewport size, resolution, and the preferred color scheme (`prefers-color-scheme`); every other feature answers for a color screen with a fine pointer that can hover, no other user preferences, and `scripting: none` (there is no script engine in the pipeline yet, so `<noscript>` content is shown, as HTML's UA stylesheet implies).
