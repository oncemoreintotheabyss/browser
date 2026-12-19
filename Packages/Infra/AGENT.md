# Infra

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The [WHATWG Infra Standard](https://infra.spec.whatwg.org/): the code points, bytes, strings, JSON, forgiving-base64, and namespaces that other standards refer to instead of defining again.
Each of those algorithms lives here once, so that no package implements its own copy.
Infra's data structures (lists, stacks, queues, ordered sets and maps, structs, tuples) are Swift's own types, and its conventions for writing algorithms are not code, so neither is here.
It imports nothing, not even Foundation, and depends on no other package.

## Contract

Exposed:

- `ForgivingBase64.decode(_:)`: "forgiving-base64 decode", the bytes a string encodes, or nil for failure.
- `ForgivingBase64.encode(_:)`: "forgiving-base64 encode", bytes as base64 with padding.

Consumed: nothing.

## Conformance

Infra has no conformance suite of its own: web-platform-tests' `infra` folder tests the harness, not this standard.
Its algorithms are tested here against data files in `Tests/Fixtures/`, one per algorithm, in the shape web-platform-tests uses for shared data (`fetch/data-urls/resources/base64.json`), so that they can be proposed upstream.
Upstream, they are measured through the suites of the standards that use them.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
