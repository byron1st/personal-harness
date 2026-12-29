// Pins each harness persona to its tier's model from the same provider as the session that starts it.
// Runs before the built-in `subagent` tool; a throw rejects that one call, so a persona never
// starts on an unintended model.
import type { Plugin } from "@opencode/plugin"
import tiers from "./tiers.json"

type Tier = "T1" | "T2"

const agents = new Map(Object.entries(tiers.agents as Record<string, Tier>))
const providers = new Map(Object.entries(tiers.providers as Record<string, Record<Tier, string>>))

export default {
  id: "harness-tiers",
  async setup(ctx) {
    // A session started on the configured default model stores no model of its own; its requests carry it.
    const requested = new Map<string, string>()
    await ctx.session.hook("context", (event) => {
      requested.set(event.sessionID, event.model.providerID)
    })

    await ctx.tool.hook("execute.before", async (event) => {
      if (event.tool !== "subagent") return
      const input = event.input as { agent?: string }
      const tier = agents.get(input.agent ?? "")
      if (!tier) return

      const session = await ctx.session.get({ sessionID: event.sessionID })
      const providerID = session.model?.providerID ?? requested.get(event.sessionID)
      const pins = providers.get(providerID ?? "")
      if (!pins) {
        throw new Error(
          `harness-tiers: tiers.json has no row for provider "${providerID}", so ${input.agent} (${tier}) has no pin. ` +
            `Add the row or switch the session to one of: ${[...providers.keys()].join(", ")}.`,
        )
      }
      event.input = { ...input, model: `${providerID}/${pins[tier]}` }
    })
  },
} satisfies Plugin.Plugin
