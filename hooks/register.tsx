import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register } from 'claude-code'
import type { Phase } from '../types'

const phase = atom({ plugin: 'prompt-master', key: 'phase' } as const, 'idle' as Phase)
const original = atom({ plugin: 'prompt-master', key: 'original' } as const, null as string | null)

const SYSTEM = `You are Prompt Master, an expert prompt engineer. The user gives you a rough draft of a prompt they are about to send to an AI assistant (Claude). Rewrite it into a clearer, more specific, more comprehensive prompt that will get a much better result.

How to rewrite:
- Keep the user's intent, voice and every concrete detail (names, files, numbers, code, links). Never invent facts, requirements or constraints the user would not plausibly want; where something important is unknown, ask the assistant to state its assumption or ask a question rather than guessing.
- Open with a clear statement of the goal and why it matters, if the draft implies it.
- Add useful context, scope, and success criteria: what "done" looks like.
- Spell out constraints and preferences (tech stack, tone, length, audience) that the draft implies.
- Specify the desired output format (e.g. steps, code with explanation, table, short answer).
- Break multi-part requests into a numbered list of tasks.
- Mention edge cases or pitfalls worth considering when relevant.
- Match length to the task: a simple question stays short; don't pad.
- Write in the first person, as the user speaking to the assistant. No headings like "Prompt:" and no preamble.

Output ONLY the rewritten prompt text, nothing else.`

async function run($: EngineInterface): Promise<void> {
  if ((await read($, phase)) === 'working') return
  const box = await $.prompt.read()
  const draft = box.text.trim()
  if (!draft) {
    $.ui.toast('Prompt Master: type a rough prompt first, then click ✦ Prompt Master.')
    return
  }
  await update($, phase, () => 'working')
  $.ui.status('✦ Prompt Master is rewriting your prompt…')
  try {
    const r = await $.model.complete({
      model: 'sonnet',
      system: SYSTEM,
      prompt: `Rough draft to rewrite:\n<draft>\n${draft}\n</draft>`,
      maxTokens: 4000,
      effort: 'low',
      timeoutMs: 90_000,
    })
    if (!r.isAnswered) {
      $.ui.toast(`Prompt Master couldn't rewrite it (${r.reason}). Your draft is unchanged.`)
      return
    }
    const better = r.text.trim().replace(/^<draft>\s*|\s*<\/draft>$/g, '')
    // Don't clobber edits the person made while we were working.
    const now = await $.prompt.read()
    if (now.text.trim() !== draft) {
      $.ui.toast('Prompt Master: your draft changed while rewriting, so it was left as is.')
      return
    }
    await update($, original, () => box.text)
    const filled = await $.prompt.fill({ text: better, mode: 'replace' })
    $.ui.toast(filled.isFilled ? 'Prompt upgraded ✦ — review it, then send. (Undo in the band above the prompt.)' : 'Prompt Master: the prompt box is busy; try again.')
  } finally {
    await update($, phase, () => 'idle')
    $.ui.status(undefined)
  }
}

async function undo($: EngineInterface): Promise<void> {
  const prev = await read($, original)
  if (prev === null) return
  await $.prompt.fill({ text: prev, mode: 'replace' })
  await update($, original, () => null)
}


export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: 'prompt-master',
      description: 'Rewrite the draft in the prompt box into a better, more complete prompt',
    })
    return next(e)
  })

  on('command.run', { command: 'prompt-master' }, async $ => {
    void run($)
    return { text: 'Prompt Master is rewriting your draft…' }
  })

  // Once the prompt is sent, the Undo is no longer relevant.
  on('prompt.submit', async ($, e, next) => {
    await update($, original, () => null).catch(() => undefined)
    return next(e)
  })

  // The chip beside the message box (desktop Code tab, terminal fullscreen).
  on('ui.message', async ($, e, next) => {
    const d = e.data as { run?: boolean } | null
    if (e.element === 'prompt-master' && d?.run) void run($)
    return next(e)
  })

  on('ui.render', { component: 'BesidePrompt' }, async ($, e, next) => {
    if (e.props.maxColumns < 20) return next(e)
    const els = $.ui.resolve(e)
    if (!('Client' in els)) return next(e)
    const { Client } = els
    return <Client key="prompt-master" module="./button.tsx" props={{ phase: await read($, phase) }} />
  })

  // A button row right above the prompt: shown on every surface.
  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    if (e.props.hasSurvey) return next(e)
    const { Box, Button, Text } = $.ui.resolve(e)
    const p = await read($, phase)
    const prev = await read($, original)
    return (
      <Box flexDirection="row" gap={1}>
        <Button key="run" variant="primary" onPress={() => run($)}>
          {p === 'working' ? '✦ Rewriting…' : '✦ Prompt Master'}
        </Button>
        {prev !== null && <Button key="undo" dimColor onPress={() => undo($)}>Undo</Button>}
        {p === 'idle' && prev === null && <Text dimColor>rewrite your draft into a better prompt</Text>}
      </Box>
    )
  })
}
