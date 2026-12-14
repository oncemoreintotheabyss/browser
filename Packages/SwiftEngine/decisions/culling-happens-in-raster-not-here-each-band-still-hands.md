# Culling happens in Raster, not here: each band still hands Raster the whole list moved up, and Raster skips every command outside the surface

Measured with `BandDrawingBenchmark` on `long.html` (137 KB, 2,642 commands, 41 bands of 900 by 1024 at 2x, release, best of five per band, including making the image): no culling 7.1 to 8.0 ms a band; culling in Raster 3.1 ms; cutting each band's list here before drawing 2.9 ms; an empty band 1.8 ms.
The 0.2 ms did not pay for a second copy of every command's bounds that cannot see through transforms.
Run it with `SWIFTENGINE_BENCHMARK=1 swift test -c release -Xswiftc -enable-testing --filter BandDrawingBenchmark`.
