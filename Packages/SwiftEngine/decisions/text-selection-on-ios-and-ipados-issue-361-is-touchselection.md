# Text selection on iOS and iPadOS (issue 361) is `TouchSelection`, used in place of the pointer's `SelectionPointer` there (whose drag with no minimum distance would also catch scrolling): a tap follows a link or drops the selection; a long press (0.4 s) selects the word and, dragged on, moves the end; a handle at each end (`TouchSelectionHandles`, placed on `selectionEnds`' caret rectangles) moves that end while the other stays (`moveSelectionEnd`)

SwiftUI has no edit menu and no pasteboard without UIKit, so the bar above the selection offers Copy through `ShareLink` (its sheet has Copy) and Select All, and a hardware keyboard's Command-C works through `copyable`.
Built for the iOS simulator only; not tried by touch, since the simulator tools cannot tap.
Rejected: `UIEditMenuInteraction` and `UIPasteboard` (UIKit).
