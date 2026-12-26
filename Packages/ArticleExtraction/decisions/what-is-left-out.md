# What is left out

Clutter goes before the article is looked for, so that comments and link lists do not pass for it; its title and byline go after.
When a rule is in doubt it keeps: a leftover link is a smaller fault than a hole in the text.

| Left out | How it is known | Kept all the same |
| --- | --- | --- |
| Navigation, buttons, asides, footers, menus, dialogs | HTML's elements and ARIA's roles for them | |
| Forms | `form` | One with a quarter of the page's running text: some servers wrap the whole page in a form |
| Boxes to share, subscribe, or buy, and related stories | A word in the class or ID | Paragraphs, lists, tables, and anything with a quarter of the running text: the word can be about the page |
| Advertisements | `ad` and words like it, whole, in the class or ID | One with a whole paragraph: Medium generates names such as `ad`, and Wikipedia IDs such as `mwAdU` |
| Comments | `comment` in the class or ID, after the article and before little else | A chapter of that name, as in RFC 9110 |
| Lists of links to other pages | No running text, and seven tenths of the text in links | A table of contents, a list beside a paragraph, and one with pictures |
| Labels | The whole text is `Advertisement` or the like | |
| A heading right before one of these, with nothing left under it | | |
| Elements that show nothing | | What a link leads to, and a space between words |

The words are in `ClutterFinder` and `ElementNames`.
They come from listing which class names the pages looked at give to the boxes around their articles, and keeping those that several sites share.
The shares were chosen as in [how the article is found](how-the-article-is-found.md).

## The title

A first or second heading that repeats the title goes, with what stands before it: a section's name, a date, a link to print.
Pictures before it stay, and nothing goes when running text comes first.

## The byline

The first author that a link type (`rel="author"`) or schema.org's property (`itemprop="author"`) marks, or else the first element named `author` or `byline`, up to the end of the article.
A hundred characters is the most it can have, so that a biography is not one.
The whole line around it leaves the text.
When the metadata names an author, that name stays the byline, and the line leaves only if it has the same name.

Some test pages expect otherwise, and ours is kept:

- `herald-sun-1`, `liberation-1`, and `salon-1` expect the author of another story on the page.
- `blogger`, `links-in-tables`, `simplyfound-1`, `telegraph`, and `wordpress` expect none, although the page names one.
- `seattletimes-1` and `spiceworks` expect a date.

## The opening

Many news sites put the first line or two in a header of their own, with the title.
A paragraph or lower heading between the title and the article belongs to it, unless it holds the date.
A short one that is also the excerpt stays out; most of the test pages that have one expect that.

A `figure` with a picture or video there belongs to the article too, with its caption: it is often the main picture.
Three test pages that passed the words-only check expect no caption there and now fail it, and one more passes.
The owner chose the pictures over the count (#3240): the pages are a measure, not a specification.
