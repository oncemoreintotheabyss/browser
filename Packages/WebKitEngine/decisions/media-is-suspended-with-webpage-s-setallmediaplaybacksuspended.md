# Media is suspended with WebPage's setAllMediaPlaybackSuspended

WebKit keeps the suspension across reloads and navigations, so it is set once and not again for each document.
Each change asks WebKit for the state `isMediaSuspended` has when its turn comes, so the last of several changes holds.
Known limit: a page can still be heard through Web Audio it starts or resumes while suspended (issue 3086); `WebPage` has no mute.
WebKit plays nothing on a page that has been in no window, so the tests check whether a sound is paused, not whether it is heard.
