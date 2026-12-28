# Properties StyleOutput does not carry yet are parsed and cascaded as uncarried properties

A property `StyleOutput` has no place for yet is parsed against its grammar and cascaded as `PropertyID.uncarried`, and its value goes no further than the cascade.
Its declaration is then kept as a known property's is: an invalid value is dropped, `@supports` and `CSS.supports()` answer for it, `element.style` and `all` include it, and the coverage check counts it.
Parsing waits for no contract change, and the computed value comes with the `StyleOutput` change that gives it a place, a pull request of its own.
Each spec unit names its uncarried properties beside their grammar (`UncarriedProperty`), and their names are registered in a table of their own, `PropertyRegistry.uncarriedDefinitions`, from which a property moves to the main table once `StyleOutput` carries it.
An enum of every uncarried property was rejected: each spec unit would edit the same file.
Leaving them unparsed until `StyleOutput` carries them was rejected: a page's `@supports` and its declarations of them would be wrong for longer than they need to be.
