# Coding standards

Rules a code review applies to a change.

- **Claims about other tools.** A statement about what another tool does (a reviewer, a CLI, a
  library), in a README, a skill, a manifest or a spec, names the check or measurement behind it with
  its date and version, or says that it is untested. A link to the tool's own documentation counts
  for what the documentation states.
- **Figures.** A figure a run produced (a timing, a size, a count of results), in new or changed
  text of a commit body, PR body, README or test name, gives the command that produced it and the
  commit it ran at; a timing gives each result of more than one run of the same command. A figure
  read from a document (a count of a review's findings) names the document.
- **Checks of written formats.** A new or changed check of a format a skill or script of this
  repository writes accepts the layouts it writes and refuses everything else, naming the line, or
  the part that is missing; a check that only warns is outside this rule. A grammar case (of
  Markdown, YAML) belongs where the check needs it to recognise a layout the writer writes; one
  that tells apart layouts it never writes (tab columns, indented code, nesting order) is a
  finding, and its fix refuses those lines instead.
- **Evidence for the pre-commit checks.** A claim, in a commit body or PR body, about what a change
  does to what the checks in `.githooks/` refuse, warn of or pass is shown by a test in
  `.githooks/test/`, which `npm test` and CI run, and the body cites the test and its runs: red with
  the change reverted, green with it. A test asserts how the present tree behaves: a claim that a
  change leaves behaviour as it was is a test committed before the change, green on both sides of
  it, and red under a breakage the body names. What a development tool makes of the checks' source
  (a lint count, a formatter's output) is a figure, under "Figures". A script outside the repository
  counts as evidence only where its run needs another revision's files, and the body gives its
  whole text, its command, the commit it ran at and how to get each input it reads.
