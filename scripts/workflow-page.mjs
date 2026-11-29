#!/usr/bin/env node
// scripts/workflow-page.mjs — builds WORKFLOW.html at the root from the command files (owner, 2026-11-29).
//
//   node scripts/workflow-page.mjs           write WORKFLOW.html
//   node scripts/workflow-page.mjs --check   exit 1 when WORKFLOW.html is not what the command files give
//
// WORKFLOW.html was removed on 2026-09-07 because it was written by hand and went stale. This page is
// never written by hand: every agent command comes from the agent files under .tfcore/agents/ (the
// command table of flow-master.md and verifier.md, the `commands:` list of analyst.md and
// architect.md), the OpenCode agent names from opencode.jsonc, and the scripts from the root. Nothing
// in it depends on the machine or the clock, so the same files always give the same page, and
// --check (run by scripts/validate.mjs and tests/install-scripts/run.sh) fails the moment a command
// file changes and the page was not rebuilt. It compares content, not file times: a fresh clone
// gives every file the same time.

import { existsSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const pagePath = join(root, "WORKFLOW.html");
const agentsDir = join(root, ".tfcore", "agents");
const read = (p) => readFileSync(p, "utf8").replace(/\r\n/g, "\n");
const esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");

// The root scripts, in the order a new machine meets them. `line` is exactly what is typed.
const SCRIPTS = [
  { file: "setup-machine.sh", line: "/path/to/TechieFlow/setup-machine.sh",
    when: "Once on a new machine: puts tfyolo and the OpenCode folder in your shell profile and says which of node, dotnet, claude and opencode are missing." },
  { file: "scaffold-greenfield.sh", line: "/path/to/TechieFlow/scaffold-greenfield.sh /path/to/new-app",
    when: "Start a new application: copies the framework into an empty folder." },
  { file: "scaffold-brownfield.sh", line: "/path/to/TechieFlow/scaffold-brownfield.sh /path/to/existing-app",
    when: "Bring an application that already exists under the framework; touches no existing file." },
  { file: "update-framework.sh", line: "/path/to/TechieFlow/update-framework.sh /path/to/app",
    when: "Refresh a project to the current framework; add --dry-run first to see what would change." },
];

// One line on when to use it: the first sentence, without the "Runs task x.md" tail.
function oneLine(text) {
  let t = text.replace(/\s*Runs task [^ ]+\.md\.?\s*$/i, "").replace(/\s+/g, " ").trim();
  const cut = t.search(/(?<=[a-z0-9)`])\. (?=[A-Z])/);
  if (cut > 0) t = t.slice(0, cut + 1);
  if (t.length > 150) {  // still long: up to the first clause break past the opening words
    const breaks = [" — ", "; ", " (", ": "].map((b) => t.indexOf(b, 40)).filter((i) => i > 0);
    if (breaks.length) t = t.slice(0, Math.min(...breaks));
  }
  t = t.replace(/\.$/, "");
  return t.charAt(0).toUpperCase() + t.slice(1);
}

// From markdown: | `*cmd args` | what it does | task |
function tableCommands(text) {
  const out = [];
  for (const line of text.split("\n")) {
    const m = line.match(/^\|\s*`(\*[^`]+)`\s*\|\s*(.*?)\s*\|\s*(?:`([^`]*)`)?\s*\|\s*$/);
    if (m) out.push({ command: m[1].replace(/\\\|/g, "|"), when: oneLine(m[2].replace(/\\\|/g, "|")), task: m[3] || "" });
  }
  return out;
}

// From the YAML block: commands:\n  - name args: description
function yamlCommands(text) {
  const out = [];
  const block = text.match(/\ncommands:\n((?:  - .*\n)+)/);
  if (!block) return out;
  for (const line of block[1].split("\n")) {
    const m = line.match(/^  - ([^:]+):\s*(.*)$/);
    if (!m) continue;
    const task = (m[2].match(/(?:Runs task|run task|execute task)\s+([a-z0-9_-]+(?:\.md)?)/i) || [])[1] || "";
    out.push({ command: `*${m[1].trim()}`, when: oneLine(m[2]), task: task && !task.endsWith(".md") ? `${task}.md` : task });
  }
  return out;
}

function openCodeNames() {
  const names = {};
  const lines = read(join(root, "opencode.jsonc")).split("\n");
  lines.forEach((line, i) => {
    const m = line.match(/"prompt":\s*"\{file:\.\/\.tfcore\/agents\/([a-z0-9-]+)\.md\}"/);
    const key = i > 0 && lines[i - 1].match(/^\s*"([a-z0-9-]+)":\s*\{/);
    if (m && key) names[m[1]] = key[1];
  });
  return names;
}

function agents() {
  const oc = openCodeNames();
  const order = ["analyst", "architect", "flow-master", "verifier"];
  const files = readdirSync(agentsDir).filter((f) => f.endsWith(".md")).map((f) => f.slice(0, -3))
    .sort((a, b) => (order.indexOf(a) + 1 || 99) - (order.indexOf(b) + 1 || 99) || a.localeCompare(b));
  return files.map((name) => {
    const text = read(join(agentsDir, `${name}.md`));
    const title = (text.match(/^# (.+)$/m) || [, name])[1];
    const commands = [...tableCommands(text), ...yamlCommands(text)];
    return { name, title, openCode: oc[name] || "", commands };
  });
}

function build() {
  const list = agents();
  const missing = SCRIPTS.filter((s) => !existsSync(join(root, s.file))).map((s) => s.file);
  if (missing.length) throw new Error(`root script(s) missing: ${missing.join(", ")}`);
  const total = list.reduce((n, a) => n + a.commands.length, 0);
  const scriptRows = SCRIPTS.map((s) => `      <tr><td><code>${esc(s.line)}</code></td><td>${esc(s.when)}</td></tr>`).join("\n");
  const agentSections = list.map((a) => {
    const rows = a.commands.map((c) => `      <tr><td><code>${esc(c.command)}</code></td><td>${esc(c.when)}</td><td>${c.task ? `<code>${esc(c.task)}</code>` : ""}</td></tr>`).join("\n");
    const how = `Claude Code: <code>/TechieFlow:agents:${esc(a.name)}</code>` + (a.openCode ? ` &middot; OpenCode agent: <code>${esc(a.openCode)}</code>` : "");
    return `  <section>
    <h2>${esc(a.title)}</h2>
    <p class="how">${how}, then the command.</p>
    <table>
      <thead><tr><th>Command</th><th>When you use it</th><th>Task file</th></tr></thead>
      <tbody>
${rows}
      </tbody>
    </table>
  </section>`;
  }).join("\n");
  return `<!doctype html>
<!-- Built by scripts/workflow-page.mjs from .tfcore/agents/*.md, opencode.jsonc and the root scripts.
     Do not edit by hand: run  node scripts/workflow-page.mjs  after changing a command file. -->
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>TechieFlow Commands</title>
<style>
  :root { --bg: #ffffff; --fg: #1d1d1f; --muted: #5f6368; --line: #d9dce1; --code: #f3f4f6; --accent: #0b57d0; }
  @media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) { --bg: #16181c; --fg: #e8eaed; --muted: #a0a4ab; --line: #33363c; --code: #23262b; --accent: #8ab4f8; } }
  :root[data-theme="dark"] { --bg: #16181c; --fg: #e8eaed; --muted: #a0a4ab; --line: #33363c; --code: #23262b; --accent: #8ab4f8; }
  body { margin: 0; background: var(--bg); color: var(--fg); font: 15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; }
  main { max-width: 1100px; margin: 0 auto; padding: 24px 16px 48px; }
  h1 { margin: 0 0 4px; font-size: 26px; }
  h2 { margin: 32px 0 4px; font-size: 19px; }
  p { margin: 4px 0 12px; }
  .muted, .how { color: var(--muted); }
  table { width: 100%; border-collapse: collapse; display: block; overflow-x: auto; }
  th, td { text-align: left; vertical-align: top; padding: 6px 10px; border-bottom: 1px solid var(--line); }
  th { font-weight: 600; white-space: nowrap; }
  td:first-child { white-space: nowrap; }
  code { background: var(--code); border-radius: 4px; padding: 1px 5px; font: 13px/1.4 ui-monospace, SFMono-Regular, Menlo, monospace; }
  a { color: var(--accent); }
</style>
</head>
<body>
<main>
  <h1>TechieFlow Commands</h1>
  <p class="muted">Every command in one page: the ${SCRIPTS.length} scripts you type in a terminal and the ${total} agent commands, built from the command files themselves. Replace <code>/path/to/TechieFlow</code> with the folder you cloned the framework into.</p>
  <section>
    <h2>In a terminal</h2>
    <table>
      <thead><tr><th>Type</th><th>When you use it</th></tr></thead>
      <tbody>
${scriptRows}
      <tr><td><code>tfyolo</code></td><td>Inside a project: Claude Code with YOLO on (<code>tfyolo -c</code> continues the last conversation). setup-machine.sh puts it in your profile.</td></tr>
      <tr><td><code>opencode --auto</code></td><td>Inside a project: OpenCode approving everything that is not refused. setup-machine.sh puts its folder on PATH.</td></tr>
      <tr><td><code>TF_OWNER_SCREEN=1 tfyolo</code></td><td>Start a session while you are using this screen: no browser window, app window, desktop driver or screenshot of the screen for the whole run; the checks that need one are skipped and listed. The same works before <code>opencode</code>, and <code>tf-goal.sh --owner-screen</code> for an unattended run.</td></tr>
      <tr><td><code>bash .tfcore/utils/tf-screen.sh on|off|status</code></td><td>Inside a project: turn that switch on or off, or see whether it is on. It stays on until you turn it off.</td></tr>
      </tbody>
    </table>
  </section>
  <section>
    <h2>Refused in every run</h2>
    <table>
      <thead><tr><th>Rule</th><th>What the hooks refuse</th></tr></thead>
      <tbody>
      <tr><td>No git</td><td>Any git or gh command an agent runs, reads included, in every mode and every folder (test fixtures too). <code>block-git.sh</code></td></tr>
      <tr><td>Nothing outside the project</td><td>A write, a new folder or a temporary file outside the project folder; the temporary folder of every tool a run starts is inside, under <code>tests/.artifacts/tmp</code> (on WSL with the project on a Windows drive, the Windows tools' only). <code>guard-run.sh</code></td></tr>
      <tr><td>Not your screen</td><td>While the screen switch is on: a browser that is not headless, an app window, the desktop driver, a screenshot of the screen. <code>guard-run.sh</code></td></tr>
      </tbody>
    </table>
  </section>
${agentSections}
</main>
</body>
</html>
`;
}

const page = build();
if (process.argv.includes("--check")) {
  const current = existsSync(pagePath) ? read(pagePath) : "";
  if (current !== page) {
    console.error(existsSync(pagePath)
      ? "WORKFLOW.html is older than the command files. Rebuild it: node scripts/workflow-page.mjs"
      : "WORKFLOW.html is missing. Build it: node scripts/workflow-page.mjs");
    process.exit(1);
  }
  console.log("WORKFLOW.html matches the command files");
} else {
  writeFileSync(pagePath, page);
  console.log(`wrote WORKFLOW.html (${page.length} bytes)`);
}
