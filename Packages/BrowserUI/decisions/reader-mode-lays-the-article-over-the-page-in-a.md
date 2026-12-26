# Reader mode lays the article over the page in a second page of the tab's engine (`TabReader`)

The tab's own page stays loaded underneath, disabled and hidden from VoiceOver, so turning Reader mode off is instant and keeps where it was scrolled to.
Back, Forward, the address, the title, the icon, and history are the tab's own page's, which never hears of the article.
Find, snapshots, and downloads go to the page in view (`shownPage`).
The zoom commands change `ReaderSettings.zoom` while an article shows, one size for every article in every window, and the site's own zoom while none does: articles all look alike, so one size suits them all, whatever the site was zoomed to.
One value, `ReaderState`, says whether an article is due: where the tab is, whether it is loading, whether Reader mode is on there, and the font.
Every change of it drops the article being made, so one that arrives late never shows.
The article showing stays while its page loads again, and is not replaced by the same article, so stopping a load, or following a link that turns out to be a download, keeps the reader's place.
Reload does replace it, since a picture in it may have failed to load.
The page is silent while its article covers it, as under a flag's cover: nothing in view could stop its sound, and the article may hold the same video.
Reader mode is never tried in advance; a page found to have no article says so for four seconds and has Reader mode turned off, for every tab on that address.
Rejected: loading the article in the tab's own page, which puts it in the page's history and loses the page's state.
Rejected: dimming the button on pages without an article, which would mean making every page's article in case it is asked for.
