# Colors that depend on the color scheme are resolved per element

`color-scheme` is Style's own inherited property (`PropertyID.colorScheme`, `ColorSchemeValue`), like the counter properties: `StyleOutput` does not carry it.
An element's used color scheme is CSS Color Adjust 1, section 2.1's: the user's preference (`MediaEnvironment.preferredColorScheme`, which the engine takes from the system's appearance) when the element supports it, else the first of `light` and `dark` it names, else light; `normal` supports the page's supported color schemes, the first HTML `meta name=color-scheme` whose `content` parses as `color-scheme` (HTML, section 4.2.5.4).
`light-dark()` and the system colors need that scheme, so like `currentcolor` inside a color function they fail while a stylesheet is read and the declaration is parsed again when computed (`ColorParser.colorScheme`, a task-local), after `color-scheme`.
`color`'s initial value is `CanvasText` in the used scheme, which the root takes when nothing sets its color.
`StyledDocument.colorScheme` is the root's used scheme and `canvasColor` its `Canvas`, for Paint's `canvasColor`.
A dark scheme's system colors are Chromium's (`Canvas` #121212, `CanvasText` white, `LinkText` #9e9eff, `VisitedText` #d0adf0, and so on), with `Mark`, `MarkText`, and `GrayText` as in light.
A `body`'s `link`, `vlink`, and `alink` attributes are the document's `LinkText`, `VisitedText`, and `ActiveText` in either scheme (`LinkColors`, HTML, section 15.3.2), and reach the parser the same way (`ColorParser.linkColors`).
Known limit: a system color is resolved where it is declared and inherited as a color, so a child with another scheme keeps its parent's `CanvasText`; browsers keep the keyword until used, which needs `StyleOutput` to carry system colors.
Rejected: a `StyleOutput` property for the scheme and a dark canvas in Paint (Paint already takes the canvas color, and nothing else downstream needs the scheme); resolving system colors once per document from the root's scheme (wrong inside an element with its own `color-scheme`, which is what sites use to theme parts of a page).
