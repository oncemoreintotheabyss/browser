# White space between blocks makes no box

When a block container's inline-level children are wrapped in anonymous block boxes, a run that is nothing but collapsible white space text is dropped, and so is such a run between two blocks inside an inline.
Section 9.2.2.1: "White space content that would subsequently be collapsed away according to the 'white-space' property does not generate any anonymous inline boxes."
Rejected: making the boxes and letting inline layout find them empty.
That works too (an empty line box is ignored), but every `\n` between two paragraphs would cost a box and a fragment.
Which characters collapse depends on `white-space-collapse`; `Box.isCollapsibleWhiteSpace` holds the rule.
