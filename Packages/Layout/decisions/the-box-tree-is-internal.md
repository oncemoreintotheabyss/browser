# The box tree is internal

Only the fragment tree is public.
Box construction can then change (for instance, to an arena, or to building lazily) without anyone noticing.
Tests reach it with `@testable import` and compare `Box.dump()`.
