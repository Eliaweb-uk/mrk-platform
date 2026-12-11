import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { test } from "node:test";

const source = new URL("../../Dnn.AdminExperience/ClientSide/Dnn.React.Common/src/PersianDatePicker/calendarUtils.js", import.meta.url);
const script = Buffer.from(readFileSync(source)).toString("base64");
const { addJalaliMonths, formatJalaliDate, parseJalaliDateTime, toGregorianDate } =
    await import("data:text/javascript;base64," + script);

test("Nowruz and the leap day round-trip as local calendar days", () => {
    assert.equal(formatJalaliDate(new Date(2025, 2, 21)), "1404/01/01");
    assert.equal(formatJalaliDate(new Date(2025, 2, 20)), "1403/12/30");
    assert.deepEqual(toGregorianDate(1404, 1, 1, new Date(2000, 0, 1)), new Date(2025, 2, 21));
    assert.equal(parseJalaliDateTime("1404/12/30"), null);
});

test("Persian digits and AM/PM preserve the selected wall-clock time", () => {
    assert.deepEqual(parseJalaliDateTime("۱۴۰۴/۰۱/۰۱ ۰۲:۳۰ ب.ظ"), new Date(2025, 2, 21, 14, 30));
    assert.deepEqual(parseJalaliDateTime("١٤٠٤/٠١/٠١ 12:01 AM"), new Date(2025, 2, 21, 0, 1));
    assert.equal(parseJalaliDateTime("۱۴۰۴/۰۱/۰۱ ۲۴:۳۰"), null);
});

test("changing month clamps the selected day to the destination month", () => {
    const lastDayOfSummer = toGregorianDate(1404, 6, 31);
    assert.equal(formatJalaliDate(addJalaliMonths(lastDayOfSummer, 1)), "1404/07/30");
});
