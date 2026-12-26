extension PropertyParsingPages {
  /// The files of `css/css-grid/parsing` that `ComputedStylePageTests` runs: those of the grid
  /// properties Style has.
  /// The files of `grid-template` and `grid` wait for those properties,
  /// since their invalid cases would pass only because Style rejects every value; so do the
  /// files that need a grid laid out (implicit tracks, intrinsic `repeat()`), none of whose
  /// subtests pass.
  static let gridFiles: [String] = [
    "css/css-grid/parsing/grid-area-computed.html",
    "css/css-grid/parsing/grid-area-invalid.html",
    "css/css-grid/parsing/grid-area-shorthand.html",
    "css/css-grid/parsing/grid-area-valid.html",
    "css/css-grid/parsing/grid-auto-columns-computed.html",
    "css/css-grid/parsing/grid-auto-columns-invalid.html",
    "css/css-grid/parsing/grid-auto-columns-valid.html",
    "css/css-grid/parsing/grid-auto-flow-computed.html",
    "css/css-grid/parsing/grid-auto-flow-invalid.html",
    "css/css-grid/parsing/grid-auto-flow-valid.html",
    "css/css-grid/parsing/grid-auto-rows-computed.html",
    "css/css-grid/parsing/grid-auto-rows-invalid.html",
    "css/css-grid/parsing/grid-auto-rows-valid.html",
    "css/css-grid/parsing/grid-column-invalid.html",
    "css/css-grid/parsing/grid-column-shortest-serialization.html",
    "css/css-grid/parsing/grid-column-shorthand.html",
    "css/css-grid/parsing/grid-row-invalid.html",
    "css/css-grid/parsing/grid-row-shortest-serialization.html",
    "css/css-grid/parsing/grid-row-shorthand.html",
    "css/css-grid/parsing/grid-template-areas-computed.html",
    "css/css-grid/parsing/grid-template-areas-invalid.html",
    "css/css-grid/parsing/grid-template-areas-one-cell.html",
    "css/css-grid/parsing/grid-template-areas-valid.html",
    "css/css-grid/parsing/grid-template-columns-computed-nogrid.html",
    "css/css-grid/parsing/grid-template-columns-computed-withcontent.html",
    "css/css-grid/parsing/grid-template-columns-computed.html",
    "css/css-grid/parsing/grid-template-columns-invalid.html",
    "css/css-grid/parsing/grid-template-columns-valid.html",
    "css/css-grid/parsing/grid-template-rows-computed-nogrid.html",
    "css/css-grid/parsing/grid-template-rows-computed-withcontent.html",
    "css/css-grid/parsing/grid-template-rows-computed.html",
    "css/css-grid/parsing/grid-template-rows-invalid.html",
    "css/css-grid/parsing/grid-template-rows-valid.html",
  ]
}
