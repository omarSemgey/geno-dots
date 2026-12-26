// Pure payload helpers for the omnibox QR scanner.
// No QML or shell globals: this file is also loaded directly by the Node tests.

function classify(raw) {
  var s = String(raw == null ? "" : raw).trim();
  if (/^https?:\/\//i.test(s)) return { type: "url", value: s };
  if (/^WIFI:/i.test(s)) return { type: "wifi", value: s };
  if (/^otpauth:\/\//i.test(s)) return { type: "otp", value: s };
  if (/^(mailto:|MATMSG:)/i.test(s)) return { type: "email", value: s };
  if (/^geo:/i.test(s)) return { type: "geo", value: s };
  if (/^BEGIN:VCARD|^MECARD:/i.test(s)) return { type: "contact", value: s };
  if (/^BEGIN:V(EVENT|CALENDAR)/i.test(s)) return { type: "event", value: s };
  if (/^[a-z][a-z0-9+.-]*:\S/i.test(s)) return { type: "uri", value: s };
  return { type: "text", value: s };
}

function unescapedIndexOf(text, delimiter) {
  var s = String(text == null ? "" : text);
  for (var i = 0; i < s.length; i++) {
    if (s[i] === "\\") {
      i++;
      continue;
    }
    if (s[i] === delimiter)
      return i;
  }
  return -1;
}

function splitEscaped(text, delimiter) {
  var s = String(text == null ? "" : text);
  var out = [];
  var current = "";
  for (var i = 0; i < s.length; i++) {
    if (s[i] === "\\" && i + 1 < s.length) {
      current += s[i] + s[i + 1];
      i++;
      continue;
    }
    if (s[i] === delimiter) {
      out.push(current);
      current = "";
      continue;
    }
    current += s[i];
  }
  out.push(current);
  return out;
}

function unescapeQr(value) {
  return String(value == null ? "" : value).replace(/\\([\\;,:])/g, "$1");
}

function decodeQr(value) {
  var s = String(value == null ? "" : value).replace(/\+/g, " ");
  try {
    return decodeURIComponent(s);
  } catch (e) {
    return s;
  }
}

function hostOf(raw) {
  var s = String(raw == null ? "" : raw).trim();
  var match = s.match(/^[a-z][a-z0-9+.-]*:\/\/([^/?#]*)/i);
  if (!match)
    return "";
  var authority = match[1];
  // The last @ wins: https://google.com@evil.com is evil.com.
  var at = authority.lastIndexOf("@");
  if (at >= 0)
    authority = authority.slice(at + 1);
  var ipv6 = authority.match(/^\[([^\]]+)\]/);
  if (ipv6)
    return ipv6[1];
  var colon = authority.lastIndexOf(":");
  if (colon >= 0 && /^\d+$/.test(authority.slice(colon + 1)))
    authority = authority.slice(0, colon);
  return authority;
}

function isPunycode(host) {
  return /xn--/i.test(String(host == null ? "" : host));
}

function isAllowedOpen(raw) {
  return /^(https?:\/\/|mailto:)/i.test(String(raw == null ? "" : raw).trim());
}

function parseWifi(raw) {
  var s = String(raw == null ? "" : raw).trim().replace(/^WIFI:/i, "");
  var parts = splitEscaped(s, ";");
  var fields = {};
  for (var i = 0; i < parts.length; i++) {
    var at = unescapedIndexOf(parts[i], ":");
    if (at < 0)
      continue;
    var key = parts[i].slice(0, at).toUpperCase();
    var value = unescapeQr(parts[i].slice(at + 1));
    fields[key] = value;
  }
  var auth = String(fields.T || "").toUpperCase();
  var security = auth.length === 0 || auth === "NOPASS" ? "None" : auth === "WEP" ? "WEP" : "WPA";
  return {
    ssid: String(fields.S || ""),
    password: String(fields.P || ""),
    auth: auth,
    security: security,
    hidden: /^TRUE$/i.test(String(fields.H || ""))
  };
}

function parseOtp(raw) {
  var s = String(raw == null ? "" : raw).trim();
  var queryAt = s.indexOf("?");
  var path = queryAt >= 0 ? s.slice(0, queryAt) : s;
  var query = queryAt >= 0 ? s.slice(queryAt + 1) : "";
  var params = {};
  var pairs = query.split("&");
  for (var i = 0; i < pairs.length; i++) {
    var at = pairs[i].indexOf("=");
    if (at < 0)
      continue;
    params[pairs[i].slice(0, at).toLowerCase()] = pairs[i].slice(at + 1);
  }
  var label = path.replace(/^otpauth:\/\/[^/]+\/?/i, "");
  var slash = label.indexOf("/");
  if (slash >= 0)
    label = label.slice(slash + 1);
  var colon = label.indexOf(":");
  var account = colon >= 0 ? label.slice(colon + 1) : label;
  var issuer = params.issuer || (colon >= 0 ? label.slice(0, colon) : "");
  // Deliberately no secret field: the secret must never reach the view.
  return {
    issuer: decodeQr(issuer),
    account: decodeQr(account)
  };
}

function parseEmail(raw) {
  var s = String(raw == null ? "" : raw).trim();
  if (/^mailto:/i.test(s)) {
    var body = s.replace(/^mailto:/i, "");
    var queryAt = body.indexOf("?");
    var to = queryAt >= 0 ? body.slice(0, queryAt) : body;
    var query = queryAt >= 0 ? body.slice(queryAt + 1) : "";
    var subject = "";
    var pairs = query.split("&");
    for (var i = 0; i < pairs.length; i++) {
      var at = pairs[i].indexOf("=");
      if (at >= 0 && pairs[i].slice(0, at).toLowerCase() === "subject")
        subject = pairs[i].slice(at + 1);
    }
    return { to: decodeQr(to), subject: decodeQr(subject) };
  }
  if (/^MATMSG:/i.test(s)) {
    var parts = splitEscaped(s.replace(/^MATMSG:/i, ""), ";");
    var values = {};
    for (var j = 0; j < parts.length; j++) {
      var colon = unescapedIndexOf(parts[j], ":");
      if (colon < 0)
        continue;
      values[parts[j].slice(0, colon).toUpperCase()] = unescapeQr(parts[j].slice(colon + 1));
    }
    return { to: String(values.TO || ""), subject: String(values.SUB || "") };
  }
  return { to: "", subject: "" };
}

function parseGeo(raw) {
  var s = String(raw == null ? "" : raw).trim().replace(/^geo:/i, "");
  var body = s.split(/[?;]/)[0];
  var pair = body.split(",");
  var latText = String(pair[0] || "");
  var lonText = String(pair[1] || "");
  var lat = Number(latText);
  var lon = Number(lonText);
  var valid = latText.length > 0 && lonText.length > 0 && isFinite(lat) && isFinite(lon) && lat >= -90 && lat <= 90 && lon >= -180 && lon <= 180;
  var url = "";
  if (valid) {
    url = "https://www.openstreetmap.org/?mlat=" + encodeURIComponent(String(lat)) + "&mlon=" + encodeURIComponent(String(lon)) + "#map=15/" + encodeURIComponent(String(lat)) + "/" + encodeURIComponent(String(lon));
  }
  return { latitude: latText, longitude: lonText, valid: valid, url: url };
}

function parseContact(raw) {
  var s = String(raw == null ? "" : raw).trim();
  if (/^MECARD:/i.test(s)) {
    var parts = splitEscaped(s.replace(/^MECARD:/i, ""), ";");
    var values = {};
    for (var i = 0; i < parts.length; i++) {
      var at = unescapedIndexOf(parts[i], ":");
      if (at < 0)
        continue;
      values[parts[i].slice(0, at).toUpperCase()] = unescapeQr(parts[i].slice(at + 1));
    }
    var name = String(values.N || "").replace(/;/g, ", ");
    return {
      name: name,
      org: String(values.ORG || ""),
      phone: String(values.TEL || ""),
      email: String(values.EMAIL || "")
    };
  }
  var out = { name: "", org: "", phone: "", email: "" };
  var lines = s.split(/\r?\n/);
  for (var j = 0; j < lines.length; j++) {
    var colon = lines[j].indexOf(":");
    if (colon < 0)
      continue;
    var key = lines[j].slice(0, colon).split(";")[0].toUpperCase();
    var value = lines[j].slice(colon + 1).trim();
    if (key === "FN" && !out.name)
      out.name = value;
    else if (key === "N" && !out.name)
      out.name = value.replace(/;/g, ", ");
    else if (key === "ORG" && !out.org)
      out.org = value.replace(/;/g, " ");
    else if (key === "TEL" && !out.phone)
      out.phone = value;
    else if (key === "EMAIL" && !out.email)
      out.email = value;
  }
  return out;
}

function parseEvent(raw) {
  var out = { summary: "", start: "", end: "", location: "" };
  var lines = String(raw == null ? "" : raw).split(/\r?\n/);
  for (var i = 0; i < lines.length; i++) {
    var colon = lines[i].indexOf(":");
    if (colon < 0)
      continue;
    var key = lines[i].slice(0, colon).split(";")[0].toUpperCase();
    var value = lines[i].slice(colon + 1).trim();
    if (key === "SUMMARY" && !out.summary)
      out.summary = value;
    else if (key === "DTSTART" && !out.start)
      out.start = value;
    else if (key === "DTEND" && !out.end)
      out.end = value;
    else if (key === "LOCATION" && !out.location)
      out.location = value;
  }
  return out;
}

if (typeof module !== "undefined" && module && module.exports) {
  module.exports = {
    classify: classify,
    hostOf: hostOf,
    isPunycode: isPunycode,
    isAllowedOpen: isAllowedOpen,
    parseWifi: parseWifi,
    parseOtp: parseOtp,
    parseEmail: parseEmail,
    parseGeo: parseGeo,
    parseContact: parseContact,
    parseEvent: parseEvent
  };
}
