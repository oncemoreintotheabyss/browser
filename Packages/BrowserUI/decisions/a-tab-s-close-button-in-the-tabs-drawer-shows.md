# A tab's close button in the tabs drawer shows only while the pointer is over the tab

Rejected: showing it on every tab all the time, which crowds the small-icon layouts, where the button would cover most of each 16-point icon.
In the two icon-only layouts, only the selected tab has the button, centered over the icon, which an overlay fades so that the button stands out.
There is no room beside the icon, and a button over it on every tab would close tabs that a click meant to select; the other tabs close from the context menu.
In the other layouts the button sits wholly inside the tab: in its top leading corner, or at the end of the row in the icon and title layout.
Rejected: hanging it half off the corner, into the space between tabs, and putting it over the site icon in a row.
Its colors are the system's: a `.background` ✕ on a `.secondary` circle, which turns `.primary` while the pointer is over the button itself.
Rejected: fixed near-black and near-white circles, which looked no better and do not follow the system.
Closing a tab can bring the next one, with its own button, under a pointer that has not moved, so a double click can close two; the owner accepts that for now.
The button is drawn over the cell, outside the cell's accessibility element, so it is a button of its own while it shows; the cell also carries a "Close Tab" accessibility action, so VoiceOver can close a tab without hovering.
