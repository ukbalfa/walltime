const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");

const manifestPath = path.join(__dirname, "..", "manifest.json");
const manifest = JSON.parse(fs.readFileSync(manifestPath, "utf8"));

test("manifest exposes Walltime's public plugin identity", () => {
  assert.equal(manifest.id, "walltime.clock");
  assert.equal(manifest.name, "Walltime");
  assert.equal(manifest.author, "Walltime contributors");
  assert.equal(manifest.version, "1.0.0");
});
