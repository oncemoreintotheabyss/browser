# A property is implemented when DeclarationParser accepts initial for it

The CSS property coverage check counts a property as one Style has when `DeclarationParser` accepts `<property>: initial`, the way a page's declaration of it would reach the cascade.
Every property Style knows takes the CSS-wide keywords, and an unknown one takes nothing.
Reading `PropertyRegistry` instead was rejected: it is internal, and a name in it that the parser still dropped would count as implemented.
Accepting a property is all the check asks; whether its computed value reaches `StyleOutput` and Layout or Paint acts on it is for each property's own issue and the web-platform-tests ratchets.
The gap lists' issues were ranked by Chrome Platform Status's CSS property popularity on 2026-12-25: the six most used properties with no issue have issues of their own, existing issues are named where they cover a property, and the rest have one issue per spec, labelled `maybe` where no property of it is on 0.1% of page loads.
