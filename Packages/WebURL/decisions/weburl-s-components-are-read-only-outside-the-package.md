# `WebURL`'s components are read-only outside the package

Public setters on the record would let a caller build a URL the parser could never produce; changes go through the standard's setter algorithms instead.
