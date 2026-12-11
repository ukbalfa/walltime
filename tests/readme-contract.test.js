const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");

const readme = fs.readFileSync(path.join(__dirname, "..", "README.md"), "utf8");

test("documented QML harness command does not require the agent-specific temp directory", () => {
  assert.doesNotMatch(readme, /TMPDIR=\/tmp\/opencode/);
  assert.match(readme, /^tests\/run-qml-harness\.sh$/m);
});
