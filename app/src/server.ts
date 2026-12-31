import { createServer, type Server, type ServerResponse } from "node:http";
import { createQuote } from "./quote.ts";

function sendJson(
  res: ServerResponse,
  status: number,
  body: unknown,
  headers: Record<string, string> = {},
): void {
  res.writeHead(status, {
    "content-type": "application/json; charset=utf-8",
    "cache-control": "no-store",
    "x-content-type-options": "nosniff",
    ...headers,
  });
  res.end(JSON.stringify(body));
}

export function createApp(): Server {
  const server = createServer((req, res) => {
    // Split by hand: new URL() throws on some malformed request targets.
    const [path, ...rest] = (req.url ?? "/").split("?");
    const query = new URLSearchParams(rest.join("?"));

    if (path !== "/healthz" && path !== "/quote") {
      sendJson(res, 404, { error: "not found" });
      return;
    }
    if (req.method !== "GET" && req.method !== "HEAD") {
      sendJson(res, 405, { error: "method not allowed" }, { allow: "GET, HEAD" });
      return;
    }
    if (path === "/healthz") {
      sendJson(res, 200, { status: "ok" });
      return;
    }
    const result = createQuote(query.get("zone"), query.get("weightKg"));
    if (result.ok) sendJson(res, 200, result.quote);
    else sendJson(res, 400, { error: result.error });
  });
  // Bound how long a slow client can hold a connection.
  server.headersTimeout = 5_000;
  server.requestTimeout = 10_000;
  return server;
}
