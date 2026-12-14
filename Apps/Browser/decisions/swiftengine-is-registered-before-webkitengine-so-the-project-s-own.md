# `SwiftEngine` is registered before `WebKitEngine`, so the project's own engine is the default for a new tab and the engine picker offers WebKit (the owner's choice, 2026-12-10; until then WebKit was first)

Restored tabs keep the engine they were saved with.
Checked in the running macOS app: switching a tab to Swift reloads its address with the Swift engine, links and back and forward work.
Plain `http` sites other than localhost fail under App Transport Security with the Swift engine (URLSession enforces it, WebKit's web content does not); allowing them needs an Info.plist with `NSAppTransportSecurity`, which the generated Info.plist cannot hold.
Left for a decision of its own.
