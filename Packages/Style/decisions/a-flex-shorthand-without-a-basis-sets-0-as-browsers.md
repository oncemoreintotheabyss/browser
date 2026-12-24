# A flex shorthand without a basis sets 0%, as browsers do

`flex: 1` sets `flex-basis` to `0%`.
CSS Flexible Box Layout 1, section 7.1, says the omitted basis is `0`, but Blink, Gecko, and WebKit all set `0%`, and web-platform-tests' `css/css-flexbox/parsing` files expect `1 1 0%`.
Rejected: `0px`, the specification's letter, which no shipping engine follows.
The difference shows in layout: a percentage basis against an indefinite main size is treated as `content`, as in those engines.
