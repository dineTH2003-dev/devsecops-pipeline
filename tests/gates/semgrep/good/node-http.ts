// The safe form of the same lookup: a bound parameter. Must be accepted.
import type { IncomingMessage } from "node:http";

export function findQuote(db: { query(sql: string, values: unknown[]): unknown }, req: IncomingMessage) {
  const params = new URLSearchParams(req.url?.split("?")[1]);
  return db.query("SELECT price FROM quotes WHERE zone = $1", [params.get("zone")]);
}
