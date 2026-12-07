// Commits in a throwaway repository with this hook turned on, and checks what it refuses.
const test = require("node:test");
const assert = require("node:assert");
const { spawnSync } = require("child_process");
const fs = require("fs");
const os = require("os");
const path = require("path");

const hooks = path.join(__dirname, "..");
const skillText = "---\nname: audit\n---\n\n# audit\n\nAudit the comments.\n";
const recorded = (body) =>
  JSON.stringify({
    type: "user",
    message: {
      role: "user",
      content: [
        {
          type: "text",
          text: `Base directory for this skill: \${CLAUDE_PLUGIN_ROOT}/skills/audit\n\n${body}`,
        },
      ],
    },
  }) + "\n";
const base = {
  "plugins/comment-hygiene/README.md": "# x\n\n| Case | Checks |\n|---|---|\n| `audit-one` | y |\n",
  "plugins/comment-hygiene/evals/audit-one/case.yaml": "name: audit-one\n",
  "plugins/comment-hygiene/evals/audit-one/history.jsonl": recorded(
    "# audit\n\nAudit the comments.",
  ),
  "plugins/comment-hygiene/evals/fixtures/src/a.ts": "const d = 1;\n",
  "plugins/comment-hygiene/skills/audit/SKILL.md": skillText,
  "plugins/comment-hygiene/rubric.md": "# Rubric\n",
  "docs/agents/comment-standards.md": "<!-- stamp -->\n\n# Rubric\n\n## Local rules\n",
  "scripts/run.sh": "echo ok\n",
};

// A fresh repository holding `base`, committed without the hook, then with the hook turned on.
function freshRepo() {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "precommit-"));
  const git = (...args) => spawnSync("git", args, { cwd: dir, encoding: "utf8" });
  git("init", "-q");
  for (const [k, v] of [
    ["user.name", "t"],
    ["user.email", "t@t"],
    ["commit.gpgsign", "false"],
  ])
    git("config", k, v);
  fs.cpSync(hooks, path.join(dir, ".githooks"), { recursive: true });
  write(dir, base);
  git("add", "-A");
  git("commit", "-q", "--no-verify", "-m", "base");
  git("config", "core.hooksPath", ".githooks");
  return { dir, git };
}

function write(dir, files) {
  for (const [p, text] of Object.entries(files)) {
    fs.mkdirSync(path.dirname(path.join(dir, p)), { recursive: true });
    fs.writeFileSync(path.join(dir, p), text);
  }
}

// Stages `files` and commits; returns git's exit status and the hook's output.
function commit(files, env = process.env) {
  const { dir, git } = freshRepo();
  write(dir, files);
  git("add", "-A");
  const r = spawnSync("git", ["commit", "-q", "-m", "change"], { cwd: dir, encoding: "utf8", env });
  fs.rmSync(dir, { recursive: true, force: true });
  return { status: r.status, output: r.stdout + r.stderr };
}

test("a history holding a home path is refused, naming the file and line", () => {
  const r = commit({
    "plugins/comment-hygiene/evals/audit-one/history.jsonl":
      recorded("# audit\n\nAudit the comments.") + '{"cwd":"/home/someone"}\n',
  });
  assert.strictEqual(r.status, 1, r.output);
  assert.match(r.output, /audit-one\/history\.jsonl:2: holds a home folder/);
});

test("a saved report whose patch removes a line no fixture holds is refused", () => {
  const r = commit({
    "plugins/comment-hygiene/evals/audit-one/scratch/r.md":
      "```diff\n-const d = 2;\n+const e = 1;\n```\n",
  });
  assert.strictEqual(r.status, 1, r.output);
  assert.match(r.output, /scratch\/r\.md:2: the patch removes a line no fixture holds/);
});

test("the staged copy of a shell script is checked, not the working tree's", () => {
  const { dir, git } = freshRepo();
  write(dir, { "scripts/run.sh": "if true; then\n" });
  git("add", "-A");
  write(dir, { "scripts/run.sh": "echo fine\n" });
  const r = spawnSync("git", ["commit", "-q", "-m", "x"], { cwd: dir, encoding: "utf8" });
  assert.strictEqual(r.status, 1, r.stdout + r.stderr);
  assert.match(r.stderr, /scripts\/run\.sh: line \d+: syntax error/);
  git("add", "-A");
  write(dir, { "scripts/run.sh": "if true; then\n" });
  assert.strictEqual(git("commit", "-q", "-m", "y").status, 0);
  fs.rmSync(dir, { recursive: true, force: true });
});

test("a submodule entry sorting before a staged script does not hide the script from its check", () => {
  const { dir, git } = freshRepo();
  // An object ID the clone lacks, as long as the repository's hash makes them (SHA-1 or SHA-256).
  const absent = "1".repeat(git("rev-parse", "HEAD").stdout.trim().length);
  const added = git("update-index", "--add", "--cacheinfo", `160000,${absent},a-sub`);
  assert.strictEqual(added.status, 0, added.stderr);
  write(dir, { "scripts/run.sh": "if true; then\n" });
  git("add", "scripts/run.sh");
  const r = spawnSync("git", ["commit", "-q", "-m", "x"], { cwd: dir, encoding: "utf8" });
  fs.rmSync(dir, { recursive: true, force: true });
  assert.strictEqual(r.status, 1, r.stdout + r.stderr);
  assert.match(r.stderr, /scripts\/run\.sh: line \d+: syntax error/);
});

test("a new eval case with no row in the case table is refused", () => {
  const r = commit({ "plugins/comment-hygiene/evals/audit-two/case.yaml": "name: audit-two\n" });
  assert.strictEqual(r.status, 1, r.output);
  assert.match(r.output, /no row for eval case audit-two/);
});

test("a rubric change is refused alone and passes with the re-adopted doc", () => {
  const rubric = { "plugins/comment-hygiene/rubric.md": "# Rubric\n\nNew rule.\n" };
  const alone = commit(rubric);
  assert.strictEqual(alone.status, 1, alone.output);
  assert.match(alone.output, /Bump "version" in .*plugin\.json, re-run adopt-comment-standard/);
  const both = commit({
    ...rubric,
    "docs/agents/comment-standards.md":
      "<!-- stamp -->\n\n# Rubric\n\nNew rule.\n\n## Local rules\n",
  });
  assert.strictEqual(both.status, 0, both.output);
});

test("a skill change that leaves a recording stale commits with a warning", () => {
  const r = commit({
    "plugins/comment-hygiene/skills/audit/SKILL.md": skillText.replace("Audit", "Check"),
  });
  assert.strictEqual(r.status, 0, r.output);
  assert.match(
    r.output,
    /warning: .*audit-one\/history\.jsonl: recorded with an older audit skill/,
  );
});

test("without claude on PATH a manifest commit passes with one skip line", () => {
  const hasClaude = (d) =>
    ["claude", "claude.exe", "claude.cmd"].some((n) => fs.existsSync(path.join(d, n)));
  const PATH = process.env.PATH.split(path.delimiter)
    .filter((d) => !hasClaude(d))
    .join(path.delimiter);
  const r = commit(
    { "plugins/comment-hygiene/.claude-plugin/plugin.json": '{"name":"comment-hygiene"}\n' },
    { ...process.env, PATH },
  );
  assert.strictEqual(r.status, 0, r.output);
  assert.strictEqual(r.output.trim(), "warning: claude is not on PATH; plugin validation skipped");
});

test(
  "on Windows, a claude installed as claude.cmd validates",
  { skip: process.platform !== "win32" && "Windows only" },
  () => {
    const bin = fs.mkdtempSync(path.join(os.tmpdir(), "claude-cmd-"));
    fs.writeFileSync(path.join(bin, "claude.cmd"), "@echo claude.cmd ran: %*\r\n@exit /b 1\r\n");
    const hasClaude = (d) =>
      ["claude", "claude.exe", "claude.cmd"].some((n) => fs.existsSync(path.join(d, n)));
    const PATH = [bin, ...process.env.PATH.split(path.delimiter).filter((d) => !hasClaude(d))].join(
      path.delimiter,
    );
    const r = commit(
      { "plugins/comment-hygiene/.claude-plugin/plugin.json": '{"name":"comment-hygiene"}\n' },
      { ...process.env, PATH },
    );
    fs.rmSync(bin, { recursive: true, force: true });
    assert.strictEqual(r.status, 1, r.output);
    assert.match(
      r.output,
      /claude plugin validate plugins\/comment-hygiene failed:\s+claude\.cmd ran: "plugin" "validate" "plugins\/comment-hygiene"/,
    );
  },
);

// These run the real `claude plugin validate`, and are skipped where claude does not start.
const noClaude = spawnSync("claude", ["--version"]).error ? "claude does not start here" : false;
const manifest = "plugins/comment-hygiene/.claude-plugin/plugin.json";

test("a broken plugin manifest is refused with validate's output", { skip: noClaude }, () => {
  const r = commit({ [manifest]: '{"nam":"gone"' });
  assert.strictEqual(r.status, 1, r.output);
  assert.match(
    r.output,
    /claude plugin validate plugins\/comment-hygiene failed:[\s\S]*Invalid JSON syntax/,
  );
});

test(
  "validation reads the working tree: a valid staged manifest with a broken working copy is refused",
  { skip: noClaude },
  () => {
    const { dir, git } = freshRepo();
    write(dir, { [manifest]: '{"name":"comment-hygiene","version":"1.0.0"}\n' });
    git("add", "-A");
    const valid = spawnSync("git", ["commit", "-q", "-m", "valid"], { cwd: dir, encoding: "utf8" });
    write(dir, { [manifest]: '{"name":"comment-hygiene","version":"1.0.1"}\n' });
    git("add", "-A");
    write(dir, { [manifest]: '{"nam":"gone"' });
    const r = spawnSync("git", ["commit", "-q", "-m", "x"], { cwd: dir, encoding: "utf8" });
    fs.rmSync(dir, { recursive: true, force: true });
    assert.strictEqual(valid.status, 0, valid.stdout + valid.stderr);
    assert.strictEqual(r.status, 1, r.stdout + r.stderr);
    assert.match(r.stderr, /Invalid JSON syntax/);
  },
);

test("--all finds a committed problem that nothing staged touches", () => {
  const { dir, git } = freshRepo();
  write(dir, { "scripts/run.sh": "if true; then\n" });
  git("add", "-A");
  git("commit", "-q", "--no-verify", "-m", "broken");
  const checks = path.join(dir, ".githooks", "checks.js");
  const plain = spawnSync("node", [checks], { cwd: dir, encoding: "utf8" });
  const all = spawnSync("node", [checks, "--all"], { cwd: dir, encoding: "utf8" });
  fs.rmSync(dir, { recursive: true, force: true });
  assert.strictEqual(plain.status, 0, plain.stderr);
  assert.strictEqual(all.status, 1, all.stderr);
  assert.match(all.stderr, /scripts\/run\.sh: line \d+: syntax error/);
});

test("a commit touching nothing the checks read passes", () => {
  const r = commit({ "notes.txt": "hello\n" });
  assert.strictEqual(r.status, 0, r.output);
  assert.strictEqual(r.output.trim(), "");
});
