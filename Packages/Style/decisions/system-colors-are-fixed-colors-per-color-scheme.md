# System colors are fixed colors per color scheme

Section 6.2 allows fixed values "which do not reflect customisation or theming choices made by the user".
In a light scheme the values are the ones Chromium and WebKit use where they agree, in a dark one Chromium's; the deprecated keywords of Appendix A map to the system color it names.
They were resolved at parse time while there was only a light scheme; now they wait for the element's used color scheme (see the color scheme decision).
