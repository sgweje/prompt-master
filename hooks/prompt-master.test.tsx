import { expect, test } from 'claude-code/testing'

for (const surface of ['terminal', 'desktop'] as const) {
  test(`${surface}: the button rewrites the draft, and Undo restores it`, async ($, on) => {
    let box = 'make me a todo app'
    const asked: string[] = []
    on('prompt.read', () => ({ value: { text: box, cursor: box.length } }))
    on('ui.status', () => ({ value: undefined }) as never)
    on('ui.toast', () => ({ value: undefined }) as never)
    on('prompt.fill', (_, e) => {
      box = e.text
      return { isFilled: true, text: box, cursor: box.length }
    })
    on('model.complete', (_, e) => {
      asked.push(String(e.prompt))
      return { value: { isAnswered: true, text: 'Build me a to-do list web app with ...', model: 'sonnet', usage: { input_tokens: 1, output_tokens: 1 } } } as never
    })

    const ui = await $.ui.mount({ plugin: 'prompt-master', surface, component: 'AbovePrompt', props: { hasSurvey: false } as never })
    await ui.press({ key: 'run' })
    expect(asked[0]).toContain('make me a todo app')
    expect(box).toBe('Build me a to-do list web app with ...')

    await ui.press({ key: 'undo' })
    expect(box).toBe('make me a todo app')
    await ui.unmount()
  })
}
