import type { ClientModule } from 'claude-code'

type Props = { phase: 'idle' | 'working' }

// A small clickable chip beside the message box. A click posts to the hooks module.
const PromptMasterChip: ClientModule<Props> = (props, surface) => {
  const { Box, Text } = surface.elements
  if (surface.state === undefined) {
    surface.onPointer(ev => {
      if (ev.type === 'up' && (ev.button ?? 'left') === 'left') surface.post({ run: true })
    })
    surface.setState(true)
  }
  const isWorking = props.phase === 'working'
  return (
    <Box borderStyle="round" paddingX={1}>
      <Text bold={!isWorking} dimColor={isWorking}>
        {isWorking ? '✦ rewriting…' : '✦ Prompt Master'}
      </Text>
    </Box>
  )
}
export default PromptMasterChip
