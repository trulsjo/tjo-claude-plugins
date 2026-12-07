# Coding standards

Rules a code review applies to a change.

- **Claims about other tools.** A statement about what another tool does (a reviewer, a CLI, a
  library), in a README, a skill, a manifest or a spec, names the check or measurement behind it with
  its date and version, or says that it is untested. A link to the tool's own documentation counts
  for what the documentation states.
- **Figures.** A figure in a commit body, README or test name (a timing, a count, a size) gives the
  command that produced it; a timing gives more than one run.
- **Checks of written formats.** A new or changed check of a format a skill or script of this
  repository writes accepts the layouts it writes and refuses everything else, naming the line, or
  the part that is missing; a check that only warns is outside this rule. A grammar case (of
  Markdown, YAML) belongs where the check needs it to recognise a layout the writer writes; one
  that tells apart layouts it never writes (tab columns, indented code, nesting order) is a
  finding, and its fix refuses those lines instead.
