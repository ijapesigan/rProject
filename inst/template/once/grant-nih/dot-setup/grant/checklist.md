# Checklist (NIH R21)

Read the funding opportunity first: its text comes before the application guide and this list.
`make grantcheck` checks the PDFs. Owner and state are yours to fill in.

## Before writing

- [ ] The opportunity number, the institute, and whether it takes R21s (`grant.dcf`)
- [ ] An email or call with the program officer
- [ ] The internal deadline of the grants office (`Due-Internal`)
- [ ] At most six applications per PD/PI in a calendar year (NOT-OD-25-132)

## Attachments

| Attachment | File | Owner | State |
|---|---|---|---|
| Project summary | `project-summary` | | |
| Project narrative | `project-narrative` | | |
| Specific aims | `specific-aims` | | |
| Research strategy | `research-strategy` | | |
| Bibliography | `bibliography` | | |
| Facilities | `facilities` | | |
| Equipment | `equipment` | | |
| Data management and sharing plan, if the research generates data | `optional/` | | |
| Budget justification | `optional/` | | |
| Human subjects, multiple PD/PIs, consortium, cover letter, introduction, if they apply | `optional/` | | |
| Letters of support, in one PDF | `forms/` | | |

To use a file of `.setup/grant/optional/`, move it to `.setup/latex/`.

## Each senior or key person

- [ ] An ORCID iD linked to the eRA Commons account
- [ ] Biographical sketch from SciENcv, certified by the person, the PDF not altered or flattened (`forms/`)
- [ ] Research security training in the 12 months before submission, certified in the biosketch (NOT-OD-26-017)

## Before submission

- [ ] `make latex`, then `make grantcheck` without errors; each warning looked at on the page
- [ ] `ai-use.md` is complete
- [ ] The submitted package is in `submitted/`
