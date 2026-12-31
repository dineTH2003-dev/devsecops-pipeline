/** Shipping quote rules. Prices are whole cents, so there is no rounding drift. */

export const ZONES = ["domestic", "regional", "international"] as const;
export type Zone = (typeof ZONES)[number];

const BASE_CENTS: Record<Zone, number> = { domestic: 500, regional: 1200, international: 2500 };
const PER_KG_CENTS: Record<Zone, number> = { domestic: 100, regional: 250, international: 600 };

export const MAX_WEIGHT_KG = 1000;

export type Quote = { zone: Zone; weightKg: number; priceCents: number };
export type QuoteResult = { ok: true; quote: Quote } | { ok: false; error: string };

function isZone(value: string): value is Zone {
  return (ZONES as readonly string[]).includes(value);
}

/** Validates untrusted query values and prices them. Each started kilogram is charged. */
export function createQuote(zone: string | null, weight: string | null): QuoteResult {
  if (zone === null || !isZone(zone)) {
    return { ok: false, error: `zone must be one of: ${ZONES.join(", ")}` };
  }
  // Allow-list the format: Number() alone also accepts "", "0x10" and "1e3".
  if (weight === null || !/^\d{1,4}(\.\d{1,3})?$/.test(weight)) {
    return { ok: false, error: "weightKg must be a decimal number such as 2.5" };
  }
  const weightKg = Number(weight);
  if (weightKg <= 0 || weightKg > MAX_WEIGHT_KG) {
    return { ok: false, error: `weightKg must be above 0 and at most ${MAX_WEIGHT_KG}` };
  }
  const priceCents = BASE_CENTS[zone] + Math.ceil(weightKg) * PER_KG_CENTS[zone];
  return { ok: true, quote: { zone, weightKg, priceCents } };
}
