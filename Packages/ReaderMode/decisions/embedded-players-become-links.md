# Embedded players become links

Decided by the owner (#3036): an `iframe`, `embed`, or `object` becomes a link to its video, as a player needs its site's scripts.
The link's text is the player's `title`, or else "Video on youtube.com" with the site's own name.
A YouTube or Vimeo player links to the video's ordinary page, which is better to watch it on; the player of any other site to its own address.

ArticleExtraction has already left out embeds that are no players.
Plain `video` and `audio` stay.
