# Collapsed spaces are removed, not kept at zero width

CSS Text 3 says a collapsible space after another is "collapsed to have zero advance width" and keeps its soft wrap opportunity.
Layout removes it: the space before it already ends the segment, so the opportunity is the same and the text Paint gets has no invisible characters.
Segment breaks that collapse become spaces in every script (section 4.1.3 leaves the rule to the browser; the East Asian removal rule is not done).
Carriage returns are spaces and form feeds are not white space, as section 4.1 says, which changed `Box.isCollapsibleWhiteSpace` from the earlier reading.
