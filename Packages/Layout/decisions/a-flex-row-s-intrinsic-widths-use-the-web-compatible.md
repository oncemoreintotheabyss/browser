# A flex row's intrinsic widths use the Web-compatible algorithm

A row's max-content width is the sum of its items' max-content contributions, and a single-line row's min-content width the sum of their min-content contributions (CSS Flexible Box Layout 1, section 9.9.1.2); a multi-line row's min-content width is the largest min-content contribution (section 9.9.1.3).
Each contribution is section 9.9.3's: the larger of the outer content size and the outer `width`, capped by the flex base size when the item cannot grow, floored by it when it cannot shrink, then held within its min and max widths (`IntrinsicWidths.flexItemContribution`).
A percentage `flex-basis` has nothing to resolve against there, so it neither caps nor floors, as wpt `intrinsic-size/row-compat-001.html` needs of `flex: 1 0 calc(70% - 10.5px)`.
Rejected: the ideal algorithm of section 9.9.1.1, with desired and chosen flex fractions, which the spec itself calls not Web-compatible; two cases of wpt `intrinsic-size/row-005.html` expect it and stay failing.
