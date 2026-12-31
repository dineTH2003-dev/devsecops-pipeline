// Deliberately vulnerable. Must be blocked by our own rule.
import type { IncomingMessage } from "node:http";

export function findQuote(db: { query(sql: string): unknown }, req: IncomingMessage) {
  const params = new URLSearchParams(req.url?.split("?")[1]);
  const zone = params.get("zone");
  return db.query("SELECT price FROM quotes WHERE zone = '" + zone + "'");
}
