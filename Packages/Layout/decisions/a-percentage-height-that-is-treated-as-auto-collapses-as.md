# A percentage height that is treated as `auto` collapses as `auto`

CSS 2.2 says such a height's "used height is calculated as if 'auto' was specified", which leaves its computed value a percentage, while the margin collapsing rules ask for an "'auto' computed 'height'".
CSS 2.1 said the value "computes to 'auto'", and browsers collapse.
Layout follows 2.1 and browsers: `BlockHeight.specified` is nil in both cases and collapsing reads only that.
