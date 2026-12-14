# Bands are drawn ahead of the scroll (issue 438): once a band's own picture is drawn, its view has the cache draw the next two bands in the direction the page is scrolling (`BandsAhead`, which guesses the direction from the band that came into view before; down at first)

A fast fling then finds the bands below already drawn instead of blank for the 3 ms each takes.
The cache's limit (24 pictures) still applies, so two extra pictures cost about 15 MB at 2x.
Rejected for now: tiles smaller than a band (more pictures and more commands crossing tile edges for each one; drawing ahead removes the blank frames without them).
Not measured in the running app yet.
