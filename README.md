# Browser

(Real name: TBD)

A web browser, a rendering engine, and a JavaScript engine, written in Swift and SwiftUI.
Not just a wrapper around WebKit.

## Why

The web needs more browser and rendering engine diversity.

## Goals

1. A Swift/SwiftUI macOS and iOS/iPadOS app, bootstrapped by wrapping WebKit as its engine.
2. A rendering engine written in Swift.
3. A JavaScript engine written in Swift.

The app talks to engines through one interface, so engines can be swapped per tab.

## Requirements

- Apple Silicon
- macOS 27+
- iOS/iPadOS 27+
- Xcode 27.2+ (Swift 6.4)
- Ruby (version in `.ruby-version`) and Homebrew, for the repo's tooling only
- No Linux, no Windows, no Android

## Layout

```text
Packages/<Name>/   one Swift package per component, each self-contained
Templates/         what script/generate generates from
script/            repo-wide scripts; each runs the matching script in every package
```

## Development

```sh
script/bootstrap          # install tools
script/test               # test every package
script/test HTMLParser    # test one package
script/lint
script/format
script/generate Name      # generate a new package
script/changelog-add "…"  # add a changelog entry for your change
script/changelog-collect  # move pending entries into CHANGELOG.md
```

Each package has the same scripts in its own `script/` folder.

Contributors, human or otherwise: read [AGENT.md](AGENT.md) first.
The plan is in [project/PLAN.md](project/PLAN.md).

## Documentation

Start with [docs/SYSTEM.md](docs/SYSTEM.md): how a page gets on screen, every package and its status, and links to a page per area. [docs/journal/](docs/journal/README.md) tells how it was built. Conformance numbers are in [project/CONFORMANCE.md](project/CONFORMANCE.md), with a chart of them over time:

[![Tests passing over time](project/conformance/charts/total.svg)](project/CONFORMANCE.md)

[The conformance site](https://oncemoreintotheabyss.github.io/browser/spec/) drills into the same numbers, area by area, spec by spec, down to each upstream file and every failing test by name.

## Disclaimer

This is an absurdly big project and probably a bad idea. It is being tried anyhow.

## License

Public Domain, [CC0](LICENSE.md).
