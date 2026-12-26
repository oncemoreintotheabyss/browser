# Why some test pages still fail

These are the kinds of page that the words-only check still fails, and why each stays.

- **We keep more, on purpose:** captions and photo credits, a formula where Mozilla keeps the picture of it, Wikipedia's notes above a section, a subheading right under the title, a reviewer's name.
  The main picture between the title and the text is one of these: `aclu`, `liberation-1`, and `videos-2` expect no caption there (#3240).
- **We leave out more, on purpose:** the author's biography, readers' comments, and forms to subscribe.
- **Too short:** a page of a sentence or two has no article here.
  A lower limit risks making one of login forms and error pages.
- **Boxes we do not recognize:** a gallery's links, and a list of latest news on another host of the same site, as on `aktualne`.
  A gallery's captions stay on purpose.
- **A section front** of a news site, `nytimes-5`, is not an article, so we give none where Mozilla expects its summaries.
- **Words joined or split** where Mozilla's markup differs from the page's own.
