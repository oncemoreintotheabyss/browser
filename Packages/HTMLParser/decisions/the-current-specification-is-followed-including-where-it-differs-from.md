# The current specification is followed, including where it differs from older parsers

There is no "in select" insertion mode any more, `select` is a scope boundary, processing instructions are tokens, and the adoption agency algorithm is the current text.
The sanitizer, declarative shadow roots, `<template for>` patching, and speculative parsing are woven through the same text and are left out: they need a DOM or a fetcher.
