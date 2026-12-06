// The repo's pre-commit checks. checkCommit(repo) returns { errors, warnings }: an error refuses
// the commit, a warning is printed and lets it through. Each check runs only when the commit
// stages a path it reads, and reads the staged content, never the working tree.
//
// repo: { staged: paths the commit adds, changes or deletes; paths: every path in the index;
//         read(path): the staged content, or undefined; run(cmd, args, input): a started
//         program's { status, stdout, stderr }, or { error } when it cannot start }

const RECORDING = /^plugins\/[^/]+\/evals\/[^/]+\/(history\.jsonl|scratch\/.+)$/;

// What of the recording machine or account a recording must not hold. The recorder
// (record-history.sh) rewrites the run's cwd to /tmp/comments-eval and its home to ~.
const LEAKS = [
  [/(^|[^\w~$}])\/(home|Users)\/[^/\s"\\]+/, "a home folder"],
  [/\/mnt\/[a-z]\/Users\/|[A-Za-z]:(\\\\|\\|\/)Users(\\\\|\\|\/)/i, "a user folder"],
  [/\/tmp\/(?!comments-eval(?![\w.-]))[\w.-]+/, "a /tmp/ name other than /tmp/comments-eval"],
  [/claude-\d+\//, "a claude-<uid> task folder"],
  [/"signature"\s*:|"type"\s*:\s*"(redacted_)?thinking"/, "a thinking block or its signature"],
  [/\b(req|msg)_[A-Za-z0-9]{12,}|"(requestId|promptId)"\s*:/, "a request or message ID"],
  [/"(accountUuid|organizationUuid|emailAddress|oauthAccount|userID)"\s*:/, "an account detail"],
  // example.com and its kin are reserved for examples (RFC 2606), so fixtures use them.
  [
    /[\w.+-]+@(?!(?:[\w-]+\.)*example\.(?:com|org|net)\b)[a-z0-9-]+(?:\.[a-z0-9-]+)*\.(?:com|org|net|io|dev|ai|app|me|no|se|dk|fi|de|uk|eu|edu|gov)\b/,
    "an email address",
  ],
];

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

// A saved report's patches are replayed against the eval fixtures, so each line a patch removes
// or keeps must be a line of one of its plugin's fixtures.
function patchErrors(file, text, fixtureLines) {
  const errors = [];
  let indent = null;
  text.split("\n").forEach((raw, i) => {
    const line = raw.replace(/\r$/, "");
    if (indent === null) {
      const fence = line.match(/^(\s*)```diff\s*$/);
      if (fence) indent = fence[1];
      return;
    }
    if (/^\s*```\s*$/.test(line)) {
      indent = null;
      return;
    }
    const body = line.startsWith(indent) ? line.slice(indent.length) : line;
    if (!/^[- ]/.test(body) || /^(---|\+\+\+) /.test(body) || !body.slice(1).trim()) return;
    if (!fixtureLines.has(body.slice(1).trimEnd())) {
      const kind = body[0] === "-" ? "removes" : "keeps";
      errors.push(`${file}:${i + 1}: the patch ${kind} a line no fixture holds: ${body.slice(1).trim()}`);
    }
  });
  return errors;
}

function fixtureLines(repo, plugin) {
  const prefix = `plugins/${plugin}/evals/fixtures/`;
  const lines = new Set();
  for (const p of repo.paths.filter((q) => q.startsWith(prefix))) {
    for (const l of (repo.read(p) || "").split("\n")) lines.add(l.replace(/\r$/, "").trimEnd());
  }
  return lines;
}

// The names in the first column of a README's eval case table: the table whose header is
// `| Case | Checks |`. Returns null when the README has no such table.
function caseTableNames(readme) {
  const lines = readme.replace(/\r/g, "").split("\n");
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
function caseTableErrors(repo, plugin) {
  const readmePath = `plugins/${plugin}/README.md`;
  const names = caseTableNames(repo.read(readmePath) || "");
  if (!names) return [];
  const caseRe = new RegExp(`^plugins/${plugin}/evals/([^/]+)/case\\.yaml$`);
  const cases = repo.paths.map((p) => (p.match(caseRe) || [])[1]).filter(Boolean);
  const covers = (row, c) => (row.endsWith("*") ? c.startsWith(row.slice(0, -1)) : c === row);
  const errors = [];
  for (const c of cases) {
    if (!names.some((n) => covers(n, c))) errors.push(`${readmePath}: the case table has no row for eval case ${c}`);
  }
  for (const n of names) {
    if (!cases.some((c) => covers(n, c))) errors.push(`${readmePath}: the case table names ${n}, which is no eval case`);
  }
  return errors;
}

const RUBRIC = "plugins/comment-hygiene/rubric.md";
const ADOPTED = "docs/agents/comment-standards.md";

// This repo's adopted comment standard holds the plugin's rubric verbatim between adopt's
// version stamp (its first line) and its `## Local rules` section.
function rubricErrors(repo) {
  const rubric = repo.read(RUBRIC);
  const doc = repo.read(ADOPTED);
  if (rubric === undefined || doc === undefined) return [];
  const body = doc
    .replace(/\r/g, "")
    .replace(/^<!--.*-->\n/, "")
    .split(/^## Local rules$/m)[0];
  if (body.trim() === rubric.replace(/\r/g, "").trim()) return [];
  return [
    `${ADOPTED} no longer holds ${RUBRIC} verbatim.\n` +
      "  Re-run adopt-comment-standard in this repo and stage both files together.",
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
      const m = t.match(SKILL_LOAD);
      if (m) return { skill: m[1], text: t.slice(m.index + m[0].length).replace(/\r/g, "") };
    }
  }
  return null;
}

const skillBody = (skillMd) => skillMd.replace(/\r/g, "").replace(/^---\n[\s\S]*?\n---\n/, "").trim();

// A recording replays its turn with the skill text it was recorded with. Re-recording costs a
// paid run in WSL2, so a stale one warns rather than holding back a skill fix.
function staleWarnings(repo, histories) {
  const warnings = [];
  for (const h of histories) {
    const loaded = loadedSkill(repo.read(h) || "");
    if (!loaded) continue;
    const plugin = h.split("/")[1];
    const skillMd = repo.read(`plugins/${plugin}/skills/${loaded.skill}/SKILL.md`);
    if (skillMd === undefined || loaded.text.includes(skillBody(skillMd))) continue;
    const caseName = h.split("/")[3];
    warnings.push(`${h}: recorded with an older ${loaded.skill} skill; re-record ${caseName} before a paid run`);
  }
  return warnings;
}

function checkCommit(repo) {
  const errors = [];
  const warnings = [];
  const fixtures = new Map();
  for (const file of repo.staged.filter((p) => RECORDING.test(p))) {
    const text = repo.read(file);
    if (text === undefined) continue;
    errors.push(...leakErrors(file, text));
    if (file.endsWith(".md") && file.includes("/scratch/")) {
      const plugin = file.split("/")[1];
      if (!fixtures.has(plugin)) fixtures.set(plugin, fixtureLines(repo, plugin));
      errors.push(...patchErrors(file, text, fixtures.get(plugin)));
    }
  }
  const tablePlugins = new Set();
  for (const p of repo.staged) {
    const m = p.match(/^plugins\/([^/]+)\/(README\.md|evals\/[^/]+\/case\.yaml)$/);
    if (m) tablePlugins.add(m[1]);
  }
  for (const plugin of tablePlugins) errors.push(...caseTableErrors(repo, plugin));
  if (repo.staged.includes(RUBRIC) || repo.staged.includes(ADOPTED)) errors.push(...rubricErrors(repo));
  const skillPlugins = new Set(
    repo.staged.map((p) => (p.match(/^plugins\/([^/]+)\/skills\/[^/]+\/SKILL\.md$/) || [])[1]).filter(Boolean),
  );
  const histories = repo.paths.filter((p) => {
    const m = p.match(/^plugins\/([^/]+)\/evals\/[^/]+\/history\.jsonl$/);
    return m && (skillPlugins.has(m[1]) || repo.staged.includes(p));
  });
  warnings.push(...staleWarnings(repo, histories));
  // `claude plugin validate` reads the working tree, not the index, and takes about 2 s a target:
  // the marketplace when its manifest is staged, a plugin when its manifest or a SKILL.md is.
  const targets = new Set();
  for (const p of repo.staged) {
    if (p.startsWith(".claude-plugin/")) targets.add(".");
    const m = p.match(/^(plugins\/[^/]+)\/(\.claude-plugin\/|(.+\/)?SKILL\.md$)/);
    if (m) targets.add(m[1]);
  }
  for (const target of targets) {
    const r = repo.run("claude", ["plugin", "validate", target]);
    if (r.error) {
      const why = r.error.code === "ENOENT" ? "claude is not on PATH" : `claude did not start (${r.error.message})`;
      warnings.push(`${why}; plugin validation skipped`);
      break;
    }
    if (r.status !== 0) errors.push(`claude plugin validate ${target} failed:\n${(r.stdout + r.stderr).trim()}`);
  }
  for (const file of repo.staged.filter((p) => p.endsWith(".sh"))) {
    const text = repo.read(file);
    if (text === undefined) continue;
    const r = repo.run("bash", ["-n"], text);
    if (r.error) errors.push(`${file}: could not start bash for its syntax check: ${r.error.message}`);
    else if (r.status !== 0) errors.push(`${file}: ${r.stderr.trim().replace(/^bash: /gm, "")}`);
  }
  return { errors, warnings };
}

module.exports = { checkCommit };

// The index as checkCommit reads it. Every blob is read by one `git cat-file --batch`, on the
// first read: each program started costs up to a second on Windows.
function indexRepo(all) {
  const { spawnSync } = require("child_process");
  const run = (cmd, args, input) => {
    const r = spawnSync(cmd, args, { input, maxBuffer: 1 << 30 });
    if (r.error) return { error: r.error };
    return { status: r.status, stdout: r.stdout, stderr: r.stderr.toString() };
  };
  const git = (...args) => {
    const r = run("git", args);
    if (r.error || r.status !== 0) throw new Error(`git ${args.join(" ")}: ${r.error || r.stderr}`);
    return r.stdout;
  };
  const list = (buf) => buf.toString().split("\0").filter(Boolean);
  const paths = list(git("ls-files", "-z"));
  const staged = all ? paths : list(git("diff", "--cached", "--name-only", "--no-renames", "-z"));
  let blobs;
  const read = (p) => {
    if (!blobs) {
      blobs = new Map();
      const out = run("git", ["cat-file", "--batch"], paths.map((q) => `:${q}\n`).join("")).stdout;
      let at = 0;
      for (const q of paths) {
        const eol = out.indexOf(10, at);
        const header = out.slice(at, eol).toString().split(" ");
        at = eol + 1;
        if (header[1] === "missing") continue;
        const size = Number(header[2]);
        blobs.set(q, out.slice(at, at + size).toString("utf8"));
        at += size + 1;
      }
    }
    return blobs.get(p);
  };
  return {
    staged,
    paths,
    read,
    run: (cmd, args, input) => {
      const r = run(cmd, args, input);
      return r.error ? r : { ...r, stdout: r.stdout.toString() };
    },
  };
}

if (require.main === module) {
  const all = process.argv.includes("--all");
  const { errors, warnings } = checkCommit(indexRepo(all));
  for (const w of warnings) console.error(`warning: ${w}`);
  for (const e of errors) console.error(e);
  if (errors.length) {
    console.error(`pre-commit: ${errors.length} problem(s); commit refused.`);
    process.exit(1);
  }
}
