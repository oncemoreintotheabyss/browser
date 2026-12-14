# A list of declarations inside a block is `CSSRule.nestedDeclarations`

The specification's "consume a block's contents" returns rules mixed with lists of declarations.
A qualified rule takes the first list as its `declarations` and keeps later ones among its `childRules`, as the specification says.
An at-rule keeps them all in `childRules`, because the specification leaves their meaning to each at-rule.
Rejected: a separate block-item enum, which would be a second type for the same two cases.
