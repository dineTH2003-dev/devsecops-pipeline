import { createApp } from "./server.ts";

const rawPort = process.env["PORT"] ?? "8080";
const port = Number(rawPort);
if (!/^\d+$/.test(rawPort) || port < 1 || port > 65_535) {
  console.error("PORT must be a whole number from 1 to 65535");
  process.exit(1);
}

const server = createApp();
server.on("error", (error) => {
  console.error(`server error: ${error.message}`);
  process.exit(1);
});
server.listen(port, () => console.log(`listening on port ${port}`));

// Kubernetes sends SIGTERM and waits 30 s by default before killing the pod.
for (const signal of ["SIGTERM", "SIGINT"] as const) {
  process.once(signal, () => {
    console.log(`${signal} received, shutting down`);
    server.close(() => process.exit(0));
    setTimeout(() => process.exit(1), 10_000).unref();
  });
}
