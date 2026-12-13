// An ISO 3166-1 alpha-2 code, upper-cased. Anything else, a country name
// included, means unknown: it cannot be answered from a place we only have a
// name for.
function countryCode(value) {
  var code = String(value || "").replace(/^\s+|\s+$/g, "").toUpperCase()
  return /^[A-Z]{2}$/.test(code) ? code : ""
}

// weather.json holds
// {"name": ..., "latitude": ..., "longitude": ..., "country": ...} (see
// omarchy-weather-location, which owns the format). Missing, blank, or
// unparseable means the location is auto-detected (see isAutoLocation).
function parseLocationFile(raw) {
  var unset = { name: "", latitude: null, longitude: null, country: "" }
  try {
    var data = JSON.parse(String(raw || ""))
    if (!data || typeof data !== "object") return unset

    var latitude = parseFloat(data.latitude)
    var longitude = parseFloat(data.longitude)
    var hasCoordinates = Math.abs(latitude) <= 90 && Math.abs(longitude) <= 180
    return {
      name: typeof data.name === "string" ? data.name.replace(/^\s+|\s+$/g, "") : "",
      latitude: hasCoordinates ? latitude : null,
      longitude: hasCoordinates ? longitude : null,
      country: countryCode(data.country)
    }
  } catch (e) {
    return unset
  }
}

// A neutral Norwegian default (Oslo) for when weather.json names no place.
// There is deliberately no IP lookup: pick your own place in the panel.
var DEFAULT_LOCATION = { name: "Oslo", latitude: 59.9139, longitude: 10.7522, country: "NO" }

// True when weather.json names no place.
function isAutoLocation(state) {
  var s = state || {}
  return String(s.name || "") === "" && (s.latitude === null || s.latitude === undefined)
}

// The location to report for: the stored one, or the default.
function effectiveLocation(configured) {
  return isAutoLocation(configured) ? DEFAULT_LOCATION : configured
}

// Stable "lat,lon" key (4 decimals, which is what api.met.no asks for) used to
// notice location changes. Empty when the place has no coordinates.
function locationQuery(latitude, longitude) {
  var lat = parseFloat(String(latitude))
  var lon = parseFloat(String(longitude))
  if (isNaN(lat) || isNaN(lon)) return ""
  return lat.toFixed(4) + "," + lon.toFixed(4)
}

// MET Norway (yr.no) Locationforecast 2.0, compact format.
function metForecastUrl(latitude, longitude) {
  var q = locationQuery(latitude, longitude).split(",")
  return "https://api.met.no/weatherapi/locationforecast/2.0/compact?lat=" + q[0] + "&lon=" + q[1]
}

// Kartverket place-name search (Sentralt stedsnavnregister).
function geocodingUrl(query) {
  return "https://ws.geonorge.no/stedsnavn/v1/sted?sok=" + encodeURIComponent(String(query || "")) +
    "&fuzzy=true&treffPerSide=8&utkoordsys=4258"
}

// Kartverket response → suggestion rows for the location picker. Prefers
// populated places over farms and terrain with the same name.
var PLACE_RANK = { "By": 0, "Tettsted": 0, "Tettbebyggelse": 1, "Bygd": 1, "Kommune": 2, "Bydel": 2, "Grend": 3 }
function parseGeocodingResults(raw) {
  try {
    var data = JSON.parse(String(raw || "{}"))
    var places = data.navn
    if (!places || !places.length) return []

    var rows = []
    for (var i = 0; i < places.length; i++) {
      var p = places[i]
      var point = p && p.representasjonspunkt
      var names = p && p.stedsnavn
      if (!point || !names || !names.length) continue
      var name = names[0]["skrivem\u00e5te"]
      var lat = point.nord
      var lon = point["\u00f8st"]
      if (!name || lat === undefined || lon === undefined) continue
      var kommune = p.kommuner && p.kommuner[0] ? p.kommuner[0].kommunenavn : ""
      var fylke = p.fylker && p.fylker[0] ? p.fylker[0].fylkesnavn : ""
      var rank = PLACE_RANK[p.navneobjekttype]
      rows.push({
        name: String(name),
        description: [kommune !== String(name) ? kommune : "", fylke].filter(function(x) { return !!x }).join(", "),
        latitude: lat,
        longitude: lon,
        country: "NO",
        rank: rank === undefined ? 9 : rank,
        order: i
      })
    }
    rows.sort(function(a, b) { return a.rank - b.rank || a.order - b.order })
    return rows.slice(0, 5)
  } catch (e) {
    return []
  }
}

function locationCommit(text, suggestions, selectedIndex) {
  var name = String(text || "").replace(/^\s+|\s+$/g, "")
  if (name === "") return { name: "", latitude: null, longitude: null, country: "" }

  var choices = suggestions || []
  var index = Math.max(0, Math.min(parseInt(selectedIndex, 10) || 0, choices.length - 1))
  var suggestion = choices[index]
  if (suggestion) return suggestion

  return { name: name, latitude: null, longitude: null, country: "" }
}

function isFutureForecastDate(dateString, todayString) {
  if (!dateString) return false
  return String(dateString).slice(0, 10) > String(todayString || "")
}

function roundedTemp(value) {
  if (value === undefined || value === null || value === "") return ""
  var n = parseFloat(String(value))
  return isNaN(n) ? "" : String(Math.round(n))
}

function celsiusToFahrenheit(value) {
  if (value === undefined || value === null || value === "") return ""
  var n = parseFloat(String(value))
  return isNaN(n) ? "" : (n * 9 / 5) + 32
}

// fmt writes the number for display (QML passes I18n.formatNumber, so a
// Persian reading gets Persian digits); left out, it is written as it is.
function displayNumber(fmt) {
  return typeof fmt === "function" ? fmt : function(v, d) { return d === undefined ? String(v) : Number(v).toFixed(d) }
}

function formatTemp(value, useImperial, fmt) {
  if (value === undefined || value === null || value === "") return ""
  return displayNumber(fmt)(value) + "°" + (useImperial ? "F" : "C")
}

function normalizedUnit(value) {
  return String(value || "").replace(/^\s+|\s+$/g, "").toLowerCase()
}

function localeUsesImperial(localeName) {
  var name = String(localeName || "").replace(".", "_")
  return /^[a-z]{2,3}[_-](US|LR|MM)($|[_.-])/i.test(name) || /^my($|[_.-])/i.test(name)
}

function countryUsesImperial(countryName) {
  var country = String(countryName || "")
    .replace(/^\s+|\s+$/g, "")
    .replace(/[._-]+/g, " ")
    .toLowerCase()
  if (!country) return null
  if (country === "us" || country === "usa" || country === "united states" || country === "united states of america") return true
  if (country === "liberia" || country === "lr" || country === "myanmar" || country === "mm" || country === "burma") return true
  return false
}

function measurementLocale(lcAll, lcMeasurement, fallbackLocale) {
  return String(lcAll || lcMeasurement || fallbackLocale || "").replace(/^\s+|\s+$/g, "")
}

function shouldUseImperial(unitOverride, localeName, countryName) {
  var unit = normalizedUnit(unitOverride)
  if (unit === "imperial") return true
  if (unit === "metric") return false

  var countryPreference = countryUsesImperial(countryName)
  if (countryPreference !== null) return countryPreference

  return localeUsesImperial(localeName)
}

function dayName(dateString, formatter) {
  if (!dateString) return ""
  var d = new Date(dateString + "T12:00:00")
  if (isNaN(d.getTime())) return ""
  if (formatter) return formatter(d)
  return ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][d.getDay()]
}

function pad2(n) { return (n < 10 ? "0" : "") + n }

// "yyyy-MM-dd" in the machine's local time zone.
function localDateString(date) {
  return date.getFullYear() + "-" + pad2(date.getMonth() + 1) + "-" + pad2(date.getDate())
}

function metTimeseries(report) {
  var props = report && report.properties
  return props && props.timeseries ? props.timeseries : []
}

// "Feels like": wind chill (Environment Canada formula, the one yr.no style
// reports use) in cold wind; the air temperature otherwise.
function feelsLike(tempC, windMs) {
  var t = Number(tempC)
  var v = Number(windMs) * 3.6
  if (isNaN(t) || isNaN(v)) return t
  if (t > 10 || v <= 4.8) return t
  var p = Math.pow(v, 0.16)
  return 13.12 + 0.6215 * t - 11.37 * p + 0.3965 * t * p
}

function metSymbolOf(data) {
  if (!data) return ""
  var block = data.next_1_hours || data.next_6_hours || data.next_12_hours
  return block && block.summary ? String(block.summary.symbol_code || "") : ""
}

// Current conditions in the shape the panel reads: the latest forecast hour
// that has started. Metric in, both unit systems out.
function metCurrentCondition(report, nowMs) {
  var series = metTimeseries(report)
  if (!series.length) return null
  var now = nowMs === undefined ? Date.now() : nowMs
  var entry = series[0]
  for (var i = 0; i < series.length; ++i) {
    if (new Date(series[i].time).getTime() > now) break
    entry = series[i]
  }
  var d = entry.data && entry.data.instant && entry.data.instant.details
  if (!d || d.air_temperature === undefined) return null

  var windMs = d.wind_speed === undefined ? 0 : d.wind_speed
  var feels = feelsLike(d.air_temperature, windMs)
  var symbol = metSymbolOf(entry.data)
  return {
    temp_C: roundedTemp(d.air_temperature),
    temp_F: roundedTemp(celsiusToFahrenheit(d.air_temperature)),
    FeelsLikeC: roundedTemp(feels),
    FeelsLikeF: roundedTemp(celsiusToFahrenheit(feels)),
    windspeedKmph: roundedTemp(windMs * 3.6),
    windspeedMiles: roundedTemp(windMs * 2.236936),
    humidity: roundedTemp(d.relative_humidity),
    symbol: symbol,
    isDay: /_night$/.test(symbol) ? 0 : 1
  }
}

// The next three days after today: min/max over each local calendar day, and
// the symbol nearest midday.
function metForecastDays(report, todayString) {
  var series = metTimeseries(report)
  var byDate = {}
  var order = []
  for (var i = 0; i < series.length; ++i) {
    var when = new Date(series[i].time)
    if (isNaN(when.getTime())) continue
    var date = localDateString(when)
    if (!isFutureForecastDate(date, todayString)) continue
    var data = series[i].data || {}
    var details = data.instant && data.instant.details
    if (!details || details.air_temperature === undefined) continue

    var day = byDate[date]
    if (!day) {
      day = byDate[date] = { date: date, max: -Infinity, min: Infinity, bestDist: 99, symbol: "" }
      order.push(date)
    }
    var six = data.next_6_hours && data.next_6_hours.details
    var hi = six && six.air_temperature_max !== undefined ? six.air_temperature_max : details.air_temperature
    var lo = six && six.air_temperature_min !== undefined ? six.air_temperature_min : details.air_temperature
    day.max = Math.max(day.max, hi, details.air_temperature)
    day.min = Math.min(day.min, lo, details.air_temperature)

    var symbol = data.next_6_hours && data.next_6_hours.summary ? data.next_6_hours.summary.symbol_code
      : (data.next_12_hours && data.next_12_hours.summary ? data.next_12_hours.summary.symbol_code : "")
    var dist = Math.abs(when.getHours() + when.getMinutes() / 60 - 13)
    if (symbol && dist < day.bestDist) {
      day.bestDist = dist
      day.symbol = String(symbol)
    }
  }

  var result = []
  for (var j = 0; j < order.length && result.length < 3; ++j) {
    var d = byDate[order[j]]
    result.push({
      date: d.date,
      maxtempC: roundedTemp(d.max),
      mintempC: roundedTemp(d.min),
      maxtempF: roundedTemp(celsiusToFahrenheit(d.max)),
      mintempF: roundedTemp(celsiusToFahrenheit(d.min)),
      symbol: d.symbol
    })
  }
  return result
}

function currentIcon(current, fallback) {
  if (!current || !current.symbol) return fallback || ""
  return iconForMetSymbol(current.symbol)
}

function bareTempForDay(day, kind, useImperial, fmt) {
  if (!day) return ""
  var v = useImperial
    ? (kind === "max" ? day.maxtempF : day.mintempF)
    : (kind === "max" ? day.maxtempC : day.mintempC)
  if (v === undefined || v === null || v === "") return ""
  return displayNumber(fmt)(v) + "°"
}

function dayIcon(day) {
  return day && day.symbol ? iconForMetSymbol(day.symbol) : ""
}

// yr.no symbol codes ("partlycloudy_night", "lightrainandthunder", ...) → the
// weather-code glyph table below. Night variants only change sun/moon glyphs.
function iconForMetSymbol(symbol) {
  var s = String(symbol || "")
  var night = /_night$/.test(s)
  var base = s.replace(/_(day|night|polartwilight)$/, "")
  if (base === "") return iconForCode(119, false)
  if (/thunder/.test(base)) return iconForCode(389, night)
  if (/sleet/.test(base)) return iconForCode(317, night)
  if (/snow/.test(base)) return iconForCode(338, night)
  if (/^lightrain/.test(base)) return iconForCode(266, night)
  if (/rain/.test(base)) return iconForCode(296, night)
  if (base === "clearsky") return iconForCode(113, night)
  if (base === "fair" || base === "partlycloudy") return iconForCode(116, night)
  if (base === "cloudy") return iconForCode(119, night)
  if (base === "fog") return iconForCode(143, night)
  return iconForCode(119, night)
}

function iconForCode(code, night) {
  var c = parseInt(String(code || "0"), 10)
  switch (c) {
    case 113: return night ? "" : ""
    case 116: return night ? "" : ""
    case 119: case 122: return ""
    case 143: case 248: case 260: return night ? "\ue346" : "\ue313"
    case 176: case 263: case 353: return night ? "" : ""
    case 179: case 227: case 230: case 323: case 326: case 368: return night ? "" : ""
    case 182: case 185: case 281: case 284: case 311: case 314:
    case 317: case 320: case 350: case 362: case 365: case 374: case 377: return ""
    case 200: case 386: case 389: case 392: case 395: return ""
    case 266: case 293: case 296: case 299: case 302: case 305: case 308: case 356: case 359: return ""
    case 329: case 332: case 335: case 338: case 371: return ""
    default: return ""
  }
}

if (typeof module !== "undefined") {
  module.exports = {
    parseLocationFile: parseLocationFile,
    isAutoLocation: isAutoLocation,
    effectiveLocation: effectiveLocation,
    locationQuery: locationQuery,
    metForecastUrl: metForecastUrl,
    geocodingUrl: geocodingUrl,
    parseGeocodingResults: parseGeocodingResults,
    locationCommit: locationCommit,
    isFutureForecastDate: isFutureForecastDate,
    roundedTemp: roundedTemp,
    celsiusToFahrenheit: celsiusToFahrenheit,
    formatTemp: formatTemp,
    normalizedUnit: normalizedUnit,
    localeUsesImperial: localeUsesImperial,
    countryUsesImperial: countryUsesImperial,
    measurementLocale: measurementLocale,
    shouldUseImperial: shouldUseImperial,
    dayName: dayName,
    feelsLike: feelsLike,
    metCurrentCondition: metCurrentCondition,
    metForecastDays: metForecastDays,
    currentIcon: currentIcon,
    bareTempForDay: bareTempForDay,
    dayIcon: dayIcon,
    iconForMetSymbol: iconForMetSymbol,
    iconForCode: iconForCode,
    DEFAULT_LOCATION: DEFAULT_LOCATION
  }
}
