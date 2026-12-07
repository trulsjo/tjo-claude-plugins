# Coding standards

Rules a code review applies to a change.

- **Claims about other tools.** A statement about what another tool does (a reviewer, a CLI, a
  library), in a README, a skill, a manifest or a spec, names the check or measurement behind it with
  its date and version, or says that it is untested. A link to the tool's own documentation counts
  for what the documentation states.
- **Figures.** A figure in a commit body, README or test name (a timing, a count, a size) gives the
  command that produced it; a timing gives more than one run.
- **Checks of written formats.** A check of a format one of our tools writes accepts the layouts
  that tool writes and refuses everything else, naming the line. It does not re-derive the format's
  full grammar (Markdown, YAML): a fix that adds a grammar case (tab columns, indented code, nesting
  order) is a finding.
