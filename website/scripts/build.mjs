import { access, cp, mkdir, rm } from "node:fs/promises";

await rm("dist", { recursive: true, force: true });
await mkdir("dist/client", { recursive: true });
await mkdir("dist/server", { recursive: true });

for (const entry of ["index.html", "styles.css", "script.js", "assets"]) {
  await cp(entry, `dist/client/${entry}`, { recursive: true });
}

try {
  await access("downloads");
  await cp("downloads", "dist/client/downloads", { recursive: true });
} catch {
  // Binary release downloads are optional in source checkouts.
}
await cp("worker/index.js", "dist/server/index.js");
