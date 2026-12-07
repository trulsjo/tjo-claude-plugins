// Tests of checkCommit, the checks the pre-commit hook runs, on in-memory repositories.
const test = require("node:test");
const assert = require("node:assert");
const { checkCommit } = require("../checks.js");

// A repository whose index holds `files` (path -> content), with `staged` the paths the commit
// changes (a staged path missing from `files` is a deletion). `run` stands in for programs the
// checks start; by default each succeeds silently and is recorded in `started`.
function repo(files, staged, run) {
  const started = [];
  return {
    started,
    staged,
    paths: Object.keys(files),
    read: (p) => files[p],
    run: (cmd, args, input) => {
      started.push([cmd, ...args].join(" "));
      return run ? run(cmd, args, input) : { status: 0, stdout: "", stderr: "" };
    },
  };
}

const H = "plugins/p/evals/case-a/history.jsonl";

test("a history holding a home folder is refused, naming the file and line", () => {
  const r = repo({ [H]: '{"a":1}\n{"cwd":"/home/someone/x"}\n' }, [H]);
  const { errors } = checkCommit(r);
  assert.strictEqual(errors.length, 1);
  assert.match(errors[0], /plugins\/p\/evals\/case-a\/history\.jsonl:2: .*home/);
});

const R = "plugins/p/evals/case-a/scratch/report.md";
for (const [what, planted] of [
  ["a /tmp/ name", "see /tmp/audit-repo.Ab12Cd/src"],
  ["a task folder", "tasks at /var/claude-1000/proj/"],
  ["a thinking signature", '{"type":"thinking","signature":"abc"}'],
  ["a message ID", "msg_01AbCdEfGhIjKlMnOp"],
  ["a Windows user folder", "C:\\\\Users\\\\someone\\\\x"],
  ["an email address", "mail someone@mailbox.org"],
]) {
  test(`a saved report holding ${what} is refused, naming the line`, () => {
    const { errors } = checkCommit(repo({ [R]: `ok\n${planted}\n` }, [R]));
    assert.strictEqual(errors.length, 1, errors.join("\n"));
    assert.match(errors[0], /scratch\/report\.md:2: /);
  });
}

const F = "plugins/p/evals/fixtures/shop/src/cart.ts";
const fixture = "const d = pct / 100;\r\n  // Round to cents.\r\nreturn t * d;\r\n";
const report = (patch) => `# Report\n\n- refactor:\n  \`\`\`diff\n${patch}  \`\`\`\n`;

test("a saved report whose patch removes and keeps fixture lines passes", () => {
  const text = report(
    "  -const d = pct / 100;\n  +const fraction = pct / 100;\n     // Round to cents.\n",
  );
  assert.deepStrictEqual(checkCommit(repo({ [R]: text, [F]: fixture }, [R])).errors, []);
});

test("a saved report whose patch removes a line no fixture holds is refused, naming it", () => {
  const text = report("  -const d = pct / 1000;\n  +const fraction = pct / 100;\n");
  const { errors } = checkCommit(repo({ [R]: text, [F]: fixture }, [R]));
  assert.strictEqual(errors.length, 1, errors.join("\n"));
  assert.match(errors[0], /scratch\/report\.md:5: .*no fixture.*pct \/ 1000/);
});

// A report's fences are read only in the layouts the audit skill writes: at the line's start, or
// indented with spaces to exactly where its list item's text starts.
test("after a sub-list, a fence at the outer item's text is read", () => {
  const bad = "  -const d = pct / 1000;";
  for (const between of ["", "  more of a\n"]) {
    const text = `- a:\n  - sub one\n${between}\n  \`\`\`diff\n${bad}\n  \`\`\`\n`;
    const line = between ? 6 : 5;
    const { errors } = checkCommit(repo({ [R]: text, [F]: fixture }, [R]));
    assert.deepStrictEqual(
      errors.map((e) => e.split(": the")[0]),
      [`${R}:${line}`],
      JSON.stringify(between),
    );
  }
});

test("a sub-item's fence stands at the sub-item's text, and no column between is taken", () => {
  const ok = "- a:\n  - sub one\n\n    ```diff\n    -const d = pct / 1000;\n    ```\n";
  assert.deepStrictEqual(
    checkCommit(repo({ [R]: ok, [F]: fixture }, [R])).errors.map((e) => e.split(": the")[0]),
    [`${R}:5`],
  );
  const between = "- a:\n  - sub one\n\n   ```diff\n   -x\n   ```\n";
  assert.deepStrictEqual(
    checkCommit(repo({ [R]: between, [F]: fixture }, [R])).errors.map((e) => e.split(";")[0]),
    [`${R}:4: a fence at another indent`],
  );
});

test("a file header pair at its fence's indent is skipped, and the patch after it read", () => {
  const text = report(
    "  --- a/shop/src/cart.ts\n  +++ b/shop/src/cart.ts\n  -const d = pct / 1000;\n",
  );
  const { errors } = checkCommit(repo({ [R]: text, [F]: fixture }, [R]));
  assert.deepStrictEqual(
    errors.map((e) => e.split(": the")[0]),
    [`${R}:7`],
  );
});

test("each fence layout the audit skill writes is read", () => {
  const bad = "-const d = pct / 1000;";
  const text = [
    "```diff",
    bad,
    "```",
    "",
    "- item:",
    "",
    "  ```diff",
    "  " + bad,
    "  ```",
    "",
    "1. step:",
    "   more of the step",
    "",
    "   ```diff",
    "   " + bad,
    "   ```",
    "",
    "- a",
    "  - b",
    "",
    "    ````diff",
    "    " + bad,
    "",
    "    ````",
    "",
    "* * *",
    "",
    "~~~diff",
    bad,
    "~~~",
    "",
  ].join("\n");
  const { errors } = checkCommit(repo({ [R]: text, [F]: fixture }, [R]));
  assert.deepStrictEqual(
    errors.map((e) => e.split(": the")[0]),
    [2, 8, 15, 22, 29].map((n) => `${R}:${n}`),
  );
});

for (const [what, text, line, why] of [
  [
    "a top-level fence indented",
    "Text.\n\n  ```diff\n-const d = pct / 1000;\n  ```\n",
    3,
    "a fence at another indent",
  ],
  [
    "a fence indented with a tab under a list item",
    "- refactor:\n\t```diff\n\t-const d = pct / 1000;\n\t```\n",
    2,
    "a fence at another indent",
  ],
  [
    "a fence indented past its list item's text",
    "- refactor:\n\n    ```diff\n    -x\n    ```\n",
    3,
    "a fence at another indent",
  ],
  [
    "a fence after a thematic break, indented as if in an item",
    "- - -\n\n  ```diff\n-not a fixture line\n  ```\n",
    3,
    "a fence at another indent",
  ],
  [
    "an unindented removal in a list item's fence",
    report("-const d = pct / 1000;\n  +x\n"),
    5,
    "a line indented less than its fence",
  ],
  [
    "a fence left open in a list item",
    "- item:\n\n  ```ts\n  const x = 1;\n\nAfter the list.\n\n```diff\n-gone\n```\n",
    6,
    "a line indented less than its fence",
  ],
  [
    "a list item's fence ended by a less-indented line, then a root diff",
    "- a\n\n  ```diff\n-gone line\n  ```\n\n```diff\n-gone line\n```\n",
    4,
    "a line indented less than its fence",
  ],
  [
    "a diff fence inside another fence",
    "````text\n~~~diff\n-x\n~~~\n````\n",
    2,
    "a fence inside another fence, or a closing line at another indent",
  ],
  [
    "a backtick line inside a tilde fence",
    "~~~diff\n-x\n```\n~~~\n",
    3,
    "a fence inside another fence, or a closing line at another indent",
  ],
  [
    "a closing line at another indent",
    "- a\n\n  ```diff\n  -x\n   ```\n",
    5,
    "a fence inside another fence, or a closing line at another indent",
  ],
  ["a fence that never closes", "```diff\n-const d = pct / 100;\n", 1, "a fence that never closes"],
  [
    "a header's +++ line short of its fence's indent",
    "- a\n\n  ```diff\n  --- a/file\nxx+++ b/file\n  ```\n",
    5,
    "a line indented less than its fence",
  ],
  [
    "a fence in a blockquote",
    "> ```diff\n> -not a fixture line\n> ```\n",
    1,
    "a quoted line holding ``` or ~~~",
  ],
  [
    "a fence in a nested blockquote in a list item",
    "- a\n\n  > > ~~~diff\n  > > -x\n  > > ~~~\n",
    3,
    "a quoted line holding ``` or ~~~",
  ],
  [
    "a fence in a list item in a blockquote",
    "> - ```diff\n>   -not a fixture line\n>   ```\n",
    1,
    "a quoted line holding ``` or ~~~",
  ],
  [
    "a fence in a blockquote in a list item, left open",
    "- > ```diff\n  > -not a fixture line\n\nAfter.\n",
    1,
    "a quoted line holding ``` or ~~~",
  ],
  [
    "a fence in a list item in a blockquote in a list item",
    "1. > * ~~~diff\n   >   -x\n   >   ~~~\n",
    1,
    "a quoted line holding ``` or ~~~",
  ],
  [
    "a fence three columns past a quote's optional space",
    ">    ```diff\n>    -x\n>    ```\n",
    1,
    "a quoted line holding ``` or ~~~",
  ],
  [
    "a fence a tab past a quote mark",
    ">\t```diff\n>\t-x\n>\t```\n",
    1,
    "a quoted line holding ``` or ~~~",
  ],
  [
    "a fence four spaces past a quoted list marker",
    "> -    ~~~diff\n>      -x\n>      ~~~\n",
    1,
    "a quoted line holding ``` or ~~~",
  ],
  [
    "a quoted fence in a sub-item, four spaces in",
    "- a\n\n    - > ```x\n",
    3,
    "a quoted line holding ``` or ~~~",
  ],
  [
    "a quoted fence in a list item three spaces in",
    "Text.\n\n   - > ```x\n",
    3,
    "a quoted line holding ``` or ~~~",
  ],
  [
    "a fence in a sub-list in a blockquote",
    "Text.\n\n> 1. * ~~~diff\n>      -x\n>      ~~~\n",
    3,
    "a quoted line holding ``` or ~~~",
  ],
]) {
  test(`${what} is refused, naming the line, and its patches are not read`, () => {
    const { errors } = checkCommit(repo({ [R]: text, [F]: fixture }, [R]));
    assert.deepStrictEqual(
      errors.map((e) => e.split("; a saved report")[0]),
      [`${R}:${line}: ${why}`],
    );
  });
}

for (const [what, indent] of [
  ["a tab", "\t"],
  ["four spaces", "    "],
]) {
  test(`a quoted diff fence indented ${what} in a list item is refused, naming the line`, () => {
    const text = `- item\n\n${indent}> \`\`\`diff\n${indent}> -not a fixture line\n${indent}> \`\`\`\n`;
    const { errors } = checkCommit(repo({ [R]: text, [F]: fixture }, [R]));
    assert.strictEqual(errors.length, 1, errors.join("\n"));
    assert.match(errors[0], new RegExp(`^${R}:3: `));
  });
}

// Quoted lines that open no fence under GFM, but hold ``` or ~~~: the audit skill writes none, so
// each is refused all the same.
for (const [what, text, line] of [
  ["an inline code span of three backticks", "> run ```x``` here\n", 1],
  ["a tilde fence whose info string holds a backtick", "> ~~~x`y\n> -x\n> ~~~\n", 1],
  [
    "a dash that is no list marker, before a run of backticks",
    "> -note: ```diff tags a fence\n",
    1,
  ],
  ["indented code five spaces past a quote mark", ">      - ```x\n", 1],
  ["indented code five spaces past a quoted list marker", "> -     ```diff\n", 1],
  ["indented code at the top level, four spaces in", "Text.\n\n    - > ```x\n", 3],
  ["indented code in a list item, four spaces past its text", "- a\n\n      - > ```x\n", 3],
]) {
  test(`a quoted line holding ${what} is refused, naming the line`, () => {
    const { errors } = checkCommit(repo({ [R]: text, [F]: fixture }, [R]));
    assert.deepStrictEqual(
      errors.map((e) => e.split("; a saved report")[0]),
      [`${R}:${line}: a quoted line holding \`\`\` or ~~~`],
    );
  });
}

test("a deep list in a quote, with no fence, is read without backtracking", () => {
  const text = "> " + "-    ".repeat(13) + "prose\n";
  const start = Date.now();
  assert.deepStrictEqual(checkCommit(repo({ [R]: text, [F]: fixture }, [R])).errors, []);
  assert.ok(Date.now() - start < 500, `took ${Date.now() - start} ms`);
});

for (const [where, text, line] of [
  ["alone", "> ```x\n", 1],
  ["inside a text fence", "```text\n> ```x\n```\n", 2],
]) {
  test(`a quoted line holding a fence mark ${where} is refused, naming the line`, () => {
    const { errors } = checkCommit(repo({ [R]: text, [F]: fixture }, [R]));
    assert.deepStrictEqual(
      errors.map((e) => e.split("; a saved report")[0]),
      [`${R}:${line}: a quoted line holding \`\`\` or ~~~`],
    );
  });
}

test("a list item whose text holds a > before a run of tildes is read as text", () => {
  const text = "- a > ~~~diff\n";
  assert.deepStrictEqual(checkCommit(repo({ [R]: text, [F]: fixture }, [R])).errors, []);
});

test("a deep list in a quote holding backticks at its end is read without backtracking", () => {
  const text = "> " + "-    ".repeat(40) + "prose ``\n";
  const start = Date.now();
  assert.deepStrictEqual(checkCommit(repo({ [R]: text, [F]: fixture }, [R])).errors, []);
  assert.ok(Date.now() - start < 500, `took ${Date.now() - start} ms`);
});

for (const [what, files] of [
  ["changing a fixture", { [F]: "const d = pct / 10;\n" }],
  ["deleting a fixture", {}],
]) {
  test(`${what} rechecks the saved reports whose patches it held`, () => {
    const text = report("  -const d = pct / 100;\n  +const fraction = pct / 100;\n");
    const { errors } = checkCommit(repo({ [R]: text, ...files }, [F]));
    assert.strictEqual(errors.length, 1, errors.join("\n"));
    assert.match(errors[0], /scratch\/report\.md:5: the patch removes/);
  });
}

test("a fixture change that keeps every patched line passes, and reads no other plugin's reports", () => {
  const text = report("  -const d = pct / 100;\n  +const fraction = pct / 100;\n");
  const other = "plugins/q/evals/case-a/scratch/report.md";
  const files = { [R]: text, [other]: report("  -nowhere\n"), [F]: fixture + "// more\n" };
  assert.deepStrictEqual(checkCommit(repo(files, [F])).errors, []);
});

test("a context line no fixture holds is refused", () => {
  const text = report("  -const d = pct / 100;\n     // Round to dollars.\n");
  assert.strictEqual(checkCommit(repo({ [R]: text, [F]: fixture }, [R])).errors.length, 1);
});

const { spawnSync } = require("child_process");
const realRun = (cmd, args, input) => {
  const r = spawnSync(cmd, args, { input, encoding: "utf8" });
  return r.error ? { error: r.error } : { status: r.status, stdout: r.stdout, stderr: r.stderr };
};

test("a staged shell script with a syntax error is refused, naming it", () => {
  const r = repo(
    { "a/ok.sh": "echo hi\n", "a/bad.sh": "if true; then\n  echo\n" },
    ["a/ok.sh", "a/bad.sh"],
    realRun,
  );
  const { errors } = checkCommit(r);
  assert.strictEqual(errors.length, 1, errors.join("\n"));
  assert.match(errors[0], /^a\/bad\.sh: /);
});

test("bash -n reads a staged script as staged, Windows line endings included", () => {
  // Git Bash accepts CRLF; Linux bash refuses it, so the check must pass it on unchanged.
  const inputs = [];
  const r = repo(
    { "a/crlf.sh": "echo hi\r\n" },
    ["a/crlf.sh"],
    (cmd, args, input) => (inputs.push(input), { status: 0, stdout: "", stderr: "" }),
  );
  checkCommit(r);
  assert.deepStrictEqual(inputs, ["echo hi\r\n"]);
});

test("bash's name is cut from its error however bash was started", () => {
  const said = [
    "/usr/bin/bash: line 2: syntax error: unexpected end of file",
    "/bin/bash: line 2: x",
    "bash: line 2: y",
    "mybash: line 2: z",
  ];
  const errors = said.map((stderr) => {
    const r = repo({ "a/bad.sh": "if true; then\n" }, ["a/bad.sh"], () => ({
      status: 2,
      stdout: "",
      stderr,
    }));
    return checkCommit(r).errors[0];
  });
  assert.deepStrictEqual(errors, [
    "a/bad.sh: line 2: syntax error: unexpected end of file",
    "a/bad.sh: line 2: x",
    "a/bad.sh: line 2: y",
    "a/bad.sh: mybash: line 2: z",
  ]);
});

test("a commit staging no shell script starts no bash", () => {
  const r = repo({ "a/bad.sh": "if true; then\n", "b.txt": "x" }, ["b.txt"]);
  assert.deepStrictEqual(checkCommit(r).errors, []);
  assert.deepStrictEqual(r.started, []);
});

test("a deleted shell script is not checked", () => {
  const r = repo({}, ["gone.sh"]);
  assert.deepStrictEqual(checkCommit(r).errors, []);
  assert.deepStrictEqual(r.started, []);
});

const MP = ".claude-plugin/marketplace.json";
const PJ = "plugins/p/.claude-plugin/plugin.json";
const SK = "plugins/p/skills/s/SKILL.md";
const manifests = { [MP]: "{}", [PJ]: "{}", [SK]: "---\nname: s\n---\nbody\n" };

test("a staged SKILL.md validates its plugin only", () => {
  const r = repo(manifests, [SK]);
  assert.deepStrictEqual(checkCommit(r).errors, []);
  assert.deepStrictEqual(r.started, ["claude plugin validate plugins/p"]);
});

test("removing a plugin validates the marketplace, not the plugin's folder", () => {
  const r = repo({ [MP]: "{}" }, [PJ, SK]);
  assert.deepStrictEqual(checkCommit(r).errors, []);
  assert.deepStrictEqual(r.started, ["claude plugin validate ."]);
});

test("removing a plugin the marketplace still lists is refused, with or without claude", () => {
  const listing = JSON.stringify({
    plugins: [
      { name: "p", source: "./plugins/p/" },
      { name: "q", source: "./plugins/q" },
    ],
  });
  const message = `${MP} still lists plugins/p, which this commit removes`;
  assert.deepStrictEqual(checkCommit(repo({ [MP]: listing }, [PJ, SK])).errors, [message]);
  const noClaude = () => ({
    error: Object.assign(new Error("spawn claude ENOENT"), { code: "ENOENT" }),
  });
  assert.deepStrictEqual(checkCommit(repo({ [MP]: listing }, [PJ, SK], noClaude)).errors, [
    message,
  ]);
});

test("a failed read of the marketplace is not taken as an empty listing", () => {
  const r = repo({ [MP]: JSON.stringify({ plugins: [{ name: "p", source: "./plugins/p" }] }) }, [
    PJ,
    SK,
  ]);
  r.read = (p) => {
    if (p === MP)
      throw new Error('git cat-file --batch: .claude-plugin/marketplace.json read as "x missing"');
    return undefined;
  };
  assert.throws(() => checkCommit(r), /marketplace\.json read as/);
});

test("removing a plugin along with its marketplace entry passes", () => {
  const listing = JSON.stringify({
    plugins: [
      { name: "q", source: "./plugins/q" },
      { name: "pp", source: "./plugins/pp" },
    ],
  });
  assert.deepStrictEqual(checkCommit(repo({ [MP]: listing }, [PJ, SK, MP])).errors, []);
});

test("deleting a plugin's manifest while its skills stay validates the plugin", () => {
  const r = repo({ [MP]: "{}", [SK]: manifests[SK] }, [PJ]);
  checkCommit(r);
  assert.deepStrictEqual(r.started, ["claude plugin validate plugins/p"]);
});

test("a staged marketplace manifest validates the marketplace", () => {
  const r = repo(manifests, [MP]);
  checkCommit(r);
  assert.deepStrictEqual(r.started, ["claude plugin validate ."]);
});

test("a failed validation is refused with validate's output", () => {
  const r = repo(manifests, [PJ], () => ({ status: 1, stdout: "✘ name: Required\n", stderr: "" }));
  const { errors } = checkCommit(r);
  assert.strictEqual(errors.length, 1);
  assert.match(errors[0], /plugins\/p.*\n.*name: Required/);
});

test("without claude on PATH, validation is skipped with one warning", () => {
  const r = repo(manifests, [PJ], () => ({
    error: Object.assign(new Error("spawn claude ENOENT"), { code: "ENOENT" }),
  }));
  const { errors, warnings } = checkCommit(r);
  assert.deepStrictEqual(errors, []);
  assert.strictEqual(warnings.length, 1);
  assert.match(warnings[0], /claude.*not on PATH.*skipped/);
});

test("a commit staging no manifest or SKILL.md starts no claude", () => {
  const r = repo({ ...manifests, "plugins/p/README.md": "x" }, ["plugins/p/README.md"]);
  checkCommit(r);
  assert.deepStrictEqual(r.started, []);
});

const RM = "plugins/p/README.md";
const caseYaml = (name) => `plugins/p/evals/${name}/case.yaml`;
const readme = (rows) =>
  "# p\n\n| Reviewer | Id |\n|---|---|\n| `feature-dev` | x |\n\n## Evals\n\n| Case | Checks |\n|---|---|\n" +
  rows.map((r) => `| \`${r}\` | does a thing |\n`).join("") +
  "\nAfter the table.\n";

test("a staged eval case with no row in the README's case table is refused, naming it", () => {
  const files = {
    [RM]: readme(["audit-one"]),
    [caseYaml("audit-one")]: "x",
    [caseYaml("audit-two")]: "x",
  };
  const { errors } = checkCommit(repo(files, [caseYaml("audit-two")]));
  assert.deepStrictEqual(errors, [`${RM}: the case table has no row for eval case audit-two`]);
});

test("a case-table row naming no eval case is refused", () => {
  const files = { [RM]: readme(["audit-one", "audit-gone"]), [caseYaml("audit-one")]: "x" };
  const { errors } = checkCommit(repo(files, [RM]));
  assert.deepStrictEqual(errors, [`${RM}: the case table names audit-gone, which is no eval case`]);
});

test("a deleted eval case still in the table is refused", () => {
  const files = { [RM]: readme(["audit-one", "audit-two"]), [caseYaml("audit-one")]: "x" };
  assert.strictEqual(checkCommit(repo(files, [caseYaml("audit-two")])).errors.length, 1);
});

for (const [what, files] of [
  ["a README without its case table", { [RM]: "# p\n\nNo evals here.\n" }],
  ["a deleted README", {}],
]) {
  test(`${what} is refused while the plugin has eval cases`, () => {
    const { errors } = checkCommit(repo({ ...files, [caseYaml("audit-one")]: "x" }, [RM]));
    assert.deepStrictEqual(errors, [
      `${RM}: no | Case | Checks | table, though the plugin has eval cases: audit-one`,
    ]);
  });
}

test("a README without a case table passes when the plugin has no eval cases", () => {
  assert.deepStrictEqual(checkCommit(repo({ [RM]: "# p\n" }, [RM])).errors, []);
});

test("a starred row stands for every case it matches, and other tables are not read", () => {
  const files = {
    [RM]: readme(["audit-one", "audit-keep-*"]),
    [caseYaml("audit-one")]: "x",
    [caseYaml("audit-keep-a")]: "x",
    [caseYaml("audit-keep-b")]: "x",
  };
  assert.deepStrictEqual(checkCommit(repo(files, [RM])).errors, []);
});

const RU = "plugins/comment-hygiene/rubric.md";
const DOC = "docs/agents/comment-standards.md";
const rubric = "# Comments\r\n\r\nSay what, not how.\r\n";
const adopted = (body, local = "") =>
  `<!-- Installed by comment-hygiene:adopt-comment-standard, version 0.3.0. -->\n\n${body}\n## Local rules\n${local}`;

test("a rubric change without the re-adopted doc is refused, saying how to fix it", () => {
  const files = {
    [RU]: rubric.replace("how", "how or why"),
    [DOC]: adopted(rubric.replace(/\r/g, "")),
  };
  const { errors } = checkCommit(repo(files, [RU]));
  assert.strictEqual(errors.length, 1);
  assert.deepStrictEqual(errors, [
    `${DOC} no longer holds ${RU} verbatim.\n` +
      '  Bump "version" in plugins/comment-hygiene/.claude-plugin/plugin.json, re-run adopt-comment-standard in this repo,\n' +
      "  and stage the three files together: adopt rewrites the doc only when the plugin's version is newer than its stamp.",
  ]);
});

test("an adopted doc with no Local rules heading is refused, even holding the rubric", () => {
  const doc = adopted(rubric.replace(/\r/g, "")).replace(/## Local rules\n$/, "");
  const { errors } = checkCommit(repo({ [RU]: rubric, [DOC]: doc }, [DOC]));
  assert.deepStrictEqual(errors, [
    `${DOC} has no "## Local rules" line, under which adopt-comment-standard keeps this repo's own rules.`,
  ]);
});

test("a rubric change staged with the re-adopted doc passes", () => {
  const changed = rubric.replace("how", "how or why");
  const files = { [RU]: changed, [DOC]: adopted(changed.replace(/\r/g, "")) };
  assert.deepStrictEqual(checkCommit(repo(files, [RU, DOC])).errors, []);
});

test("a changed stamp or Local rules section does not trip the rubric check", () => {
  const doc = adopted(rubric, "- our own rule\n").replace("0.3.0", "0.4.0");
  assert.deepStrictEqual(checkCommit(repo({ [RU]: rubric, [DOC]: doc }, [DOC])).errors, []);
});

const skillA = "plugins/p/skills/alpha/SKILL.md";
const skillB = "plugins/p/skills/beta/SKILL.md";
const H2 = "plugins/p/evals/case-b/history.jsonl";
const skillFile = (body) => `---\nname: x\n---\n\n${body}\n`;
// A recorded first turn: the user asks, the model loads `skill`, whose text the turn embeds.
const history = (skill, body) =>
  [
    { type: "user", message: { role: "user", content: "please, and mind the beta skill" } },
    {
      type: "user",
      message: {
        role: "user",
        content: [
          {
            type: "text",
            text: `Base directory for this skill: \${CLAUDE_PLUGIN_ROOT}/skills/${skill}\n\n${body}\n\nARGUMENTS: src/`,
          },
        ],
      },
    },
  ]
    .map((e) => JSON.stringify(e))
    .join("\n") + "\n";
const quiet = () => ({ status: 0, stdout: "", stderr: "" });

test("a skill change that leaves a recording stale commits with a warning naming the case", () => {
  const files = {
    [skillA]: skillFile("# alpha\n\nNew text."),
    [skillB]: skillFile("# beta"),
    [H]: history("alpha", "# alpha\r\n\r\nOld text."),
    [H2]: history("beta", "# beta"),
  };
  const { errors, warnings } = checkCommit(repo(files, [skillA, skillB], quiet));
  assert.deepStrictEqual(errors, []);
  assert.deepStrictEqual(warnings, [
    `${H}: recorded with an older alpha skill; re-record case-a before a paid run`,
  ]);
});

test("deleting a skill warns for each recording that loads it, naming the case", () => {
  const files = {
    [skillB]: skillFile("# beta"),
    [H]: history("alpha", "# alpha"),
    [H2]: history("beta", "# beta"),
  };
  const { errors, warnings } = checkCommit(repo(files, [skillA], quiet));
  assert.deepStrictEqual(errors, []);
  assert.deepStrictEqual(warnings, [
    `${H}: recorded with the alpha skill, which is gone; re-record or remove case-a`,
  ]);
});

test("a recording whose skill text follows its Base directory line with CRLF is still read", () => {
  const files = {
    [skillA]: skillFile("# alpha\n\nNew text."),
    [H]: history("alpha", "# alpha").replace(/\\n\\n# alpha/, "\\r\\n\\r\\n# alpha"),
  };
  assert.ok(files[H].includes("alpha\\r\\n\\r\\n# alpha"));
  assert.strictEqual(checkCommit(repo(files, [skillA], quiet)).warnings.length, 1);
});

test("a recording matching its skill, line endings aside, gives no warning", () => {
  const files = {
    [skillA]: skillFile("# alpha\n\nSame."),
    [H]: history("alpha", "# alpha\r\n\r\nSame."),
  };
  assert.deepStrictEqual(checkCommit(repo(files, [H], quiet)).warnings, []);
});

for (const [what, current] of [
  ["its last line cut", "# alpha\n\nSame."],
  ["its first line cut", "Same.\n\nMore."],
]) {
  test(`a skill with ${what} leaves its recording stale`, () => {
    const files = {
      [skillA]: skillFile(current),
      [H]: history("alpha", "# alpha\r\n\r\nSame.\r\n\r\nMore."),
    };
    assert.strictEqual(checkCommit(repo(files, [skillA], quiet)).warnings.length, 1);
  });
}

test("a rubric with a blank line added at its end is no longer held verbatim", () => {
  const files = { [RU]: rubric + "\r\n\r\n", [DOC]: adopted(rubric.replace(/\r/g, "")) };
  assert.strictEqual(checkCommit(repo(files, [RU])).errors.length, 1);
});

test("deleting the adopted doc while the rubric stays is refused", () => {
  const { errors } = checkCommit(repo({ [RU]: rubric }, [DOC]));
  assert.strictEqual(errors.length, 1);
  assert.match(errors[0], /comment-standards\.md is deleted/);
});

test("a removed patch line starting with -- is checked like any other", () => {
  const text = report("  --- a comment no fixture holds\n  +x\n");
  assert.strictEqual(checkCommit(repo({ [R]: text, [F]: fixture }, [R])).errors.length, 1);
});

test("a commit staging nothing the checks read does not list the index", () => {
  const r = repo({ "a.txt": "x" }, ["a.txt"]);
  const { paths } = r;
  let listed = false;
  Object.defineProperty(r, "paths", { get: () => ((listed = true), paths) });
  checkCommit(r);
  assert.strictEqual(listed, false);
});

for (const [what, line] of [
  ["after a JSON-escaped newline", String.raw`{"out":"total 3\n/home/someone/proj"}`],
  ["after a JSON-escaped tab", String.raw`{"out":"a\t/home/someone/proj"}`],
  ["after a compiler flag", "cc -I/home/someone/inc x.c"],
  ["in Git Bash's form", "cd /c/Users/someone/proj"],
  ["in a lowercase Windows path", String.raw`{"cwd":"c:\\users\\someone"}`],
  ["under a lowercase WSL mount", "cd /mnt/c/users/someone"],
  ["in Git Bash's lowercase form on drive c, with a folder under it", "cd /c/users/someone/proj"],
]) {
  test(`a home folder ${what} is refused`, () => {
    const { errors } = checkCommit(repo({ [H]: line + "\n" }, [H]));
    assert.strictEqual(errors.length, 1, errors.join("\n"));
    assert.match(errors[0], /history\.jsonl:1: holds a (home|user) folder/);
  });
}

for (const address of ["Someone@Gmail.com", "a@example.com.evil.org"]) {
  test(`the email address ${address} is refused`, () => {
    const { errors } = checkCommit(repo({ [H]: `{"x":"${address}"}\n` }, [H]));
    assert.strictEqual(errors.length, 1, errors.join("\n"));
    assert.match(errors[0], /holds an email address/);
  });
}

test("example addresses in any case pass", () => {
  const text = '{"x":"a@EXAMPLE.COM b@mail.Example.org c@example.net."}\n';
  assert.deepStrictEqual(checkCommit(repo({ [H]: text }, [H])).errors, []);
});

test("a home or Users folder inside a project path is no leak", () => {
  const text =
    '{"x":"app/home/index.ts sub-a/home/x docs/Users/guide.md ab/Users/x ~/home/x GET /v/users/42 GET /v/users/42/posts GET /c/users/42 GET /c/users/42/"}\n';
  assert.deepStrictEqual(checkCommit(repo({ [H]: text }, [H])).errors, []);
});

test("the recorder's own rewrites are not leaks", () => {
  const text =
    '{"cwd":"/tmp/comments-eval","x":"~/notes ${CLAUDE_PLUGIN_ROOT}/skills/a tasks/b.output",' +
    '"y":"deploy@shop.example.com, see@CLAUDE.md"}\n';
  assert.deepStrictEqual(checkCommit(repo({ [H]: text }, [H])).errors, []);
});

test("a commit staging no recording does not read one", () => {
  const read = [];
  const r = repo({ [H]: "/home/someone\n", "a.txt": "x" }, ["a.txt"]);
  const inner = r.read;
  r.read = (p) => (read.push(p), inner(p));
  assert.deepStrictEqual(checkCommit(r).errors, []);
  assert.ok(!read.includes(H));
});
