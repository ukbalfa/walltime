const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

const modelPath = path.join(__dirname, "..", "ClockModel.js");
const source = fs.readFileSync(modelPath, "utf8").replace(/^\.pragma library\s*/, "");
const Model = {};
vm.createContext(Model);
vm.runInContext(source, Model, { filename: modelPath });

test("shell bar visibility wins over a stale filesystem fallback", () => {
  assert.equal(Model.barHiddenValue({ barHidden: true }, false), true);
  assert.equal(Model.barHiddenValue({ barHidden: false }, true), false);
});

test("fallback visibility is used only when the shell API is unavailable", () => {
  assert.equal(Model.barHiddenValue(null, true), true);
  assert.equal(Model.barHiddenValue(null, false), false);
  assert.equal(Model.barHiddenValue({ barHidden: "true" }, true), true);
});

test("bar visibility fallback probing is needed only without a boolean API", () => {
  assert.equal(Model.needsBarHiddenProbe({ barHidden: false }), false);
  assert.equal(Model.needsBarHiddenProbe({ barHidden: true }), false);
  assert.equal(Model.needsBarHiddenProbe(null), true);
  assert.equal(Model.needsBarHiddenProbe({}), true);
});
