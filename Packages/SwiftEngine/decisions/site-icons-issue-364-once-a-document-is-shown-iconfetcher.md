# Site icons (issue 364): once a document is shown, `IconFetcher` finds its icon links (`IconLinkFinder`: HTML `link` elements whose `rel` names an icon, resolved against the base URL), ranks them with `EngineInterface`'s `IconLink.ranked`, and fetches them in turn through the page's own transport, with `DocumentLoader.response(for:)`, keeping the first that ImageIO decodes

So an icon request goes out as the page's did, with its cookies.
A response is not checked for an HTTP error status (the transport does not report one); an error page fails to decode instead.
The previous icon stays until the new one is known; a newer document cancels a fetch under way.
Rejected: decoding the icon here (the app decodes it at the size it shows).
