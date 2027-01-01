extension UserAgentStylesheet {
  /// The rules for tables (section 15.3.8), and their attributes' presentational
  /// hints; the hints that need parsing are in ``TableHints``.
  static let tables = """
    /* 15.3.8 Tables */
    table { display: table; }
    caption { display: table-caption; }
    colgroup, colgroup[hidden] { display: table-column-group; }
    col, col[hidden] { display: table-column; }
    thead, thead[hidden] { display: table-header-group; }
    tbody, tbody[hidden] { display: table-row-group; }
    tfoot, tfoot[hidden] { display: table-footer-group; }
    tr, tr[hidden] { display: table-row; }
    td, th { display: table-cell; }
    colgroup[hidden], col[hidden], thead[hidden], tbody[hidden],
    tfoot[hidden], tr[hidden] {
      visibility: collapse;
    }
    table { box-sizing: border-box; border-spacing: 2px; border-collapse: separate; }
    td, th { padding: 1px; }
    th { font-weight: bold; }
    caption { text-align: center; }
    thead, tbody, tfoot, table > tr { vertical-align: middle; }
    tr, td, th { vertical-align: inherit; }
    thead, tbody, tfoot, tr { border-color: inherit; }
    table:is([rules=none i], [rules=groups i], [rules=rows i], [rules=cols i],
    [rules=all i]),
    table:is([frame=void i], [frame=above i], [frame=below i], [frame=hsides i],
    [frame=lhs i], [frame=rhs i], [frame=vsides i], [frame=box i], [frame=border i]),
    table:is([rules=none i], [rules=groups i], [rules=rows i], [rules=cols i],
    [rules=all i]) > tr > :is(td, th),
    table:is([rules=none i], [rules=groups i], [rules=rows i], [rules=cols i],
    [rules=all i]) > :is(thead, tbody, tfoot) > tr > :is(td, th) {
      border-color: black;
    }
    /* The presentational hints of tables' attributes; the ones that need
       parsing are in TableHints. */
    table[align=left i] { float: left; }
    table[align=right i] { float: right; }
    table[align=center i] { margin-inline: auto; }
    :is(thead, tbody, tfoot, tr, td, th)[align=absmiddle i] { text-align: center; }
    :is(thead, tbody, tfoot, tr, td, th):is([align=center i], [align=middle i]) {
      text-align: -webkit-center;
    }
    :is(thead, tbody, tfoot, tr, td, th)[align=left i] { text-align: -webkit-left; }
    :is(thead, tbody, tfoot, tr, td, th)[align=right i] { text-align: -webkit-right; }
    :is(thead, tbody, tfoot, tr, td, th)[align=justify i] { text-align: justify; }
    caption[align=bottom i] { caption-side: bottom; }
    :is(thead, tbody, tfoot, tr, td, th)[valign=top i] { vertical-align: top; }
    :is(thead, tbody, tfoot, tr, td, th)[valign=middle i] { vertical-align: middle; }
    :is(thead, tbody, tfoot, tr, td, th)[valign=bottom i] { vertical-align: bottom; }
    :is(thead, tbody, tfoot, tr, td, th)[valign=baseline i] { vertical-align: baseline; }
    td[nowrap], th[nowrap] { white-space: nowrap; }
    table:is([rules=none i], [rules=groups i], [rules=rows i], [rules=cols i],
    [rules=all i]) {
      border-style: hidden;
      border-collapse: collapse;
    }
    table[frame=void i] { border-style: hidden; }
    table[frame=above i] { border-style: outset hidden hidden hidden; }
    table[frame=below i] { border-style: hidden hidden outset hidden; }
    table[frame=hsides i] { border-style: outset hidden outset hidden; }
    table[frame=lhs i] { border-style: hidden hidden hidden outset; }
    table[frame=rhs i] { border-style: hidden outset hidden hidden; }
    table[frame=vsides i] { border-style: hidden outset; }
    table[frame=box i], table[frame=border i] { border-style: outset; }
    table:is([rules=none i], [rules=groups i], [rules=rows i]) > tr > :is(td, th),
    table:is([rules=none i], [rules=groups i], [rules=rows i]) > :is(thead, tbody, tfoot) > tr > :is(td, th) {
      border-width: 1px;
      border-style: none;
    }
    table[rules=cols i] > tr > :is(td, th),
    table[rules=cols i] > :is(thead, tbody, tfoot) > tr > :is(td, th) {
      border-width: 1px;
      border-block-style: none;
      border-inline-style: solid;
    }
    table[rules=all i] > tr > :is(td, th),
    table[rules=all i] > :is(thead, tbody, tfoot) > tr > :is(td, th) {
      border-width: 1px;
      border-style: solid;
    }
    table[rules=groups i] > colgroup {
      border-inline-width: 1px;
      border-inline-style: solid;
    }
    table[rules=groups i] > :is(thead, tbody, tfoot) {
      border-block-width: 1px;
      border-block-style: solid;
    }
    table[rules=rows i] > tr,
    table[rules=rows i] > :is(thead, tbody, tfoot) > tr {
      border-block-width: 1px;
      border-block-style: solid;
    }
    :is(table, thead, tbody, tfoot, tr) > form { display: none !important; }
    """
}
