#!/bin/sh
# Link previews (iMessage, Instagram, etc.) read the page's <head> without running its
# JavaScript. This makes quiz.html, a copy of index.html with the free quiz's own title.
set -e
T='FREE Identity Quiz'
D='Where does your identity really live? Find out in 2 minutes.'
sed -e "s|<title>.*</title>|<title>$T</title><meta property=\"og:title\" content=\"$T\"><meta property=\"og:description\" content=\"$D\"><meta property=\"og:type\" content=\"website\">|" \
    -e "s|<meta name=\"description\" content=\"[^\"]*\">|<meta name=\"description\" content=\"$D\">|" index.html > quiz.html
grep -q "<title>$T</title>" quiz.html
grep -q "name=\"description\" content=\"$D\"" quiz.html
