# `IconLink.ranked` takes `includesVector` (default `false`, so existing callers are unchanged), for an engine that can turn an SVG icon into a bitmap itself (issue 485): vector icons then come first, since they fit any size, and the engine hands the app the bitmap in `PageIcon.data`, keeping `url` the SVG's

`isVector` is public so such an engine can tell which candidates to draw.
The app still decodes only bitmaps.
