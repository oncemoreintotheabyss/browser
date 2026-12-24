# Entity expansions are limited to one million references

Expanding more than 1,000,000 references to entities declared in the internal subset, counted across the document and inside other entities, is a fatal error.
Character references and the five predefined entities (`&lt;` and the rest) do not count: they expand to one character and cost nothing extra.
Neither libxml2 nor expat counts references; libxml2 instead charges each expansion a fixed cost of 20 bytes against its amplification limit (`XML_ENT_FIXED_COST`).
A count is simpler to state and test, and it stops the many-small-entities variant of quadratic blowup even when the expanded text stays under the amplification limit.
