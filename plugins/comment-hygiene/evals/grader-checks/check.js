// Checks the eval graders without a model or a sandbox: every grader file's frontmatter, then
// the regex graders' verdicts on saved inputs.
// Usage: node plugins/comment-hygiene/evals/grader-checks/check.js [manifest]
// The manifest (default: expect.tsv beside this file) has one line per check:
// <case> <grader file> <input> <pass|fail>, tab-separated. The input is a path under inputs/: a
// file is the run's final message; a folder is the run's workspace, read by graders whose target
// is a file. Exits 1 when a frontmatter is malformed, a verdict differs from the expected one, or
// the manifest holds no check.
const fs = require("fs");
const path = require("path");

const here = __dirname;
const evals = path.join(here, "..");
const manifest = process.argv[2] || path.join(here, "expect.tsv");

// Returns what is wrong with a grader file's frontmatter, or null. `claude plugin eval` ends the
// frontmatter at the first "---" after the opening one, also one inside a line, and then parses
// it as YAML; e59d4aa fixed a pattern holding "---" that broke that loader.
function frontmatterProblem(text) {
  text = text.replace(/\r\n/g, "\n");
  if (!text.startsWith("---\n")) return "does not start with a --- line";
  const end = text.indexOf("---", 4);
  if (end < 0) return "has no closing ---";
  if (text[end - 1] !== "\n" || !/^---(\n|$)/.test(text.slice(end))) {
    const line = text.slice(0, end).split("\n").length;
    return `has "---" inside line ${line}, where the eval loader ends the frontmatter`;
  }
  const lines = text.slice(4, end).split("\n").filter((l) => l.trim());
  for (const l of lines) {
    if (/^\s/.test(l)) continue;
    const m = l.match(/^([a-z_]+):(?: (.*))?$/);
    if (!m) return `has a line that is not "key: value": ${l.slice(0, 60)}`;
    const v = m[2] || "";
    if (v.startsWith("'") && !/^'(?:[^']|'')*'$/.test(v)) return `has an unclosed quoted value for ${m[1]}`;
  }
  return null;
}

// Reads a grader's frontmatter fields the regex graders use; pattern is a YAML single-quoted
// string, where '' stands for one quote.
function readGrader(file) {
  const text = fs.readFileSync(file, "utf8");
  if (!/^type: regex\s*$/m.test(text)) throw new Error(`${file}: not a regex grader`);
  return {
    pattern: text.match(/^pattern: '(.*)'\s*$/m)[1].replace(/''/g, "'"),
    flags: (text.match(/^flags: (\w+)/m) || [, ""])[1],
    not: /^match: not_contains\s*$/m.test(text),
    file: (text.match(/^target: \{source: file, path: ([^}]+)\}/m) || [, null])[1],
  };
}

let failed = 0;
let graders = 0;
for (const kase of fs.readdirSync(evals)) {
  const dir = path.join(evals, kase, "graders");
  if (!fs.existsSync(dir)) continue;
  for (const name of fs.readdirSync(dir).filter((n) => n.endsWith(".md"))) {
    graders++;
    const problem = frontmatterProblem(fs.readFileSync(path.join(dir, name), "utf8"));
    if (problem) {
      failed = 1;
      console.log(`FAIL ${kase}/${name}: its frontmatter ${problem}`);
    }
  }
}

let checks = 0;
const lines = fs.readFileSync(manifest, "utf8").split(/\r?\n/);
for (const line of lines) {
  if (!line.trim() || line.startsWith("#")) continue;
  checks++;
  const [kase, graderName, input, want] = line.split("\t");
  const g = readGrader(path.join(evals, kase, "graders", graderName));
  const inputPath = path.join(here, "inputs", input);
  let body;
  if (g.file) {
    const target = path.join(inputPath, g.file.trim());
    body = fs.existsSync(target) ? fs.readFileSync(target, "utf8") : "";
  } else {
    body = fs.readFileSync(inputPath, "utf8");
  }
  const got = new RegExp(g.pattern, g.flags).test(body) !== g.not ? "pass" : "fail";
  const ok = got === want;
  if (!ok) failed = 1;
  console.log(`${ok ? "ok  " : "FAIL"} ${kase}/${graderName} on ${input}: ${got}${ok ? "" : `, expected ${want}`}`);
}
if (checks === 0) {
  failed = 1;
  console.log(`FAIL: ${manifest} holds no check, so nothing was verified`);
}
console.log(`${graders} grader frontmatters read, ${checks} verdicts checked${failed ? ", with failures" : ""}`);
process.exit(failed);
