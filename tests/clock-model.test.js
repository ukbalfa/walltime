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

function plain(value) {
  return JSON.parse(JSON.stringify(value));
}

const DEFAULT_SETTINGS = {
  colorMode: "consistent",
  use24Hour: false,
  showSeconds: false,
  hideWhenBarVisible: true,
  visibilityMode: "dim",
  monitorMode: "all",
  scale: 1,
  marginRight: 36,
  marginBottom: 28,
  showShadow: true,
  showDivider: true,
};

test("default settings match the documented clock defaults", () => {
  assert.deepEqual(plain(Model.defaultSettings()), DEFAULT_SETTINGS);
});

test("settings path honors XDG_CONFIG_HOME", () => {
  assert.equal(
    Model.settingsPath("/home/alice", "/state/config"),
    "/state/config/omarchy/desktop-clock.json",
  );
});

test("settings path falls back to HOME/.config", () => {
  assert.equal(
    Model.settingsPath("/home/alice", ""),
    "/home/alice/.config/omarchy/desktop-clock.json",
  );
});

test("settings path normalizes a trailing XDG_CONFIG_HOME slash", () => {
  assert.equal(
    Model.settingsPath("/home/alice", "/state/config/"),
    "/state/config/omarchy/desktop-clock.json",
  );
});

test("empty and malformed settings text use defaults", () => {
  assert.deepEqual(plain(Model.parseSettings("")), DEFAULT_SETTINGS);
  assert.deepEqual(plain(Model.parseSettings("{bad json")), DEFAULT_SETTINGS);
});

test("partial and invalid settings are normalized and bounded", () => {
  assert.deepEqual(plain(Model.parseSettings(JSON.stringify({
    colorMode: "unexpected",
    use24Hour: "yes",
    showSeconds: true,
    visibilityMode: "invalid",
    monitorMode: "primary",
    scale: 8,
    marginRight: -2,
    marginBottom: 87.6,
    showShadow: false,
    unknown: "ignored",
  }))), {
    colorMode: "consistent",
    use24Hour: false,
    showSeconds: true,
    hideWhenBarVisible: true,
    visibilityMode: "dim",
    monitorMode: "primary",
    scale: 1.5,
    marginRight: 0,
    marginBottom: 88,
    showShadow: false,
    showDivider: true,
  });
});

test("12-hour and 24-hour time formatting handles midnight and noon", () => {
  const midnight = new Date(2026, 0, 2, 0, 4, 5);
  const noon = new Date(2026, 0, 2, 12, 4, 5);
  const lateNight = new Date(2026, 0, 2, 23, 4, 5);

  assert.equal(Model.formatTime(midnight, false, false), "12:04");
  assert.equal(Model.formatTime(midnight, false, true), "12:04:05");
  assert.equal(Model.formatTime(midnight, true, true), "00:04:05");
  assert.equal(Model.formatTime(noon, false, false), "12:04");
  assert.equal(Model.formatTime(noon, true, false), "12:04");
  assert.equal(Model.formatTime(lateNight, false, false), "11:04");
  assert.equal(Model.formatTime(lateNight, true, false), "23:04");
});

test("meridiem and day formatting handle AM, PM, and zero padding", () => {
  const midnight = new Date(2026, 0, 2, 0, 0, 0);
  const noon = new Date(2026, 0, 2, 12, 0, 0);
  assert.equal(Model.formatMeridiem(midnight), "AM");
  assert.equal(Model.formatMeridiem(noon), "PM");
  assert.equal(Model.formatDay(midnight), "02");
});

test("tick delay is positive and lands on the next exact boundary", () => {
  assert.equal(Model.msUntilNextTick(12000, 1000), 1000);
  assert.equal(Model.msUntilNextTick(12550, 1000), 450);
  assert.equal(Model.msUntilNextTick(60000, 60000), 60000);
  assert.equal(Model.msUntilNextTick(12550, 60000), 47450);

  for (let now = 0; now < 86_400_000; now += 137) {
    for (const step of [1000, 60_000]) {
      const delay = Model.msUntilNextTick(now, step);
      assert.ok(delay > 0 && delay <= step, `delay ${delay} must be in (0, ${step}]`);
      assert.equal((now + delay) % step, 0, `${now}ms + ${delay}ms must hit a ${step}ms boundary`);
    }
  }
});
