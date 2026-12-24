#!/usr/bin/env node
// Runs the harness-tiers plugin inside a real OpenCode V2 against a local mock provider and checks
// which model, effort, and tools each persona's child session requests. The files come from
// apply-to-opencode.sh, run on a throwaway home. No account or network model is used.
//
// Usage: node scripts/verify-opencode-tiers.mjs [path to the opencode binary]
import { execFileSync, spawn } from "node:child_process"
import fs from "node:fs"
import http from "node:http"
import os from "node:os"
import path from "node:path"

const opencode = process.argv[2] ? path.resolve(process.argv[2]) : "opencode"
const plugin = path.resolve(import.meta.dirname, "../opencode/plugins/harness-tiers")
const tiers = JSON.parse(fs.readFileSync(path.join(plugin, "tiers.json"), "utf8"))
const root = fs.mkdtempSync(path.join(os.tmpdir(), "harness-tiers-"))

// One real install, copied into each case's home.
const installed = path.join(root, "installed")
fs.mkdirSync(installed)
execFileSync("bash", [path.join(import.meta.dirname, "apply-to.sh"), "opencode"], {
  env: { PATH: process.env.PATH, HOME: installed },
  stdio: ["ignore", "ignore", "inherit"],
})

const WRITERS = ["implementer", "tester"]
const CHILD = "You are a subagent spawned"
const children = new Map() // case name -> ["model#effort", ...]
const childTools = new Map() // case name -> tool names

// The mock answers the parent's first turn with one tool call and everything else with "ok".
const server = http.createServer(async (req, res) => {
  let raw = ""
  for await (const chunk of req) raw += chunk
  const body = JSON.parse(raw)
  const name = req.headers.authorization.replace("Bearer ", "")
  const test = cases.find((item) => item.name === name)
  const text = JSON.stringify(body.messages)
  const child = text.includes(CHILD) && !text.includes("RUN-PARENT")
  if (child && body.tools?.length) children.set(name, [...(children.get(name) ?? []), `${body.model}#${body.reasoning_effort}`])
  if (child && body.tools?.length) childTools.set(name, body.tools.map((tool) => (tool.function ?? tool.custom ?? tool).name))
  const call = !child && body.tools?.length && !body.messages.some((message) => message.role === "tool")
  res.writeHead(200, { "content-type": "text/event-stream" })
  const send = (delta, finish_reason = null) =>
    res.write(`data: ${JSON.stringify({ id: "x", object: "chat.completion.chunk", created: 1, model: body.model, choices: [{ index: 0, delta, finish_reason }] })}\n\n`)
  if (call) {
    const fn = { name: test.tool ?? "subagent", arguments: JSON.stringify(test.args) }
    send({ role: "assistant", tool_calls: [{ index: 0, id: "call", type: "function", function: fn }] })
    send({}, "tool_calls")
  } else {
    send({ role: "assistant", content: "ok" })
    send({}, "stop")
  }
  res.end("data: [DONE]\n\n")
})
await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve))

const start = (agent, extra = {}) => ({ agent, description: "d", prompt: "hi", ...extra })
const cases = []
for (const [provider, pins] of Object.entries(tiers.providers)) {
  for (const [agent, tier] of Object.entries(tiers.agents)) {
    cases.push({ name: `${provider}-${agent}`, model: `${provider}/session#high`, args: start(agent), expect: pins[tier], writes: WRITERS.includes(agent) })
  }
}
const [provider, pins] = Object.entries(tiers.providers)[0]
const session = `${provider}/session#high`
cases.push(
  { name: "configured-default-model", config: { model: session }, args: start("architect"), expect: pins.T1 },
  { name: "model-argument-is-overridden", model: session, args: start("architect", { model: session }), expect: pins.T1 },
  { name: "call-from-code-mode", model: session, tool: "execute", args: { code: 'return await tools.subagent({agent:"architect",description:"d",prompt:"hi"})' }, expect: pins.T1 },
  { name: "other-agent-inherits", model: session, args: start("general"), expect: "session#high" },
  { name: "unknown-provider-is-refused", model: "unlisted/session#high", args: start("architect"), error: "tiers.json has no row for provider" },
  { name: "unknown-model-is-refused", model: session, pin: "missing#high", args: start("architect"), error: "is not available" },
  { name: "unknown-effort-is-refused", model: session, pin: "session#missing", args: start("architect"), error: "is not available" },
)

const mockProvider = (pinned) => {
  const ids = ["session", ...pinned.map((pin) => pin.split("#")[0])]
  const variants = ["low", "medium", "high", "xhigh", "max"].map((id) => ({ id, settings: { reasoningEffort: id } }))
  const model = { capabilities: { tools: true, input: ["text"], output: ["text"] }, limit: { context: 100000, output: 8000 }, variants }
  return {
    name: "mock",
    package: "@opencode/ai/providers/openai-compatible",
    env: ["MOCK_KEY"],
    settings: { baseURL: `http://127.0.0.1:${server.address().port}/v1` },
    models: Object.fromEntries(ids.map((id) => [id, model])),
  }
}
const mockProviders = Object.fromEntries([
  ...Object.entries(tiers.providers).map(([id, row]) => [id, mockProvider(Object.values(row))]),
  ["unlisted", mockProvider([])],
])

async function run(test) {
  const home = path.join(root, test.name)
  const config = path.join(home, ".config/opencode")
  const work = path.join(home, "work")
  fs.cpSync(installed, home, { recursive: true })
  fs.mkdirSync(path.join(work, ".git"), { recursive: true })
  if (test.pin) {
    const changed = { ...tiers, providers: { ...tiers.providers, [provider]: { ...pins, T1: test.pin } } }
    fs.writeFileSync(path.join(config, "plugins/harness-tiers/tiers.json"), JSON.stringify(changed))
  }
  fs.writeFileSync(path.join(config, "opencode.json"), JSON.stringify({ providers: mockProviders, ...test.config }))

  const args = ["run", "--standalone", "--auto", "--format", "json", ...(test.model ? ["--model", test.model] : []), "RUN-PARENT"]
  const env = { PATH: process.env.PATH, HOME: home, MOCK_KEY: test.name }
  const proc = spawn(opencode, args, { cwd: work, env, stdio: ["ignore", "pipe", "pipe"], timeout: 60_000 })
  let output = ""
  proc.stdout.on("data", (data) => (output += data))
  proc.stderr.on("data", (data) => (output += data))
  await new Promise((resolve, reject) => proc.on("error", reject).on("close", resolve))

  const got = children.get(test.name) ?? []
  const tools = childTools.get(test.name) ?? []
  const toolsOk =
    test.writes === undefined ||
    (tools.includes("shell") && !tools.includes("subagent") && !tools.includes("question") && ["edit", "write", "patch"].some((tool) => tools.includes(tool)) === test.writes)
  const pinOk = test.error ? got.length === 0 && output.includes(test.error) : got.length > 0 && got.every((pin) => pin === test.expect)
  const ok = pinOk && toolsOk
  console.log(`${ok ? "ok  " : "FAIL"} ${test.name}: ${got.join(", ") || "no child started"}`)
  if (!ok) console.log(`     expected ${test.expect ?? `refusal: ${test.error}`}; tools: ${tools.join(", ")}\n${output.slice(-1500)}`)
  return ok
}

const queue = [...cases]
const results = []
const workers = Array.from({ length: 4 }, async () => {
  while (queue.length) results.push(await run(queue.shift()))
})
await Promise.all(workers)
server.close()
fs.rmSync(root, { recursive: true, force: true })
const failed = results.filter((ok) => !ok).length
console.log(`${results.length - failed} of ${results.length} passed`)
process.exit(failed ? 1 : 0)
