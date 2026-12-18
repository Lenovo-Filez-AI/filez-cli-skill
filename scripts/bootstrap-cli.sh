#!/bin/sh

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
SKILL_DIR=${SKILL_DIR:-"$(dirname -- "$SCRIPT_DIR")"}

set -eu

fail() {
  echo "install-filez-cli: $*" >&2
  exit 1
}

[ -n "${SKILL_DIR:-}" ] || fail "SKILL_DIR is required"
[ "$#" -le 1 ] || fail "Usage: bootstrap-cli.sh [--require-auth-device]"
case "${1:-}" in
  ""|--require-auth-device) ;;
  *) fail "Usage: bootstrap-cli.sh [--require-auth-device]" ;;
esac
FILEZ_FORCE_UPDATE="${FILEZ_FORCE_UPDATE:-0}"
case "${FILEZ_FORCE_UPDATE}" in
  0|1) ;;
  *) fail "FILEZ_FORCE_UPDATE must be 0 or 1" ;;
esac
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*|Windows_NT)
    command -v cygpath >/dev/null 2>&1 || fail "cygpath is required in Windows Bash"
    SKILL_DIR=$(cygpath -m "$SKILL_DIR")
    ;;
  Linux)
    [ "$(uname -m)" = "x86_64" ] || fail "Only Linux x64 is supported"
    ;;
  Darwin)
    case "$(uname -m)" in x86_64|arm64) ;; *) fail "Only macOS x64/arm64 is supported" ;; esac
    ;;
  *) fail "Unsupported platform" ;;
esac
command -v node >/dev/null 2>&1 || fail "Node.js 20+ is required"
command -v npm >/dev/null 2>&1 || fail "npm is required"
node -e 'if (Number(process.versions.node.split(".")[0]) < 20 || !(["linux","win32"].includes(process.platform) && process.arch === "x64" || process.platform === "darwin" && ["x64","arm64"].includes(process.arch))) process.exit(1)' ||
  fail "Node.js 20+ for Linux x64, Windows x64, or macOS x64/arm64 is required"
FILEZ_NPM_CLI="${FILEZ_NPM_CLI:-}"
if [ -z "$FILEZ_NPM_CLI" ]; then
  FILEZ_NPM_ROOT=$(npm root -g 2>/dev/null | tr -d '\r') || fail "Cannot locate npm runtime"
  FILEZ_NPM_COMMAND=$(command -v npm) || fail "Cannot locate npm runtime"
  FILEZ_NPM_CLI=$(node - "$FILEZ_NPM_ROOT" "$FILEZ_NPM_COMMAND" <<'NODE'
const fs = require("node:fs");
const path = require("node:path");
const nodeDirectory = path.dirname(process.execPath);
const bundledCandidates = [
  path.join(nodeDirectory, "node_modules/npm/bin/npm-cli.js"),
  path.resolve(nodeDirectory, "../lib/node_modules/npm/bin/npm-cli.js"),
  path.join(process.argv[2], "npm/bin/npm-cli.js"),
];
let commandCandidate;
try {
  commandCandidate = fs.realpathSync(process.argv[3]);
} catch {}
if (path.basename(commandCandidate || "") !== "npm-cli.js") commandCandidate = undefined;
const candidates = process.platform === "win32" ? bundledCandidates : [commandCandidate, ...bundledCandidates];
const npmCli = candidates.find((candidate) => fs.existsSync(candidate));
if (!npmCli) process.exit(1);
process.stdout.write(npmCli.replace(/\\/g, "/"));
NODE
  ) || fail "Cannot locate npm runtime"
fi
[ -f "$FILEZ_NPM_CLI" ] || fail "Cannot locate npm-cli.js"

FILEZ_INSTALL_ROOT="${SKILL_DIR}/.cli"
FILEZ_CLI=$(node - "$FILEZ_INSTALL_ROOT" "$FILEZ_NPM_CLI" "${1:-}" <<'NODE'
const fs = require("node:fs");
const path = require("node:path");
const { randomUUID } = require("node:crypto");
const { spawnSync } = require("node:child_process");
const prefix = path.resolve(process.argv[2]);
const npmCli = path.resolve(process.argv[3]);
const packageName = "@filez/filez-wb-cli";
const registry = "https://registry.npmjs.org/";
const stateFile = path.join(prefix, ".filez-update-state.json");
const lockDirectory = path.join(prefix, ".filez-update.lock");
const lockOwnerFile = path.join(lockDirectory, "owner.json");
const lockToken = `${process.pid}-${randomUUID()}`;
const checkInterval = 4 * 60 * 60 * 1000;
const failureBackoff = 60 * 60 * 1000;
const requireDevice = process.argv[4] === "--require-auth-device";
const forceUpdate = process.env.FILEZ_FORCE_UPDATE === "1";

function processIdentity(pid) {
  try {
    if (process.platform === "linux") {
      const stat = fs.readFileSync(`/proc/${pid}/stat`, "utf8");
      const fields = stat.slice(stat.lastIndexOf(") ") + 2).trim().split(/\s+/);
      return fields[19] ? `linux:${fields[19]}` : null;
    }
    if (process.platform === "win32") {
      const result = spawnSync("powershell.exe", [
        "-NoProfile", "-NonInteractive", "-Command",
        `(Get-Process -Id ${pid} -ErrorAction Stop).StartTime.ToUniversalTime().Ticks`,
      ], { encoding: "utf8", windowsHide: true, timeout: 5000 });
      return result.status === 0 && result.stdout.trim() ? `win32:${result.stdout.trim()}` : null;
    }
    const result = spawnSync("ps", ["-o", "lstart=", "-p", String(pid)], {
      encoding: "utf8", timeout: 5000,
    });
    return result.status === 0 && result.stdout.trim() ? `posix:${result.stdout.trim()}` : null;
  } catch {
    return null;
  }
}

const lockProcessIdentity = processIdentity(process.pid);

function stableVersion(value) {
  const match = typeof value === "string" && /^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$/.exec(value);
  if (!match) throw new Error("Expected a stable numeric version");
  return match.slice(1).map(BigInt);
}

function compareVersions(left, right) {
  const a = stableVersion(left);
  const b = stableVersion(right);
  const difference = a.findIndex((part, index) => part !== b[index]);
  return difference === -1 ? 0 : a[difference] < b[difference] ? -1 : 1;
}

function localCli() {
  try {
    const root = path.join(prefix, "node_modules", packageName);
    const manifestPath = path.join(root, "package.json");
    const data = JSON.parse(fs.readFileSync(manifestPath, "utf8"));
    if (data.name !== packageName) return null;
    stableVersion(data.version);
    delete require.cache[require.resolve(manifestPath)];
    const launcherPath = path.join(root, "bin/filez-wb-cli.cjs");
    delete require.cache[require.resolve(launcherPath)];
    const binary = require(launcherPath).installedBinary(prefix);
    const result = spawnSync(binary, ["--version"], {
      encoding: "utf8",
      env: { ...process.env, MSYS_NO_PATHCONV: "1" },
      timeout: 15000,
      windowsHide: true,
    });
    if (result.error || result.status !== 0 || result.signal || result.stdout.trim() !== `filez-wb-cli ${data.version}`) return null;
    let needsDeviceUpdate = false;
    if (requireDevice) {
      const probe = spawnSync(binary, ["ccp", "auth-device", "--help"], {
        stdio: "ignore", timeout: 15000, windowsHide: true,
        env: { ...process.env, MSYS_NO_PATHCONV: "1" },
      });
      needsDeviceUpdate = probe.status !== 0;
    }
    return { version: data.version, binary, needsDeviceUpdate };
  } catch {
    return null;
  }
}

function npm(args, captureOutput = false) {
  return spawnSync(process.execPath, [npmCli, ...args], {
    encoding: "utf8",
    env: process.env,
    timeout: 120000,
    windowsHide: true,
    stdio: captureOutput ? ["ignore", "pipe", "pipe"] : ["ignore", 2, 2],
  });
}

function install(version) {
  const result = npm([
    "install", "--prefix", prefix, `--registry=${registry}`,
    "--ignore-scripts", "--include=optional", "--no-save", "--prefer-online", "--no-audit", "--no-fund",
    `${packageName}@${version}`,
  ]);
  if (result.error || result.status !== 0 || result.signal) throw new Error("npm installation failed");
}

function latestVersion() {
  const result = npm([
    "view", `${packageName}@latest`, "version", "--json", "--prefer-online",
    `--registry=${registry}`,
  ], true);
  if (result.error || result.status !== 0 || result.signal) throw new Error("npm registry query failed");
  const version = JSON.parse(result.stdout);
  stableVersion(version);
  return version;
}

function readState() {
  try {
    const state = JSON.parse(fs.readFileSync(stateFile, "utf8"));
    return Number.isFinite(state.nextCheckAt) ? state : { nextCheckAt: 0 };
  } catch {
    return { nextCheckAt: 0 };
  }
}

function writeState(status, version, now, delay) {
  const temporary = `${stateFile}.${process.pid}.tmp`;
  try {
    fs.writeFileSync(temporary, `${JSON.stringify({ schemaVersion: 1, status, version, checkedAt: now, nextCheckAt: now + delay })}\n`, { mode: 0o600 });
    fs.renameSync(temporary, stateFile);
  } finally {
    fs.rmSync(temporary, { force: true });
  }
}

function saveState(status, version, now, delay) {
  try {
    writeState(status, version, now, delay);
  } catch {
    process.stderr.write("install-filez-cli: cache state could not be saved; the next launch may check again\n");
  }
}

function cleanupStateTemporaries() {
  const prefixName = `${path.basename(stateFile)}.`;
  let names;
  try {
    names = fs.readdirSync(prefix);
  } catch {
    process.stderr.write("install-filez-cli: temporary cache files could not be inspected\n");
    return;
  }
  for (const name of names) {
    if (!name.startsWith(prefixName) || !name.endsWith(".tmp")) continue;
    try {
      fs.rmSync(path.join(prefix, name), { force: true });
    } catch {
      process.stderr.write("install-filez-cli: temporary cache file could not be removed\n");
    }
  }
}

function sleep(milliseconds) {
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, milliseconds);
}

function acquireLock() {
  fs.mkdirSync(prefix, { recursive: true });
  const deadline = Date.now() + 5 * 60 * 1000;
  while (true) {
    try {
      fs.mkdirSync(lockDirectory);
      try {
        fs.writeFileSync(lockOwnerFile, JSON.stringify({ pid: process.pid, token: lockToken, identity: lockProcessIdentity }), { mode: 0o600 });
      } catch (error) {
        fs.rmSync(lockDirectory, { recursive: true, force: true });
        throw error;
      }
      return;
    } catch (error) {
      if (error.code !== "EEXIST") throw error;
      try {
        const stale = Date.now() - fs.statSync(lockDirectory).mtimeMs > 10 * 60 * 1000;
        let ownerIsAlive = false;
        try {
          const owner = JSON.parse(fs.readFileSync(lockOwnerFile, "utf8"));
          if (Number.isSafeInteger(owner.pid) && owner.pid > 0) {
            try {
              process.kill(owner.pid, 0);
              ownerIsAlive = true;
            } catch (killError) {
              ownerIsAlive = killError.code !== "ESRCH";
            }
            if (ownerIsAlive && owner.identity) {
              const currentIdentity = processIdentity(owner.pid);
              if (currentIdentity) ownerIsAlive = currentIdentity === owner.identity;
            }
          }
        } catch {}
        if (stale && !ownerIsAlive) {
          fs.rmSync(lockDirectory, { recursive: true, force: true });
          continue;
        }
      } catch (statError) {
        if (statError.code === "ENOENT") continue;
        throw statError;
      }
      if (Date.now() >= deadline) throw new Error("Timed out waiting for another CLI update");
      sleep(100);
    }
  }
}

function releaseLock() {
  try {
    const owner = JSON.parse(fs.readFileSync(lockOwnerFile, "utf8"));
    if (owner.token === lockToken) fs.rmSync(lockDirectory, { recursive: true, force: true });
  } catch (error) {
    if (error.code !== "ENOENT") process.stderr.write("install-filez-cli: update lock could not be released safely\n");
  }
}

acquireLock();
try {
  cleanupStateTemporaries();
  const now = Date.now();
  let local = localCli();
  if (!local) {
    install("latest");
    local = localCli();
    if (!local) throw new Error("Installed native CLI version mismatch");
    saveState("checked", local.version, now, checkInterval);
  } else {
    const state = readState();
    const cacheIsCurrent = state.version === local.version && state.nextCheckAt > now && state.nextCheckAt <= now + checkInterval;
    if (forceUpdate || !cacheIsCurrent || local.needsDeviceUpdate) {
      let latest;
      let checkSucceeded = true;
      try {
        latest = latestVersion();
      } catch {
        checkSucceeded = false;
        saveState("check-failed", local.version, now, failureBackoff);
        process.stderr.write("install-filez-cli: update check failed; using the validated local version and retrying in one hour\n");
        latest = local.version;
      }
      if (compareVersions(latest, local.version) > 0) {
        install(latest);
        local = localCli();
        if (!local || local.version !== latest) throw new Error("Installed native CLI version mismatch");
      }
      if (checkSucceeded) saveState("checked", local.version, now, checkInterval);
    }
  }
  if (local.needsDeviceUpdate) {
    process.stderr.write("install-filez-cli: Installed CLI does not support ccp auth-device. Check npm latest before retrying device login.\n");
    process.exitCode = 1;
  } else {
    process.stdout.write(`${local.binary.replace(/\\/g, "/")}\n`);
  }
} finally {
  releaseLock();
}
NODE
) || fail "Cannot install, update, or validate the native CLI"
printf '%s\n' "$FILEZ_CLI"
