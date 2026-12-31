// Runs the compiled service as a real process: start, serve, stop cleanly.
// Not named *.test.ts because it needs `npm run build` first (see `npm run smoke`).
import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { createServer, type AddressInfo } from "node:net";
import { test } from "node:test";
import { fileURLToPath } from "node:url";

const main = fileURLToPath(new URL("../dist/main.js", import.meta.url));

async function freePort(): Promise<number> {
  const probe = createServer().listen(0);
  await once(probe, "listening");
  const { port } = probe.address() as AddressInfo;
  probe.close();
  await once(probe, "close");
  return port;
}

test("built service starts, answers and stops on SIGTERM", async (t) => {
  const port = await freePort();
  const child = spawn(process.execPath, [main], {
    env: { PORT: String(port) },
    stdio: ["ignore", "pipe", "inherit"],
  });
  t.after(() => child.kill("SIGKILL"));
  const exited = once(child, "exit");

  const [line] = await Promise.race([
    once(child.stdout, "data"),
    exited.then(() => assert.fail("service exited before it was ready")),
  ]);
  assert.match(String(line), new RegExp(`listening on port ${port}`));

  const res = await fetch(`http://127.0.0.1:${port}/healthz`);
  assert.deepEqual(await res.json(), { status: "ok" });

  child.kill("SIGTERM");
  assert.deepEqual(await exited, [0, null]);
});

test("built service refuses an invalid PORT", async () => {
  const child = spawn(process.execPath, [main], { env: { PORT: "80x" }, stdio: "ignore" });
  assert.deepEqual(await once(child, "exit"), [1, null]);
});
