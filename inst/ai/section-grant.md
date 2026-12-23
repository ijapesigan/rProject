
## Grant

A grant application. These rules win over the rest of this file, `manuscript.md` included.

- **The user writes the aims and the research strategy.** Do not draft, rewrite, or extend them, and do not propose
  text for them, unless the user's message asks for that passage. Comment on the user's drafts: gaps, logic,
  consistency between the attachments, claims without a reference, arithmetic.
- Agents may fill in administrative parts (equipment, facilities, budget arithmetic, the checklist) from facts the user gives.
  Never invent a fact, a preliminary result, a letter, or a commitment of a person or an institution.
- Add a row to `.setup/grant/ai-use.md` for each use, on the day.
- Private: no public repository, and `make auto` refuses to run. Do not name the topic, the aims, or the collaborators
  in another project's files.
- `.setup/grant/forms/` holds certified and signed files as received: never change, flatten, or rename their content.
- `.setup/grant/grant.dcf`: dates (YYYY-MM-DD) and the budget. `.setup/grant/limits.tsv`: the limits; when the funding
  opportunity differs, change the row and its source. `.setup/grant/optional/`: attachments that only some applications
  need; move one to `.setup/latex/` to use it.
- `make latex` compiles the attachments, with one numbered reference list for all (`GrantRefs()`).
  `make grantcheck` (`GrantCheck()`) checks the PDFs, the days left, and the budget; look at the page before acting on a warning.
- Power simulations and preliminary data belong in a `man*` project, which the grant names.
- Submit or send nothing: the user and the grants office do.
