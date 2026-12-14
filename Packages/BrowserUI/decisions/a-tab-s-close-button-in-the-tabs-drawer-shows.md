# A tab's close button in the tabs drawer shows only while the pointer is over the tab

Rejected: showing it on every tab all the time, which crowds the small-icon layouts, where the button would cover most of each 16-point icon.
The button sits over the cell, outside the cell's accessibility element, so it is a button of its own while it shows; the cell also carries a "Close Tab" accessibility action, so VoiceOver can close a tab without hovering.
