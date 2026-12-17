// Serves a real .ics calendar file for one night, e.g. /api/ics?night=3
// iPhone Safari opens this straight into the "Add to Calendar" screen.
const SUPABASE_URL = "https://lazhhcwozcbmslyofcsp.supabase.co";
const SUPABASE_KEY = "sb_publishable_0ghYa9cSjd3cumUUhpLZYQ_yojFi_xl"; // public key, same one the page uses
const TZ = "America/Chicago";
const DROP_START = "17:00", DROP_END = "18:30";
const TITLE = "Bring dinner for Baby Poppy's family";
const BLOCKED = ["2026-12-24", "2026-12-25", "2026-12-31"]; // keep in sync with blockedDates in index.html
const NOTE = "Disposable containers mean no dishes to return. Send a quick text when you drop off.";

async function get(path) {
  const r = await fetch(`${SUPABASE_URL}/rest/v1/${path}`, { headers: { apikey: SUPABASE_KEY } });
  if (!r.ok) throw new Error(`Supabase ${r.status}`);
  return r.json();
}

// Local wall-clock time in TZ -> UTC "YYYYMMDDTHHMMSSZ"
function toUtc(ymd, hm) {
  const [y, m, d] = ymd.split("-").map(Number), [h, mi] = hm.split(":").map(Number);
  const guess = new Date(Date.UTC(y, m - 1, d, h, mi));
  const name = new Intl.DateTimeFormat("en-US", { timeZone: TZ, timeZoneName: "shortOffset" })
    .formatToParts(guess).find(p => p.type === "timeZoneName").value;            // e.g. "GMT-6"
  const mt = name.match(/GMT([+-])(\d+)(?::(\d+))?/);
  const offMin = mt ? (mt[1] === "-" ? -1 : 1) * (Number(mt[2]) * 60 + Number(mt[3] || 0)) : 0;
  return new Date(guess.getTime() - offMin * 60000).toISOString().replace(/[-:]/g, "").replace(/\.\d{3}/, "");
}

function addDays(ymd, n) {
  const [y, m, d] = ymd.split("-").map(Number), dt = new Date(Date.UTC(y, m - 1, d + n));
  return dt.toISOString().slice(0, 10);
}

const esc = (s) => String(s).replace(/\\/g, "\\\\").replace(/[,;]/g, (c) => "\\" + c).replace(/\r?\n/g, "\\n");

module.exports = async (req, res) => {
  try {
    const night = parseInt(req.query.night, 10);
    if (!(night >= 1 && night <= 60)) return res.status(400).send("Missing night number.");
    const [settings, rows] = await Promise.all([
      get("settings?select=homecoming&id=eq.1"),
      get(`signups?select=night,name,meal&night=eq.${night}`),
    ]);
    const home = settings[0] && settings[0].homecoming;
    if (!home) return res.status(200).setHeader("Content-Type", "text/plain; charset=utf-8")
      .send("Poppy isn't home yet, so the exact date isn't set. Ashlan will text you once it is!");
    let day = home, count = 0;
    for (let i = 0; i < 400; i++, day = addDays(day, 1)) if (!BLOCKED.includes(day) && ++count === night) break;
    const meal = rows[0] ? rows[0].meal : "";
    const ics = [
      "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//PoppyMealTrain//EN", "CALSCALE:GREGORIAN", "METHOD:PUBLISH",
      "BEGIN:VEVENT",
      `UID:poppy-night-${night}-${day}@poppy-meal-train`,
      `DTSTAMP:${new Date().toISOString().replace(/[-:]/g, "").replace(/\.\d{3}/, "")}`,
      `DTSTART:${toUtc(day, DROP_START)}`,
      `DTEND:${toUtc(day, DROP_END)}`,
      `SUMMARY:${esc(TITLE)}`,
      `DESCRIPTION:${esc((meal ? "Bringing: " + meal + "\n" : "") + NOTE)}`,
      "BEGIN:VALARM", "TRIGGER:-PT3H", "ACTION:DISPLAY", "DESCRIPTION:Meal drop-off today", "END:VALARM",
      "END:VEVENT", "END:VCALENDAR", "",
    ].join("\r\n");
    res.setHeader("Content-Type", "text/calendar; charset=utf-8");
    res.setHeader("Content-Disposition", `inline; filename="poppy-night-${night}.ics"`);
    res.setHeader("Cache-Control", "no-store");
    res.status(200).send(ics);
  } catch (e) {
    res.status(500).send("Couldn't make the calendar event. Please try again in a minute.");
  }
};
