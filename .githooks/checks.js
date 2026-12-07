// The repo's pre-commit checks. checkCommit(repo) returns { errors, warnings }: an error refuses
// the commit, a warning is printed and lets it through. Each check runs only when the commit
// stages a path it reads, and reads the staged content, except plugin validation: `claude
// plugin validate` reads the working tree.
//
// repo: { staged: paths the commit adds, changes or deletes; paths: every path in the index;
//         read(path): the staged content, or undefined; run(cmd, args, input): a started
//         program's { status, stdout, stderr }, or { error } when it cannot start }

const RECORDING = /^plugins\/[^/]+\/evals\/[^/]+\/(history\.jsonl|scratch\/.+)$/;

// What of the recording machine or account a recording must not hold. The recorder
// (record-history.sh) rewrites the run's cwd to /tmp/comments-eval and its home to ~.
// A path starts a word, follows a JSON-escaped newline or tab, or follows a flag such as -I.
const PATH_START = String.raw`(?:^|[^\w~$}]|\\[nrt]|(?:^|[\s"'=])-[A-Za-z])`;
const LEAKS = [
  [new RegExp(PATH_START + String.raw`\/(home|Users)\/[^/\s"\\]+`), "a home folder"],
  [
    // Windows ignores case in its own and WSL's forms. Git Bash's /<drive>/Users/ takes its
    // capital, or on drive c a lowercase users with a folder under the user's, so that a route such
    // as /v/users/42 is no user folder.
    new RegExp(
      String.raw`\/mnt\/[A-Za-z]\/[Uu][Ss][Ee][Rr][Ss]\/|` +
        PATH_START +
        String.raw`\/(?:[A-Za-z]\/Users\/|[Cc]\/users\/[^/\s"\\]+\/[^/\s"\\])|[A-Za-z]:(\\\\|\\|\/)[Uu][Ss][Ee][Rr][Ss](\\\\|\\|\/)`,
    ),
    "a user folder",
  ],
  [/\/tmp\/(?!comments-eval(?![\w.-]))[\w.-]+/, "a /tmp/ name other than /tmp/comments-eval"],
  [/claude-\d+\//, "a claude-<uid> task folder"],
  [/"signature"\s*:|"type"\s*:\s*"(redacted_)?thinking"/, "a thinking block or its signature"],
  [/\b(req|msg)_[A-Za-z0-9]{12,}|"(requestId|promptId)"\s*:/, "a request or message ID"],
  [/"(accountUuid|organizationUuid|emailAddress|oauthAccount|userID)"\s*:/, "an account detail"],
  // example.com and its kin are reserved for examples (RFC 2606), so fixtures use them.
  [
    /[\w.+-]+@(?!(?:[\w-]+\.)*example\.(?:com|org|net)(?![\w-]|\.[\w-]))[a-z0-9-]+(?:\.[a-z0-9-]+)*\.(?:com|org|net|io|dev|ai|app|me|no|se|dk|fi|de|uk|eu|edu|gov)\b/i,
    "an email address",
  ],
];

const pluginOf = (path) => path.split("/")[1];

function leakErrors(file, text) {
  const errors = [];
  text.split("\n").forEach((line, i) => {
    for (const [pattern, what] of LEAKS) {
      const m = line.match(pattern);
      if (m) errors.push(`${file}:${i + 1}: holds ${what}: ${m[0].trim()}`);
    }
  });
  return errors;
}

const FENCE_LAYOUT =
  "a saved report opens each fence at the line's start, or indented with spaces to its list item's text, " +
  "keeps every line of it at that indent, closes it there, and puts no fence inside another or in a blockquote";

// A list item's marker and the spaces after it: the item's text starts where the match ends.
const LIST_MARKER = /^ *(?:[-*+]|\d{1,9}[.)]) +(?=\S)/;
// A line of three or more -, * or _ is a thematic break, never a list item (GFM).
const THEMATIC_BREAK = /^ {0,3}([-*_])(?:[ \t]*\1){2,}[ \t]*$/;
const FENCE_LINE = /^(`{3,}|~{3,})(.*)$/;
// A list item's marker, followed by a space or tab.
const QUOTE_LIST_MARKER = /^([-*+]|\d{1,9}[.)])(?=[ \t])/;

// A fence opened in a blockquote, after quote marks and list items' markers in any order, as a
// FENCE_LINE match, or null. Each prefix is read once, never retried, so a deep one stays fast.
// Five or more columns after a quote mark or a list marker start indented code, which holds no
// fence (GFM): a quote mark's optional space and a list marker's own space, then four more. So do
// four or more columns of leading indent past itemText, the innermost open list item's text.
function quotedFence(line, itemText) {
  let pos = 0;
  let col = 0;
  let quoted = false;
  // Steps past spaces and tabs, a tab reaching the next multiple of four columns; returns the
  // columns passed.
  const skipBlanks = () => {
    const from = col;
    for (; line[pos] === " " || line[pos] === "\t"; pos++) col = line[pos] === "\t" ? col + 4 - (col % 4) : col + 1;
    return col - from;
  };
  if (skipBlanks() - itemText >= 4) return null;
  for (;;) {
    const marker = line[pos] === ">" ? ">" : (line.slice(pos).match(QUOTE_LIST_MARKER) || [])[1];
    if (!marker) return quoted ? line.slice(pos).match(FENCE_LINE) : null;
    if (marker === ">") quoted = true;
    pos += marker.length;
    col += marker.length;
    if (skipBlanks() >= 5) return null;
  }
}

// A saved report's patches are replayed against the eval fixtures, so each line a patch removes
// or keeps must be a line of one of its plugin's fixtures. A `--- ` line is a file header only
// when a `+++ ` line follows it. Fences are read in the plain layouts the audit skill writes alone
// (FENCE_LAYOUT); a report laid out otherwise is refused at its first such line, unread.
function patchErrors(file, text, fixtureLines) {
  const errors = [];
  const lines = text.split("\n");
  const layoutError = (i, what) => [`${file}:${i + 1}: ${what}; ${FENCE_LAYOUT}`];
  // The columns the open list items' text starts at, outermost first: a non-blank line closes each
  // item whose text starts right of the line's indent.
  const items = [];
  const closeItems = (indent) => {
    while (items.length && items[items.length - 1] > indent) items.pop();
  };
  // The open fence: the line it opened on, its indent, the run of ` or ~ that opened it, and
  // whether it is a diff.
  let fence = null;
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    if (fence === null) {
      const lead = line.match(/^[ \t]*/)[0];
      const open = line.slice(lead.length).match(FENCE_LINE);
      if (line.trim()) closeItems(lead.length);
      const quoted = quotedFence(line, items.length ? items[items.length - 1] : 0);
      if (quoted && !(quoted[1][0] === "`" && quoted[2].includes("`"))) return layoutError(i, "a fence in a blockquote");
      if (line.trim() && !open) {
        const marker = !THEMATIC_BREAK.test(line) && line.match(LIST_MARKER);
        if (marker) items.push(marker[0].length);
        continue;
      }
      if (!open) continue;
      const itemText = items.length ? items[items.length - 1] : 0;
      if (lead.length > 0 && (lead.includes("\t") || lead.length !== itemText)) return layoutError(i, "a fence at another indent");
      if (open[1][0] === "`" && open[2].includes("`")) continue;
      fence = { line: i, indent: lead.length, marks: open[1], diff: open[2].trim() === "diff" };
      continue;
    }
    if (line.trim() && line.slice(0, fence.indent) !== " ".repeat(fence.indent)) {
      return layoutError(i, "a line indented less than its fence");
    }
    const body = line.slice(fence.indent);
    const marks = body.trimStart().match(FENCE_LINE);
    if (marks) {
      const closes = body === body.trimStart() && marks[1][0] === fence.marks[0] && marks[1].length >= fence.marks.length && !marks[2].trim();
      if (!closes) return layoutError(i, "a fence inside another fence, or a closing line at another indent");
      fence = null;
      continue;
    }
    if (!fence.diff) continue;
    // The +++ line of a header pair keeps the fence's indent too; one short of it is read as any line.
    const nextLine = lines[i + 1] || "";
    const next = nextLine.slice(0, fence.indent) === " ".repeat(fence.indent) ? nextLine.slice(fence.indent) : "";
    if (body.startsWith("--- ") && next.startsWith("+++ ")) {
      i++;
      continue;
    }
    if (!/^[- ]/.test(body) || !body.slice(1).trim()) continue;
    if (!fixtureLines.has(body.slice(1).trimEnd())) {
      const kind = body[0] === "-" ? "removes" : "keeps";
      errors.push(`${file}:${i + 1}: the patch ${kind} a line no fixture holds: ${body.slice(1).trim()}`);
    }
  }
  if (fence !== null) return layoutError(fence.line, "a fence that never closes");
  return errors;
}

function fixtureLines(repo, plugin) {
  const prefix = `plugins/${plugin}/evals/fixtures/`;
  const lines = new Set();
  for (const p of repo.paths.filter((q) => q.startsWith(prefix))) {
    for (const l of (repo.read(p) || "").split("\n")) lines.add(l.trimEnd());
  }
  return lines;
}

const isReport = (p) => RECORDING.test(p) && p.endsWith(".md") && p.includes("/scratch/");

// A staged recording is read for leaks, and a saved report for its patch lines. A staged fixture
// rechecks the patch lines of every saved report of its plugin.
function recordingErrors(repo) {
  const errors = [];
  const fixtures = new Map();
  const patchCheck = (file, text) => {
    const plugin = pluginOf(file);
    if (!fixtures.has(plugin)) fixtures.set(plugin, fixtureLines(repo, plugin));
    errors.push(...patchErrors(file, text, fixtures.get(plugin)));
  };
  for (const file of repo.staged.filter((p) => RECORDING.test(p))) {
    const text = repo.read(file);
    if (text === undefined) continue;
    errors.push(...leakErrors(file, text));
    if (isReport(file)) patchCheck(file, text);
  }
  const fixturePlugins = new Set(repo.staged.filter((p) => /^plugins\/[^/]+\/evals\/fixtures\//.test(p)).map(pluginOf));
  if (fixturePlugins.size) {
    for (const file of repo.paths.filter((p) => isReport(p) && fixturePlugins.has(pluginOf(p)) && !repo.staged.includes(p))) {
      patchCheck(file, repo.read(file) || "");
    }
  }
  return errors;
}

// The names in the first column of a README's eval case table: the table whose header is
// `| Case | Checks |`. Returns null when the README has no such table.
function caseTableNames(readme) {
  const lines = readme.split("\n");
  const start = lines.findIndex((l) => /^\|\s*Case\s*\|\s*Checks\s*\|/.test(l));
  if (start < 0) return null;
  const names = [];
  for (const l of lines.slice(start + 2)) {
    if (!l.startsWith("|")) break;
    const m = l.match(/^\|\s*`([^`]+)`/);
    if (m) names.push(m[1]);
  }
  return names;
}

// Every eval case (a folder holding case.yaml) has a row in its plugin's README case table, and
// every row names a case; a row ending in * stands for each case it starts.
function caseTableErrors(repo) {
  const plugins = new Set(
    repo.staged.filter((p) => /^plugins\/[^/]+\/(README\.md|evals\/[^/]+\/case\.yaml)$/.test(p)).map(pluginOf),
  );
  const errors = [];
  for (const plugin of plugins) {
    const readmePath = `plugins/${plugin}/README.md`;
    const caseRe = new RegExp(`^plugins/${plugin}/evals/([^/]+)/case\\.yaml$`);
    const cases = repo.paths.map((p) => (p.match(caseRe) || [])[1]).filter(Boolean);
    const names = caseTableNames(repo.read(readmePath) || "");
    if (!names) {
      if (cases.length) errors.push(`${readmePath}: no | Case | Checks | table, though the plugin has eval cases: ${cases.join(", ")}`);
      continue;
    }
    const covers = (row, c) => (row.endsWith("*") ? c.startsWith(row.slice(0, -1)) : c === row);
    for (const c of cases) {
      if (!names.some((n) => covers(n, c))) errors.push(`${readmePath}: the case table has no row for eval case ${c}`);
    }
    for (const n of names) {
      if (!cases.some((c) => covers(n, c))) errors.push(`${readmePath}: the case table names ${n}, which is no eval case`);
    }
  }
  return errors;
}

const RUBRIC = "plugins/comment-hygiene/rubric.md";
const ADOPTED = "docs/agents/comment-standards.md";

// This repo's adopted comment standard holds the plugin's rubric verbatim, after adopt's version
// stamp line and a blank line, and before a blank line and its `## Local rules` section.
function rubricErrors(repo) {
  if (!repo.staged.includes(RUBRIC) && !repo.staged.includes(ADOPTED)) return [];
  const rubric = repo.read(RUBRIC);
  const doc = repo.read(ADOPTED);
  if (rubric === undefined && doc === undefined) return [];
  if (rubric === undefined || doc === undefined) {
    const [gone, left] = rubric === undefined ? [RUBRIC, ADOPTED] : [ADOPTED, RUBRIC];
    return [`${gone} is deleted, but ${left} is still there: delete both or neither.`];
  }
  if (!/^## Local rules$/m.test(doc)) {
    return [`${ADOPTED} has no "## Local rules" line, under which adopt-comment-standard keeps this repo's own rules.`];
  }
  const body = doc.replace(/^<!--.*-->\n\n/, "").split(/^## Local rules$/m)[0];
  if (body === rubric + "\n") return [];
  return [
    `${ADOPTED} no longer holds ${RUBRIC} verbatim.\n` +
      '  Bump "version" in plugins/comment-hygiene/.claude-plugin/plugin.json, re-run adopt-comment-standard in this repo,\n' +
      "  and stage the three files together: adopt rewrites the doc only when the plugin's version is newer than its stamp.",
  ];
}

const SKILL_LOAD = /Base directory for this skill: \$\{CLAUDE_PLUGIN_ROOT\}\/skills\/([^\s/]+)\n\n/;

// The skill a recorded turn loads, and the text it embeds from that skill's SKILL.md; null when
// the turn loads none. Skills it only mentions do not count.
function loadedSkill(history) {
  for (const line of history.split("\n").filter((l) => l.trim())) {
    let content;
    try {
      content = JSON.parse(line).message?.content;
    } catch {
      continue;
    }
    const texts = typeof content === "string" ? [content] : (content || []).map((b) => b?.text).filter(Boolean);
    for (const t of texts) {
      const lf = t.replace(/\r/g, "");
      const m = lf.match(SKILL_LOAD);
      if (m) return { skill: m[1], text: lf.slice(m.index + m[0].length) };
    }
  }
  return null;
}

const skillBody = (skillMd) => skillMd.replace(/^---\n[\s\S]*?\n---\n/, "").trim();

// A turn embeds the skill's whole body, followed only by blank lines and the skill's arguments.
const embeds = (text, body) => text.startsWith(body) && /^\s*(ARGUMENTS: [\s\S]*)?$/.test(text.slice(body.length));

// A recording replays its turn with the skill text it was recorded with. Re-recording costs a
// paid run in WSL2, so a stale one warns rather than holding back a skill fix.
function staleWarnings(repo) {
  const skillPlugins = new Set(repo.staged.filter((p) => /^plugins\/[^/]+\/skills\/[^/]+\/SKILL\.md$/.test(p)).map(pluginOf));
  const historyRe = /^plugins\/[^/]+\/evals\/([^/]+)\/history\.jsonl$/;
  if (!skillPlugins.size && !repo.staged.some((p) => historyRe.test(p))) return [];
  const warnings = [];
  for (const h of repo.paths) {
    const m = h.match(historyRe);
    if (!m || !(skillPlugins.has(pluginOf(h)) || repo.staged.includes(h))) continue;
    const loaded = loadedSkill(repo.read(h) || "");
    if (!loaded) continue;
    const skillMd = repo.read(`plugins/${pluginOf(h)}/skills/${loaded.skill}/SKILL.md`);
    if (skillMd === undefined) {
      warnings.push(`${h}: recorded with the ${loaded.skill} skill, which is gone; re-record or remove ${m[1]}`);
      continue;
    }
    if (embeds(loaded.text, skillBody(skillMd))) continue;
    warnings.push(`${h}: recorded with an older ${loaded.skill} skill; re-record ${m[1]} before a paid run`);
  }
  return warnings;
}

const MARKETPLACE = ".claude-plugin/marketplace.json";

// Validates the marketplace when its manifest is staged, and a plugin when its manifest or a
// SKILL.md is: each target takes 1.5 to 2 s. A plugin the commit removes, leaving nothing of its
// folder in the index, is checked through the marketplace, and refused while it still lists it.
function validation(repo) {
  const targets = new Set();
  const removed = new Set();
  for (const p of repo.staged) {
    if (p.startsWith(".claude-plugin/")) targets.add(".");
    const m = p.match(/^(plugins\/[^/]+)\/(\.claude-plugin\/|(.+\/)?SKILL\.md$)/);
    if (!m) continue;
    if (repo.paths.some((q) => q.startsWith(`${m[1]}/`))) targets.add(m[1]);
    else (targets.add("."), removed.add(m[1]));
  }
  const errors = [];
  // `claude plugin validate .` passes a marketplace listing a local plugin folder that is gone.
  if (removed.size) {
    // A read that fails throws, refusing the commit; a manifest that is not JSON is left to validate.
    const text = repo.read(MARKETPLACE) || "{}";
    let listed = [];
    try {
      listed = JSON.parse(text).plugins || [];
    } catch {}
    for (const { source } of listed) {
      const folder = typeof source === "string" && source.replace(/^\.\//, "").replace(/\/$/, "");
      if (removed.has(folder)) errors.push(`${MARKETPLACE} still lists ${folder}, which this commit removes`);
    }
  }
  for (const target of targets) {
    const r = repo.run("claude", ["plugin", "validate", target]);
    if (r.error) {
      const why = r.error.code === "ENOENT" ? "claude is not on PATH" : `claude did not start (${r.error.message})`;
      return { errors, warnings: [`${why}; plugin validation skipped`] };
    }
    if (r.status !== 0) errors.push(`claude plugin validate ${target} failed:\n${(r.stdout + r.stderr).trim()}`);
  }
  return { errors, warnings: [] };
}

function shellErrors(repo) {
  const errors = [];
  for (const file of repo.staged.filter((p) => p.endsWith(".sh"))) {
    const text = repo.read(file);
    if (text === undefined) continue;
    const r = repo.run("bash", ["-n"], text);
    if (r.error) errors.push(`${file}: could not start bash for its syntax check: ${r.error.message}`);
    else if (r.status !== 0) errors.push(`${file}: ${r.stderr.trim().replace(/^(?:\S*[/\\])?bash(?:\.exe)?: /gm, "")}`);
  }
  return errors;
}

function checkCommit(repo) {
  // Every check reads text with line endings normalised to \n, but bash -n, which reads a script
  // as staged: bash on Linux refuses a script with Windows line endings.
  const lf = Object.create(repo, {
    read: { value: (p) => repo.read(p)?.replace(/\r\n?/g, "\n") },
  });
  const validated = validation(lf);
  return {
    errors: [...recordingErrors(lf), ...caseTableErrors(lf), ...rubricErrors(lf), ...validated.errors, ...shellErrors(repo)],
    warnings: [...staleWarnings(lf), ...validated.warnings],
  };
}

module.exports = { checkCommit };

// The index as checkCommit reads it. The index is listed only when a check asks for it, and
// every blob is read by one `git cat-file --batch` on the first read: each program started
// costs up to a second on Windows.
function indexRepo(all) {
  const { spawnSync } = require("child_process");
  const fs = require("fs");
  const path = require("path");
  const run = (cmd, args, input) => {
    let r = spawnSync(cmd, args, { input, maxBuffer: 1 << 30 });
    // On Windows an npm install puts a program on PATH as <name>.cmd, which only cmd.exe starts.
    if (r.error?.code === "ENOENT" && process.platform === "win32") {
      const script = (process.env.PATH || "")
        .split(path.delimiter)
        .map((d) => path.join(d, `${cmd}.cmd`))
        .find((f) => fs.existsSync(f));
      if (script) {
        const line = `"${[script, ...args].map((a) => `"${a}"`).join(" ")}"`;
        r = spawnSync(process.env.ComSpec || "cmd.exe", ["/d", "/s", "/c", line], {
          input,
          maxBuffer: 1 << 30,
          windowsVerbatimArguments: true,
        });
      }
    }
    if (r.error) return { error: r.error };
    return { status: r.status, stdout: r.stdout, stderr: r.stderr.toString() };
  };
  const git = (...args) => {
    const r = run("git", args);
    if (r.error || r.status !== 0) throw new Error(`git ${args.join(" ")}: ${r.error || r.stderr}`);
    return r.stdout;
  };
  const list = (buf) => buf.toString().split("\0").filter(Boolean);
  // Each index entry: "<mode> <object> <stage>\t<path>".
  let entries;
  const indexEntries = () =>
    (entries ??= list(git("ls-files", "-s", "-z")).map((e) => {
      const tab = e.indexOf("\t");
      const [mode, oid, stage] = e.slice(0, tab).split(" ");
      return { mode, oid, stage, path: e.slice(tab + 1) };
    }));
  const indexPaths = () => [...new Set(indexEntries().map((e) => e.path))];
  const staged = all ? indexPaths() : list(git("diff", "--cached", "--name-only", "--no-renames", "-z"));
  // Only regular files are read: a submodule or symlink entry has no text of its own.
  let blobs;
  const read = (p) => {
    if (!blobs) {
      blobs = new Map();
      const files = indexEntries().filter((e) => e.stage === "0" && /^100(644|755)$/.test(e.mode));
      const r = run("git", ["cat-file", "--batch"], files.map((e) => `${e.oid}\n`).join(""));
      if (r.error || r.status !== 0) throw new Error(`git cat-file --batch: ${r.error || r.stderr}`);
      let at = 0;
      for (const e of files) {
        const eol = r.stdout.indexOf(10, at);
        const header = r.stdout.slice(at, eol).toString();
        const m = header.match(/^([0-9a-f]+) blob (\d+)$/);
        if (eol < 0 || !m || m[1] !== e.oid) throw new Error(`git cat-file --batch: ${e.path} read as "${header}"`);
        at = eol + 1;
        blobs.set(e.path, r.stdout.slice(at, at + Number(m[2])).toString("utf8"));
        at += Number(m[2]) + 1;
      }
    }
    return blobs.get(p);
  };
  return {
    staged,
    get paths() {
      return indexPaths();
    },
    read,
    run: (cmd, args, input) => {
      const r = run(cmd, args, input);
      return r.error ? r : { ...r, stdout: r.stdout.toString() };
    },
  };
}

if (require.main === module) {
  const all = process.argv.includes("--all");
  let result;
  try {
    result = checkCommit(indexRepo(all));
  } catch (e) {
    console.error(`pre-commit: ${e.message}; commit refused.`);
    process.exit(1);
  }
  const { errors, warnings } = result;
  for (const w of warnings) console.error(`warning: ${w}`);
  for (const e of errors) console.error(e);
  if (errors.length) {
    console.error(`pre-commit: ${errors.length} problem(s); commit refused.`);
    process.exit(1);
  }
}
