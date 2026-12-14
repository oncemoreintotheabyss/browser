# Images depends on DisplayList, not on Raster

The cache is keyed by `ImageIdentifier`, the name display lists already use, so it depends on `DisplayList`, which itself depends on nothing.
It returns `[ImageIdentifier: CGImage]`, exactly what `RasterResources(images:)` takes, so it does not need Raster; a Metal rasterizer would take the same table.
