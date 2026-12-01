// Runs regex graders on saved inputs, without a model or a sandbox, and checks each verdict.
// Usage: node plugins/comment-hygiene/evals/grader-checks/check.js
// Each line of expect.tsv is: <case> <grader file> <input> <pass|fail>, tab-separated. The input
// is a path under inputs/: a file is the run's final message; a folder is the run's workspace,
// read by graders whose target is a file. Exits 1 when any verdict differs from the expected one.
const fs = require("fs");
const path = require("path");

const here = __dirname;
const evals = path.join(here, "..");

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
const lines = fs.readFileSync(path.join(here, "expect.tsv"), "utf8").split(/\r?\n/);
for (const line of lines) {
  if (!line.trim() || line.startsWith("#")) continue;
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
process.exit(failed);
