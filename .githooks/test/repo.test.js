// Runs every check over this repository's index: today's recordings, tables and docs must pass.
const test = require("node:test");
const assert = require("node:assert");
const { spawnSync } = require("child_process");
const path = require("path");

test("every check passes on the repository's index", () => {
  const r = spawnSync("node", [path.join(__dirname, "..", "checks.js"), "--all"], {
    cwd: path.join(__dirname, "..", ".."),
    encoding: "utf8",
  });
  assert.strictEqual(r.status, 0, r.stderr);
});
