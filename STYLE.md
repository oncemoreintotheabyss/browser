# Code style

How code in this repo is written, for agents and humans alike.

`swift format` owns layout and SwiftLint owns what it can check. This guide covers what tools cannot decide. When a rule here can be enforced by a tool, move it into the tool's config and delete it from here.

## Naming

### Initialisms keep their capitalization

An initialism or acronym is written the way it is written in prose, not as if it were an ordinary word.

| Yes           | No            |
| ------------- | ------------- |
| `HTTPParser`  | `HttpParser`  |
| `JSONValue`   | `JsonValue`   |
| `parseHTML()` | `parseHtml()` |
| `baseURL`     | `baseUrl`     |
| `nodeID`      | `nodeId`      |
| `CSSOMView`   | `CssomView`   |

When a lowerCamelCase name starts with an initialism, the whole initialism is lowercase, following the Swift API Design Guidelines:

| Yes            | No                                        |
| -------------- | ----------------------------------------- |
| `urlParser`    | `uRLParser`, `URLParser` (for a variable) |
| `htmlDocument` | `hTMLDocument`                            |
| `id`           | `iD`                                      |

This applies everywhere a name appears: types, functions, properties, enum cases, files, folders, and package names.
