import assert from "node:assert/strict";
import { once } from "node:events";
import { request } from "node:http";
import type { AddressInfo } from "node:net";
import { after, before, test } from "node:test";
import { createApp } from "../src/server.ts";

const server = createApp();
let port = 0;

before(async () => {
  server.listen(0, "127.0.0.1"); // Port 0: any free port, so tests never clash.
  await once(server, "listening");
  port = (server.address() as AddressInfo).port;
});
after(() => {
  server.close();
  server.closeAllConnections();
});

const get = (path: string, init?: RequestInit) => fetch(`http://127.0.0.1:${port}${path}`, init);

test("GET /healthz reports ok with safe headers", async () => {
  const res = await get("/healthz");
  assert.equal(res.status, 200);
  assert.equal(res.headers.get("x-content-type-options"), "nosniff");
  assert.deepEqual(await res.json(), { status: "ok" });
});

test("GET /quote returns a price", async () => {
  const res = await get("/quote?zone=regional&weightKg=2");
  assert.equal(res.status, 200);
  assert.deepEqual(await res.json(), { zone: "regional", weightKg: 2, priceCents: 1700 });
});

test("GET /quote rejects bad input without echoing it", async () => {
  const res = await get("/quote?zone=%3Cscript%3E&weightKg=1");
  assert.equal(res.status, 400);
  assert.doesNotMatch(await res.text(), /script/);
});

test("unknown paths return 404", async () => {
  const res = await get("/admin");
  assert.equal(res.status, 404);
  await res.body?.cancel();
});

test("other methods return 405", async () => {
  const res = await get("/quote", { method: "POST" });
  assert.equal(res.status, 405);
  assert.equal(res.headers.get("allow"), "GET, HEAD");
  await res.body?.cancel();
});

test("a malformed request target does not crash the server", async () => {
  const req = request({ host: "127.0.0.1", port, path: "//:bad:url" });
  req.end();
  const [res] = await once(req, "response");
  assert.equal(res.statusCode, 404);
  res.resume();
  assert.equal((await get("/healthz")).status, 200);
});
