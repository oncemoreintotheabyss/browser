# Scope proximity comes after specificity

The cascade compares scope proximity after specificity and before order of appearance, as CSS Cascading and Inheritance 6, section 6.1, now orders them.
A more specific rule wins over a nearer scoping root; proximity only breaks ties of specificity.
Rejected: proximity before specificity, the order of earlier drafts, which web-platform-tests' `scope-specificity.html` checks against.
