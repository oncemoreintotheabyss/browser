# How the article is found

The article is where the running text is.

1. What the page hides is taken out, and what HTML and ARIA say is never the article (`nav`, `aside`, `footer`, buttons, and the roles like them) is not counted.
2. Every block's running text is measured: the runs of text that are long enough to be a sentence and are mostly not links.
3. The search starts from the page's `article`, or else its `main`, when one holds at least half the running text and no other holds a fifth as much as it.
   Several like that are a list of articles, and the search starts from the body.
4. From there it goes down to the child with the most running text, for as long as that child holds nearly all of it.
5. The siblings that carry the text on are kept, in order: paragraphs, elements with the same name and class as the found part, and the heading right before one of those.
6. When what was found has no whole paragraph, or too little text, the search is made once more, counting lines from 10 characters: a poem, or a photo story with a line under each picture.
   That takes 1500 characters, and at most a tenth of the text in links.
   Otherwise the page has no article.

It works on lengths and shares, not on a page's class names, which say how it looks more often than what it is.

## The numbers

Each was chosen by trying values on Mozilla's test pages, comparing words only, and then on 20 pages outside them: Wikipedia in three languages, MDN, NASA, ProPublica, an RFC, a novel, a README, two personal sites, three blogs, and home, search, and login pages.

| Number | Value | What it does |
| --- | ---: | --- |
| Sentence | 40 characters | At 80, articles in Chinese and Japanese and those with many short lines lose text. |
| Links in a sentence | under half | A longer list of links in one paragraph is a menu. |
| Nearly all | 0.85 | From 0.7 to 0.85 the test pages do equally well; above it, what stands beside the article comes in. At 0.8, MDN's pages lose their first paragraph. |
| A neighbor's running text | 3 of 5 | Below it, boxes of links that share the article's class come in. |
| Paragraph | 140 characters | The home pages tried have none that long, and every article has several. |
| Article | 300 characters | Two or three sentences: enough for a short notice, and more than the fine print of a login form. |

A character of Chinese, Japanese, or Korean counts as two.

## Known limits

- A home page or a category page with a real paragraph about itself still gives an article.
- The smallest test pages, with one sentence or less, give none.

Rejected: the part whose text most outweighs the other text in it.
It lost fewer paragraphs, but kept a menu or a list of stories on one page in five.
