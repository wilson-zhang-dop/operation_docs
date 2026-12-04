import { cp, mkdir, readdir, rm } from "node:fs/promises";
import { spawn, spawnSync } from "node:child_process";
import { join } from "node:path";

const appRoot = process.cwd();
const sourceRoot = process.env.CONTENT_SOURCE ?? "/content";
const targetRoot = join(appRoot, "content");

let contentEntries;
try {
  contentEntries = await readdir(sourceRoot, { withFileTypes: true });
} catch {
  console.error(`Content volume not found at ${sourceRoot}. Mount a directory containing notes/.`);
  process.exit(1);
}

for (const requiredDirectory of ["notes"]) {
  const entry = contentEntries.find((item) => item.name === requiredDirectory && item.isDirectory());
  if (!entry) {
    console.error(`Content volume is missing required directory: ${requiredDirectory}/`);
    process.exit(1);
  }
}

await rm(targetRoot, { recursive: true, force: true });
await mkdir(targetRoot, { recursive: true });

for (const entry of contentEntries) {
  if (!entry.isDirectory() && entry.name.startsWith(".")) continue;
  await cp(join(sourceRoot, entry.name), join(targetRoot, entry.name), { recursive: true });
}

await mkdir(join(targetRoot, "examples"), { recursive: true });
await mkdir(join(targetRoot, "site"), { recursive: true });

const build = spawnSync("pnpm", ["build"], { cwd: appRoot, stdio: "inherit" });
if (build.status !== 0) {
  process.exit(build.status ?? 1);
}

const server = spawn(process.execPath, ["scripts/static-server.mjs"], {
  cwd: appRoot,
  env: process.env,
  stdio: "inherit",
});

for (const signal of ["SIGINT", "SIGTERM"]) {
  process.on(signal, () => server.kill(signal));
}

server.on("exit", (code) => process.exit(code ?? 0));
