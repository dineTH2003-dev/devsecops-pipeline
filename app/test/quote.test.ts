import assert from "node:assert/strict";
import { test } from "node:test";
import { createQuote } from "../src/quote.ts";

for (const [zone, weight, priceCents] of [
  ["domestic", "1", 600],
  ["domestic", "2.1", 800],
  ["regional", "2", 1700],
  ["international", "0.5", 3100],
  ["domestic", "1000", 100_500],
] as const) {
  test(`prices ${weight} kg ${zone}`, () => {
    assert.deepEqual(createQuote(zone, weight), {
      ok: true,
      quote: { zone, weightKg: Number(weight), priceCents },
    });
  });
}

for (const zone of [null, "", "moon", "constructor", "Domestic"]) {
  test(`rejects zone ${JSON.stringify(zone)}`, () => {
    const result = createQuote(zone, "1");
    assert.ok(!result.ok);
    assert.match(result.error, /^zone must be/);
  });
}

for (const weight of [null, "", " ", "0", "-1", "1e3", "0x10", "NaN", "Infinity", "1000.1", "99999"]) {
  test(`rejects weight ${JSON.stringify(weight)}`, () => {
    const result = createQuote("domestic", weight);
    assert.ok(!result.ok);
    assert.match(result.error, /^weightKg must be/);
  });
}
