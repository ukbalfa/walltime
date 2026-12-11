const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

const pluginDir = path.join(__dirname, "..");
const catalogPath = path.join(pluginDir, "i18n", "en.json");
const modelPath = path.join(pluginDir, "ClockModel.js");
const source = fs.readFileSync(modelPath, "utf8").replace(/^\.pragma library\s*/, "");
const Model = {};
vm.createContext(Model);
vm.runInContext(source, Model, { filename: modelPath });

const REQUIRED_KEYS = [
  "clock.settings.title",
  "clock.settings.subtitle",
  "clock.actions.reset",
  "clock.actions.done",
  "clock.sections.visibility",
  "clock.visibility.hideWhenBarVisible",
  "clock.visibility.hideWhenBarVisibleDescription",
  "clock.visibility.openWindows",
  "clock.visibility.show",
  "clock.visibility.dim",
  "clock.visibility.hide",
  "clock.sections.monitors",
  "clock.monitors.all",
  "clock.monitors.primary",
  "clock.sections.appearance",
  "clock.appearance.colorMode",
  "clock.colorMode.consistent",
  "clock.colorMode.theme",
  "clock.time.twentyFourHour",
  "clock.time.twentyFourHourDescription",
  "clock.time.showSeconds",
  "clock.time.showSecondsDescription",
  "clock.appearance.dropShadow",
  "clock.appearance.dropShadowDescription",
  "clock.appearance.verticalDivider",
  "clock.appearance.verticalDividerDescription",
  "clock.sections.sizePosition",
  "clock.scale",
  "clock.margin.right",
  "clock.margin.bottom",
  "clock.units.percent",
  "clock.units.pixels",
];

test("English catalog contains every required settings string", () => {
  assert.ok(fs.existsSync(catalogPath), "i18n/en.json must be shipped");
  const catalog = JSON.parse(fs.readFileSync(catalogPath, "utf8"));
  for (const key of REQUIRED_KEYS) {
    assert.equal(typeof catalog[key], "string", `${key} must have a string translation`);
    assert.ok(catalog[key].length > 0, `${key} must not be empty`);
  }
});

test("AM and PM labels come from the active Qt locale", () => {
  const locale = { amText: "vormittags", pmText: "nachmittags" };
  assert.equal(Model.formatMeridiem(new Date(2026, 0, 1, 0), locale), "vormittags");
  assert.equal(Model.formatMeridiem(new Date(2026, 0, 1, 12), locale), "nachmittags");
});

test("clock time and date digits can be localized without changing punctuation", () => {
  assert.equal(typeof Model.localizeDigits, "function", "ClockModel must expose digit localization");
  if (typeof Model.localizeDigits !== "function") return;
  const arabicIndic = ["٠", "١", "٢", "٣", "٤", "٥", "٦", "٧", "٨", "٩"];
  assert.equal(Model.localizeDigits("12:04", value => arabicIndic[value]), "١٢:٠٤");
  assert.equal(Model.localizeDigits("05", value => arabicIndic[value]), "٠٥");
});
