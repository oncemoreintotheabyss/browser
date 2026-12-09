# Images on the page

Images landed one pull request per package (issue 371). The styled tree gained replaced content, an image's number and natural size, so Layout and Paint read everything from the tree and the decoded images go to Raster beside the display list. Layout sizes replaced elements by CSS 2's rules, Paint draws them into their content boxes, Style turns an `img`'s `width` and `height` into hints and marks it replaced, and now the Swift engine fetches them through Fetch before it shows the page. Showing the page before its images arrive is next.
