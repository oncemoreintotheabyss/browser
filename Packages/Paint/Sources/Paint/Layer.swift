import DisplayList
import Layout
import StyleOutput

/// A box that is painted apart from the normal flow of its stacking
/// context: a stacking context, or a positioned box with `z-index: auto`.
///
/// [CSS 2, appendix E.2](https://drafts.csswg.org/css2/#painting-order)
/// paints a stacking context's child stacking contexts with negative levels
/// after its own background (step 3), then its normal flow (steps 4 to 7),
/// then its positioned descendants and child stacking contexts of level 0 in
/// tree order (step 8), then those with positive levels (step 9). A
/// positioned box with `z-index: auto` is painted in step 8 "as if it
/// generated a new stacking context, but any positioned descendants and
/// descendants which actually create a new stacking context should be
/// considered part of the parent stacking context, not this new one."
struct Layer {
  /// The box, and where it is.
  var placed: PlacedBox

  /// How it takes part in painting order.
  var role: PaintRole

  /// Whether the box is the root element's.
  var isRoot: Bool

  /// The clips of the boxes between the parent stacking context and this
  /// box, outermost first, in absolute coordinates, as the commands that
  /// push them (rectangular or rounded). Painting in tree order would have
  /// pushed them; painting the layer apart has to push them again.
  var clips: [Command]

  /// The transform the box and everything in it is painted in, inside
  /// `clips`, or nil when it has none.
  var transform: TransformMatrix?

  /// Child stacking contexts with negative levels, in painting order.
  var negativeLayers: [Layer] = []

  /// Positioned descendants with `z-index: auto` and child stacking
  /// contexts of level 0, in tree order.
  var zeroLayers: [Layer] = []

  /// Child stacking contexts with positive levels, in painting order.
  var positiveLayers: [Layer] = []

  /// Adds a layer to this stacking context. Layers must be added in tree
  /// order; each list is kept in painting order: by level, and in tree
  /// order within a level.
  mutating func add(_ layer: Layer) {
    let level = layer.role.level
    if level < 0 {
      let index = negativeLayers.firstIndex { $0.role.level > level } ?? negativeLayers.endIndex
      negativeLayers.insert(layer, at: index)
    } else if level == 0 {
      zeroLayers.append(layer)
    } else {
      let index = positiveLayers.firstIndex { $0.role.level > level } ?? positiveLayers.endIndex
      positiveLayers.insert(layer, at: index)
    }
  }
}
