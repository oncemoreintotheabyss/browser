/// The computed value of `display`, in the two-value model: how the box takes
/// part in its parent's layout (outside) and how it lays out its own contents
/// (inside).
///
/// [CSS Display 4, section 2](https://drafts.csswg.org/css-display-4/#the-display-properties)
///
/// Style has already applied the adjustments that depend on other properties
/// and on the tree (blockification of floats, of absolutely positioned boxes,
/// and of the root element), so Layout takes this value as it is.
///
/// In JSON it is the shortest CSS spelling, as a string: `"block"`,
/// `"inline-block"`, `"list-item"`, `"flow-root list-item"`, `"none"`.
/// ``Display/keywords`` lists every spelling.
public enum Display: Sendable, Hashable {
  /// The element generates a box.
  ///
  /// `isListItem` is the `list-item` keyword: the box also gets a `::marker`.
  /// CSS only allows it with `flow` and `flow-root` insides.
  case box(outside: DisplayOutside, inside: DisplayInside, isListItem: Bool)

  /// `display: contents`: the element generates no box, but its children and
  /// pseudo-elements do, as if they were children of the element's parent.
  case contents

  /// A box that only makes sense inside a particular layout mode: a table
  /// row, a table cell, and so on.
  case layoutInternal(DisplayInternal)

  /// `display: none`: the element and its descendants generate no boxes.
  case none

  /// `display: block`.
  public static let block = Self.box(outside: .block, inside: .flow, isListItem: false)

  /// `display: flow-root`.
  public static let flowRoot = Self.box(outside: .block, inside: .flowRoot, isListItem: false)

  /// `display: inline`, the initial value.
  public static let inline = Self.box(outside: .inline, inside: .flow, isListItem: false)

  /// `display: inline-block`.
  public static let inlineBlock = Self.box(outside: .inline, inside: .flowRoot, isListItem: false)

  /// `display: list-item`.
  public static let listItem = Self.box(outside: .block, inside: .flow, isListItem: true)
}

/// The outer display type: the box's role in its parent's formatting context.
///
/// [CSS Display 4, section 2.1](https://drafts.csswg.org/css-display-4/#outer-role)
public enum DisplayOutside: String, Sendable, Hashable, Codable, CaseIterable {
  case block
  case inline

  /// `run-in`: an inline box that may merge into the block that follows (CSS Display 4,
  /// section 4). Nothing merges run-ins yet.
  case runIn = "run-in"
}

/// The inner display type: the formatting context the box makes for its
/// contents.
///
/// [CSS Display 4, section 2.2](https://drafts.csswg.org/css-display-4/#inner-model)
public enum DisplayInside: String, Sendable, Hashable, Codable, CaseIterable {
  case flex
  case flow
  case flowRoot = "flow-root"
  case grid

  /// A ruby container ([CSS Ruby 1](https://drafts.csswg.org/css-ruby-1/)). Nothing lays out
  /// ruby yet.
  case ruby

  case table

  /// The 2009 flexible box, `-webkit-box`: see
  /// ``ComputedStyle/displayWithoutWebKitBox``.
  case webkitBox = "-webkit-box"
}

/// The layout-internal display types: the parts of a table and of ruby.
///
/// [CSS Display 4, section 2.4](https://drafts.csswg.org/css-display-4/#layout-specific-display)
public enum DisplayInternal: String, Sendable, Hashable, Codable, CaseIterable {
  case rubyBase = "ruby-base"
  case rubyBaseContainer = "ruby-base-container"
  case rubyText = "ruby-text"
  case rubyTextContainer = "ruby-text-container"
  case tableCaption = "table-caption"
  case tableCell = "table-cell"
  case tableColumn = "table-column"
  case tableColumnGroup = "table-column-group"
  case tableFooterGroup = "table-footer-group"
  case tableHeaderGroup = "table-header-group"
  case tableRow = "table-row"
  case tableRowGroup = "table-row-group"
}
