.pragma library

var DEFAULT_SETTINGS = {
  colorMode: "consistent",       // "consistent" | "theme"
  use24Hour: false,              // false = 12-hour with AM/PM, true = 24-hour
  showSeconds: false,            // false = HH:MM, true = HH:MM:SS
  hideWhenBarVisible: true,      // true = only show when top bar is hidden
  visibilityMode: "dim",         // "empty" | "dim" | "always"
  monitorMode: "all",            // "all" | "primary"
  scale: 1.0,                    // 0.7 .. 1.5
  marginRight: 36,               // px from right edge
  marginBottom: 28,              // px from bottom edge
  showShadow: true,              // drop shadow for legibility over bright wallpapers
  showDivider: true              // vertical divider between time and date
}

function defaultSettings() {
  return JSON.parse(JSON.stringify(DEFAULT_SETTINGS))
}

function normalizeSettings(raw) {
  var out = defaultSettings()
  if (!raw || typeof raw !== "object") return out

  if (raw.colorMode === "consistent" || raw.colorMode === "theme")
    out.colorMode = raw.colorMode

  if (typeof raw.use24Hour === "boolean")
    out.use24Hour = raw.use24Hour

  if (typeof raw.showSeconds === "boolean")
    out.showSeconds = raw.showSeconds

  if (typeof raw.hideWhenBarVisible === "boolean")
    out.hideWhenBarVisible = raw.hideWhenBarVisible

  if (raw.visibilityMode === "empty" || raw.visibilityMode === "dim" || raw.visibilityMode === "always")
    out.visibilityMode = raw.visibilityMode

  if (raw.monitorMode === "all" || raw.monitorMode === "primary")
    out.monitorMode = raw.monitorMode

  if (typeof raw.scale === "number" && isFinite(raw.scale))
    out.scale = Math.max(0.7, Math.min(1.5, Math.round(raw.scale * 20) / 20))

  if (typeof raw.marginRight === "number" && isFinite(raw.marginRight))
    out.marginRight = Math.max(0, Math.min(200, Math.round(raw.marginRight)))

  if (typeof raw.marginBottom === "number" && isFinite(raw.marginBottom))
    out.marginBottom = Math.max(0, Math.min(200, Math.round(raw.marginBottom)))

  if (typeof raw.showShadow === "boolean")
    out.showShadow = raw.showShadow

  if (typeof raw.showDivider === "boolean")
    out.showDivider = raw.showDivider

  return out
}

function parseSettings(text) {
  if (!text || String(text).trim() === "") return defaultSettings()
  try {
    return normalizeSettings(JSON.parse(text))
  } catch (e) {
    return defaultSettings()
  }
}

function settingsPath(home, xdgConfigHome) {
  var configHome = String(xdgConfigHome || "")
  if (!configHome) configHome = String(home || "") + "/.config"
  if (configHome.length > 1) configHome = configHome.replace(/\/+$/, "")
  return configHome + "/omarchy/desktop-clock.json"
}

function hasBarHiddenApi(barApi) {
  return !!barApi && typeof barApi.barHidden === "boolean"
}

function needsBarHiddenProbe(barApi) {
  return !hasBarHiddenApi(barApi)
}

function barHiddenValue(barApi, fallbackValue) {
  return hasBarHiddenApi(barApi) ? barApi.barHidden : fallbackValue === true
}

function msUntilNextTick(nowMs, stepMs) {
  var rem = nowMs % stepMs
  return rem === 0 ? stepMs : (stepMs - rem)
}

function pad2(n) {
  return n < 10 ? "0" + n : String(n)
}

function formatTime(date, use24Hour, showSeconds) {
  var hours = date.getHours()
  var minutes = pad2(date.getMinutes())
  var seconds = pad2(date.getSeconds())

  if (use24Hour) {
    var h24 = pad2(hours)
    return showSeconds ? (h24 + ":" + minutes + ":" + seconds) : (h24 + ":" + minutes)
  }

  var h12 = hours % 12
  if (h12 === 0) h12 = 12
  var h12Str = pad2(h12)
  return showSeconds ? (h12Str + ":" + minutes + ":" + seconds) : (h12Str + ":" + minutes)
}

function formatMeridiem(date, localeObj) {
  var isPm = date.getHours() >= 12
  var localeText = localeObj ? (isPm ? localeObj.pmText : localeObj.amText) : ""
  return localeText ? String(localeText) : (isPm ? "PM" : "AM")
}

function localizeDigits(value, formatNumber) {
  if (typeof formatNumber !== "function") return String(value)
  return String(value).replace(/[0-9]/g, function(digit) {
    return String(formatNumber(Number(digit)))
  })
}

function formatMonth(date, localeObj) {
  return date.toLocaleString(localeObj, "MMMM").toUpperCase()
}

function formatDay(date) {
  return pad2(date.getDate())
}

function formatWeekday(date, localeObj) {
  return date.toLocaleString(localeObj, "dddd")
}
