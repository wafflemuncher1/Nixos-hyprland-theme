.pragma library
// ╔══════════════════════════════════════════════════════════════════╗
// ║  Sakura Search: the smart bits                                   ║
// ║  Math (safe parser, no eval), unit conversion, world clock       ║
// ║  lookup and coin matching. Pure functions, no side effects.      ║
// ╚══════════════════════════════════════════════════════════════════╝

// ---------------------------------------------------------------- math
var FUNCS = {
    sin: 1, cos: 1, tan: 1, asin: 1, acos: 1, atan: 1,
    sinh: 1, cosh: 1, tanh: 1,
    sqrt: 1, cbrt: 1, ln: 1, log: 1, log2: 1, exp: 1,
    abs: 1, round: 1, floor: 1, ceil: 1
};
var CONSTS = { pi: Math.PI, "π": Math.PI, e: Math.E, tau: 2 * Math.PI, phi: (1 + Math.sqrt(5)) / 2 };

function tokenize(src) {
    var s = String(src).toLowerCase()
        .replace(/(\d)\s*x\s*(?=[\d(])/g, "$1*")
        .replace(/×/g, "*").replace(/÷/g, "/").replace(/−/g, "-").replace(/\*\*/g, "^")
        .replace(/√/g, "sqrt").replace(/,/g, "");
    var out = [], i = 0;
    while (i < s.length) {
        var c = s[i];
        if (c === " ") { i++; continue; }
        if (/[0-9.]/.test(c)) {
            var j = i; while (j < s.length && /[0-9.]/.test(s[j])) j++;
            if (j < s.length && s[j] === "e" && /[-+0-9]/.test(s[j + 1] || "") && !/[a-z]/.test(s[j + 2] || "")) {
                j++; if (/[-+]/.test(s[j])) j++; while (j < s.length && /[0-9]/.test(s[j])) j++;
            }
            var num = Number(s.slice(i, j));
            if (isNaN(num)) return null;
            out.push({ t: "num", v: num }); i = j; continue;
        }
        if (/[a-zπ]/.test(c)) {
            var k = i; while (k < s.length && /[a-zπ0-9]/.test(s[k])) k++;
            var w = s.slice(i, k);
            if (FUNCS[w]) out.push({ t: "fn", v: w });
            else if (CONSTS[w] !== undefined) out.push({ t: "num", v: CONSTS[w] });
            else return null;
            i = k; continue;
        }
        if ("+-*/^%!()".indexOf(c) !== -1) { out.push({ t: "op", v: c }); i++; continue; }
        return null;
    }
    // implicit multiplication: 2pi, 2(3), (1)(2), 3sin(x), pi e
    var res = [];
    for (var n = 0; n < out.length; n++) {
        var a = res[res.length - 1], b = out[n];
        var aEnds = a && (a.t === "num" || (a.t === "op" && (a.v === ")" || a.v === "!")));
        var bStarts = b.t === "num" || b.t === "fn" || (b.t === "op" && b.v === "(");
        if (aEnds && bStarts) res.push({ t: "op", v: "*" });
        res.push(b);
    }
    return res;
}

// recursive descent: expr = term (+|- term)*; term = power (*|/|% power)*;
// power = unary (^ power)?; unary = -unary | postfix; postfix = primary !*
function evaluate(src, degrees) {
    var toks = tokenize(src);
    if (!toks || toks.length === 0) return null;
    var p = 0;
    function peek() { return toks[p]; }
    function isOp(v) { var t = toks[p]; return t && t.t === "op" && t.v === v; }
    function trig(fn, x) {
        var r = degrees ? x * Math.PI / 180 : x;
        if (fn === "sin") return Math.sin(r);
        if (fn === "cos") return Math.cos(r);
        return Math.tan(r);
    }
    function apply(fn, x) {
        switch (fn) {
        case "sin": case "cos": case "tan": return trig(fn, x);
        case "asin": case "acos": case "atan":
            var v = fn === "asin" ? Math.asin(x) : (fn === "acos" ? Math.acos(x) : Math.atan(x));
            return degrees ? v * 180 / Math.PI : v;
        case "sinh": return Math.sinh(x);
        case "cosh": return Math.cosh(x);
        case "tanh": return Math.tanh(x);
        case "sqrt": return Math.sqrt(x);
        case "cbrt": return Math.cbrt(x);
        case "ln": return Math.log(x);
        case "log": return Math.log10(x);
        case "log2": return Math.log2(x);
        case "exp": return Math.exp(x);
        case "abs": return Math.abs(x);
        case "round": return Math.round(x);
        case "floor": return Math.floor(x);
        case "ceil": return Math.ceil(x);
        }
        throw "fn";
    }
    function fact(n) {
        if (n < 0 || n !== Math.floor(n) || n > 170) throw "fact";
        var r = 1; for (var i = 2; i <= n; i++) r *= i; return r;
    }
    function expr() {
        var v = term();
        while (isOp("+") || isOp("-")) { var o = toks[p++].v; var r = term(); v = o === "+" ? v + r : v - r; }
        return v;
    }
    function term() {
        var v = unary();
        while (isOp("*") || isOp("/") || isOp("%")) {
            var o = toks[p++].v;
            // "50%" on its own (end or before +-) means percent
            if (o === "%" && (!peek() || isOp("+") || isOp("-") || isOp(")"))) { v = v / 100; continue; }
            var r = unary();
            v = o === "*" ? v * r : (o === "/" ? v / r : v % r);
        }
        return v;
    }
    // -5^2 is -(5^2) like on a calculator; 2^-1 works too
    function unary() {
        if (isOp("-")) { p++; return -unary(); }
        if (isOp("+")) { p++; return unary(); }
        return power();
    }
    function power() {
        var b = postfix();
        if (isOp("^")) { p++; return Math.pow(b, unary()); }
        return b;
    }
    function postfix() {
        var v = primary();
        while (isOp("!")) { p++; v = fact(v); }
        return v;
    }
    function primary() {
        var t = toks[p];
        if (!t) throw "eof";
        if (t.t === "num") { p++; return t.v; }
        if (t.t === "fn") {
            p++;
            if (isOp("(")) { p++; var a = expr(); if (!isOp(")")) throw ")"; p++; return apply(t.v, a); }
            return apply(t.v, unary());   // sin 30
        }
        if (isOp("(")) { p++; var v = expr(); if (!isOp(")")) throw ")"; p++; return v; }
        throw "bad";
    }
    try {
        var val = expr();
        if (p !== toks.length) return null;
        if (typeof val !== "number" || isNaN(val)) return null;
        return val;
    } catch (e) {
        return null;
    }
}

function formatNumber(v) {
    if (!isFinite(v)) return v > 0 ? "∞" : (v < 0 ? "-∞" : "undefined");
    if (v !== 0 && (Math.abs(v) >= 1e15 || Math.abs(v) < 1e-9)) return v.toExponential(8).replace(/\.?0+e/, "e");
    var r = Math.round(v * 1e10) / 1e10;
    var parts = String(r).split(".");
    parts[0] = parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ",");
    return parts.join(".");
}

// worth showing as math? (has an operator or function, not just "42")
function looksLikeMath(q) {
    var s = String(q).trim().toLowerCase();
    if (s === "" || !/[0-9π]|pi|\be\b/.test(s)) return false;
    if (!/^[0-9a-zπ.,\s+\-−*\/×÷^%!()√]+$/.test(s)) return false;
    if (/\d\s*x\s*[\d(]/.test(s)) return true;
    return /[+\-−*\/×÷^%!√(]|sqrt|sin|cos|tan|log|ln|exp|abs|pi|π/.test(s.replace(/^-/, ""));
}

// ---------------------------------------------------------------- units
var UNITS = {
    // length (meters)
    mm: ["length", 0.001], cm: ["length", 0.01], m: ["length", 1], km: ["length", 1000],
    in: ["length", 0.0254], inch: ["length", 0.0254], inches: ["length", 0.0254],
    ft: ["length", 0.3048], foot: ["length", 0.3048], feet: ["length", 0.3048],
    yd: ["length", 0.9144], yard: ["length", 0.9144], yards: ["length", 0.9144],
    mi: ["length", 1609.344], mile: ["length", 1609.344], miles: ["length", 1609.344],
    meter: ["length", 1], meters: ["length", 1], kilometer: ["length", 1000], kilometers: ["length", 1000],
    centimeter: ["length", 0.01], centimeters: ["length", 0.01],
    // mass (grams)
    mg: ["mass", 0.001], g: ["mass", 1], gram: ["mass", 1], grams: ["mass", 1], kg: ["mass", 1000],
    kilo: ["mass", 1000], kilos: ["mass", 1000], kilogram: ["mass", 1000], kilograms: ["mass", 1000],
    lb: ["mass", 453.59237], lbs: ["mass", 453.59237], pound: ["mass", 453.59237], pounds: ["mass", 453.59237],
    oz: ["mass", 28.349523125], ounce: ["mass", 28.349523125], ounces: ["mass", 28.349523125],
    ton: ["mass", 907184.74], tons: ["mass", 907184.74], tonne: ["mass", 1e6], tonnes: ["mass", 1e6],
    // volume (liters)
    ml: ["volume", 0.001], l: ["volume", 1], liter: ["volume", 1], liters: ["volume", 1], litre: ["volume", 1],
    gal: ["volume", 3.785411784], gallon: ["volume", 3.785411784], gallons: ["volume", 3.785411784],
    qt: ["volume", 0.946352946], quart: ["volume", 0.946352946], pt: ["volume", 0.473176473], pint: ["volume", 0.473176473],
    cup: ["volume", 0.2365882365], cups: ["volume", 0.2365882365], floz: ["volume", 0.0295735295625],
    tbsp: ["volume", 0.01478676478125], tsp: ["volume", 0.00492892159375],
    // data (bytes)
    b: ["data", 1], byte: ["data", 1], bytes: ["data", 1], kb: ["data", 1e3], mb: ["data", 1e6], gb: ["data", 1e9], tb: ["data", 1e12],
    kib: ["data", 1024], mib: ["data", 1048576], gib: ["data", 1073741824], tib: ["data", 1099511627776],
    // time (seconds)
    ms: ["time", 0.001], s: ["time", 1], sec: ["time", 1], secs: ["time", 1], second: ["time", 1], seconds: ["time", 1],
    min: ["time", 60], mins: ["time", 60], minute: ["time", 60], minutes: ["time", 60],
    h: ["time", 3600], hr: ["time", 3600], hrs: ["time", 3600], hour: ["time", 3600], hours: ["time", 3600],
    day: ["time", 86400], days: ["time", 86400], week: ["time", 604800], weeks: ["time", 604800],
    year: ["time", 31557600], years: ["time", 31557600],
    // speed (m/s)
    mph: ["speed", 0.44704], kph: ["speed", 1 / 3.6], kmh: ["speed", 1 / 3.6], "km/h": ["speed", 1 / 3.6], "m/s": ["speed", 1],
    knot: ["speed", 0.514444], knots: ["speed", 0.514444],
    // temperature (special)
    c: ["temp", 0], "°c": ["temp", 0], celsius: ["temp", 0], f: ["temp", 0], "°f": ["temp", 0], fahrenheit: ["temp", 0],
    k: ["temp", 0], kelvin: ["temp", 0]
};
var PRETTY = { b: "B", kb: "KB", mb: "MB", gb: "GB", tb: "TB", kib: "KiB", mib: "MiB", gib: "GiB", tib: "TiB",
               kmh: "km/h", kph: "km/h", l: "L", ml: "mL", floz: "fl oz" };
function pretty(u) { return PRETTY[u] || u; }

function tempName(u) { u = u.replace("°", ""); return u[0]; }
function toC(v, u) { var n = tempName(u); return n === "c" ? v : (n === "f" ? (v - 32) * 5 / 9 : v - 273.15); }
function fromC(v, u) { var n = tempName(u); return n === "c" ? v : (n === "f" ? v * 9 / 5 + 32 : v + 273.15); }
function tempLabel(u) { var n = tempName(u); return n === "c" ? "°C" : (n === "f" ? "°F" : "K"); }

// "5 km in miles", "72f to c", "1.5 gb in mb"
function convert(q) {
    var m = String(q).trim().toLowerCase().match(/^(-?[\d.,]+)\s*([a-z°/]+)\s+(?:to|in|as|=)\s+([a-z°/]+)$/);
    if (!m) return null;
    var v = Number(m[1].replace(/,/g, "")), a = UNITS[m[2]], b = UNITS[m[3]];
    if (isNaN(v) || !a || !b || a[0] !== b[0]) return null;
    var out, label;
    if (a[0] === "temp") { out = fromC(toC(v, m[2]), m[3]); label = tempLabel(m[3]); }
    else { out = v * a[1] / b[1]; label = pretty(m[3]); }
    var shown = Math.abs(out) >= 0.01 || out === 0 ? formatNumber(Math.round(out * 1e4) / 1e4) : formatNumber(out);
    return { value: shown, text: shown + " " + label, from: m[1] + " " + (a[0] === "temp" ? tempLabel(m[2]) : pretty(m[2])) };
}

// ---------------------------------------------------------------- world clock
var CITIES = {
    "new york": "America/New_York", nyc: "America/New_York", louisville: "America/Kentucky/Louisville",
    chicago: "America/Chicago", denver: "America/Denver", "los angeles": "America/Los_Angeles", la: "America/Los_Angeles",
    "san francisco": "America/Los_Angeles", seattle: "America/Los_Angeles", miami: "America/New_York",
    toronto: "America/Toronto", vancouver: "America/Vancouver", "mexico city": "America/Mexico_City",
    "sao paulo": "America/Sao_Paulo", "buenos aires": "America/Argentina/Buenos_Aires",
    london: "Europe/London", dublin: "Europe/Dublin", paris: "Europe/Paris", berlin: "Europe/Berlin",
    madrid: "Europe/Madrid", rome: "Europe/Rome", amsterdam: "Europe/Amsterdam", zurich: "Europe/Zurich",
    stockholm: "Europe/Stockholm", kyiv: "Europe/Kyiv", kiev: "Europe/Kyiv", moscow: "Europe/Moscow",
    istanbul: "Europe/Istanbul", dubai: "Asia/Dubai", mumbai: "Asia/Kolkata", delhi: "Asia/Kolkata", india: "Asia/Kolkata",
    bangkok: "Asia/Bangkok", singapore: "Asia/Singapore", "hong kong": "Asia/Hong_Kong", shanghai: "Asia/Shanghai",
    beijing: "Asia/Shanghai", seoul: "Asia/Seoul", tokyo: "Asia/Tokyo", japan: "Asia/Tokyo", sydney: "Australia/Sydney",
    melbourne: "Australia/Melbourne", auckland: "Pacific/Auckland", honolulu: "Pacific/Honolulu", hawaii: "Pacific/Honolulu",
    cairo: "Africa/Cairo", lagos: "Africa/Lagos", johannesburg: "Africa/Johannesburg", utc: "UTC", gmt: "UTC"
};
// "time in tokyo", "tokyo time" -> {city, tz}
function timeQuery(q) {
    var s = String(q).trim().toLowerCase().replace(/[?]/g, "");
    var m = s.match(/^(?:what(?:'s| is) the )?time (?:in |at )?(.+)$/) || s.match(/^(.+?) time$/);
    if (!m) return null;
    var city = m[1].trim();
    if (!CITIES[city]) return null;
    return { city: city.replace(/\b\w/g, function (c) { return c.toUpperCase(); }), tz: CITIES[city] };
}

// ---------------------------------------------------------------- coins
// coins: [{id, symbol, name, price, ch24h, sym}]
function coinMatch(q, coins) {
    var s = String(q).trim().toLowerCase().replace(/\s+(price|usd|value)$/, "").replace(/^price (of )?/, "");
    if (s.length < 2 || !coins) return null;
    for (var i = 0; i < coins.length; i++) {
        var c = coins[i];
        if (s === String(c.symbol).toLowerCase() || s === String(c.name).toLowerCase() || s === String(c.id).toLowerCase()) return c;
    }
    return null;
}

if (typeof module !== "undefined") module.exports = { evaluate: evaluate, formatNumber: formatNumber, looksLikeMath: looksLikeMath, convert: convert, timeQuery: timeQuery, coinMatch: coinMatch };
