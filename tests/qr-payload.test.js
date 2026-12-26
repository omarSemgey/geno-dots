const assert = require("node:assert/strict");
const qr = require("../workers/qrPayload.js");

function typeOf(raw) {
  return qr.classify(raw).type;
}

// classifier branches
assert.equal(typeOf("https://example.com/path"), "url");
assert.equal(typeOf("HTTP://example.com"), "url");
assert.equal(typeOf("WIFI:T:WPA;S:cafe;P:secret;;"), "wifi");
assert.equal(typeOf("otpauth://totp/GitHub:user?secret=JBSWY3DPEHPK3PXP"), "otp");
assert.equal(typeOf("mailto:user@example.com?subject=Hi"), "email");
assert.equal(typeOf("MATMSG:TO:user@example.com;SUB:Hi;;"), "email");
assert.equal(typeOf("geo:40.7128,-74.0060"), "geo");
assert.equal(typeOf("BEGIN:VCARD\nFN:Ada\nEND:VCARD"), "contact");
assert.equal(typeOf("MECARD:N:Doe;John;;"), "contact");
assert.equal(typeOf("BEGIN:VEVENT\nSUMMARY:Meeting\nEND:VEVENT"), "event");
assert.equal(typeOf("BEGIN:VCALENDAR\nBEGIN:VEVENT\nEND:VEVENT\nEND:VCALENDAR"), "event");

// Explicitly unhandled schemes fall through to uri or text.
assert.equal(typeOf("tel:+15551234"), "uri");
assert.equal(typeOf("sms:+15551234?body=hi"), "uri");
assert.equal(typeOf("smsto:+15551234"), "uri");
assert.equal(typeOf("bitcoin:bc1qexample"), "uri");
assert.equal(typeOf("ethereum:0xabc"), "uri");
assert.equal(typeOf("monero:44abc"), "uri");
assert.equal(typeOf("upi://pay?pa=x@y&am=10"), "uri");
assert.equal(typeOf("00020101021152040000"), "text");
assert.equal(typeOf("Note: hi"), "text");
assert.equal(typeOf("just some words"), "text");

// host extraction
assert.equal(qr.hostOf("https://google.com@evil.com/path"), "evil.com");
assert.equal(qr.hostOf("http://user:pass@sub.example.com:8080/x"), "sub.example.com");
assert.equal(qr.hostOf("https://example.com."), "example.com.");
assert.equal(qr.hostOf("http://[2001:db8::1]:8443/x"), "2001:db8::1");
assert.equal(qr.hostOf("https://xn--bcher-kva.example/x"), "xn--bcher-kva.example");
assert.equal(qr.isPunycode("xn--bcher-kva.example"), true);
assert.equal(qr.isPunycode("example.com"), false);
assert.equal(qr.isAllowedOpen("https://example.com"), true);
assert.equal(qr.isAllowedOpen("mailto:user@example.com"), true);
assert.equal(qr.isAllowedOpen("file:///etc/passwd"), false);
assert.equal(qr.isAllowedOpen("bitcoin:bc1qexample"), false);

// Wi-Fi fields split only on unescaped separators and unescape values.
const wifi = qr.parseWifi("WIFI:T:WPA2;S:caf\\;e\\:x;P:p\\;a\\\\ss\\,word;H:true;;");
assert.equal(wifi.ssid, "caf;e:x");
assert.equal(wifi.password, "p;a\\ss,word");
assert.equal(wifi.security, "WPA");
assert.equal(wifi.hidden, true);
assert.equal(qr.parseWifi("WIFI:T:nopass;S:Guest;;").security, "None");
assert.equal(qr.parseWifi("WIFI:T:nopass;S:Guest;;").password, "");
assert.equal(qr.parseWifi("WIFI:T:WEP;S:Old;P:key;;").security, "WEP");
assert.equal(qr.parseWifi("WIFI:T:WPA3;S:New;P:key;;").security, "WPA");

// OTP display fields never include the secret.
const otp = qr.parseOtp("otpauth://totp/GitHub:user%40example.com?secret=JBSWY3DPEHPK3PXP&issuer=GitHub");
assert.equal(otp.issuer, "GitHub");
assert.equal(otp.account, "user@example.com");
assert.equal(Object.prototype.hasOwnProperty.call(otp, "secret"), false);
assert.equal(JSON.stringify(otp).includes("JBSWY3DPEHPK3PXP"), false);

// Email, geo, contact and event parsers.
assert.deepEqual(qr.parseEmail("mailto:user@example.com?subject=Hello%20there"), {
  to: "user@example.com",
  subject: "Hello there"
});
assert.deepEqual(qr.parseEmail("MATMSG:TO:user@example.com;SUB:Hello;;"), {
  to: "user@example.com",
  subject: "Hello"
});
const geo = qr.parseGeo("geo:40.7128,-74.0060?q=NYC");
assert.equal(geo.valid, true);
assert.equal(geo.url.includes("mlat=40.7128"), true);
assert.equal(geo.url.includes("mlon=-74.006"), true);
assert.equal(qr.parseGeo("geo:91,0").valid, false);
assert.equal(qr.parseGeo("geo:abc,def").valid, false);
assert.equal(qr.parseGeo("geo:abc,def").url, "");
assert.equal(qr.parseContact("BEGIN:VCARD\nFN:Ada Lovelace\nORG:Analytical;Engine\nTEL:+1 555\nEMAIL:ada@example.com\nEND:VCARD").name, "Ada Lovelace");
assert.equal(qr.parseContact("MECARD:N:Doe\\;John;TEL:+1555;EMAIL:john@example.com;;").name, "Doe, John");
assert.equal(qr.parseEvent("BEGIN:VEVENT\nSUMMARY:Standup\nDTSTART:20260101T090000Z\nLOCATION:Room 1\nEND:VEVENT").summary, "Standup");

console.log("qr payload tests passed");
