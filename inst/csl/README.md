# Citation style

`apa.csl` is the "APA Style 7th edition" style of the Citation Style Language project
(<https://github.com/citation-style-language/styles>, `apa.csl`, commit `3c6698d7`, 2026-10-02),
by Brenton M. Wiernik, Andrew Dunning, and contributors.
It is licensed under the Creative Commons Attribution-ShareAlike 3.0 License
(<http://creativecommons.org/licenses/by-sa/3.0/>).

One change: the two non-ASCII characters (lines 84 and 85) are written as the XML entity `&#233;`,
so the file is ASCII. The style is otherwise verbatim.

`Bib()` copies the file beside each bibliography (`vignettes/apa.csl`, `.setup/quarto/bib/apa.csl`),
so a vignette, the README, and the Quarto site render without the network (`csl: apa.csl`).
To update it, replace the file from the source, repeat the change above, and name the commit here.
