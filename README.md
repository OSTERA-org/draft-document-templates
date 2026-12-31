# OSTERA Templates

This repository contains text-based templates that can be used for authoring various work items at OSTERA. 

## Official Text

`official-text/` is the master copy of the wording that every OSTERA document has to use, such as the Notice section. The Secretariat's tools and the Working Groups' tools compare each PDF with it.

* `common/` is for every document. `standards-track/` and `informational-track/` are for that kind of document.
* The name of each file is the heading of its section, so `notice.md` is the text of the Notice section.
* Text between `[ ` and ` ]` is filled in by each document, such as the year.

The LaTeX templates have their own copy, in `latex/<track>/template-text/official-text.tex`. The name of the file is the name of its command, so `annex-note.md` is `\OTTAnnexNote`. When you change the official text, change both, and then run:

```
make check
```

It lists every word that is different, and every text that is missing. GitHub runs the same check on each pull request, and on each push to `main`. Bold, italics, and line breaks make no difference.

## Contributing

Issues and pull requests are welcome. Please open an issue to discuss significant changes before submitting a PR.


## Contact

For questions about OSTERA visit [OSTERA.org](https://ostera.org/).


Copyright © 2026 OSTERA. All rights reserved.
