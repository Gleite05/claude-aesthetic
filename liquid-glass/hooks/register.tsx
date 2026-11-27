import type { EngineInterface, Register, ThemeSetArgs } from 'claude-code'

import { makeColors } from './make-colors.js'

const SCENE_ID = 'glass-tint'

// ONE colour per mode for the scene, the glass tint and the ground: any two that differ meet in a soft fade, and an
// 8-bit fade that dark breaks into visible vertical stripes. The look follows the app's mode, which follows Windows.
const GLASS = '#111427'
const GLASS_LIGHT = '#eef1f8'

// One flat tint, night-blue or frosted white: the real, live blur comes from vidro.ps1 behind the window.
const TINT_SVG =
  '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 9" width="100%" height="100%" preserveAspectRatio="none">' +
  '<style>rect{fill:' + GLASS + '}@media (prefers-color-scheme: light){rect{fill:' + GLASS_LIGHT + '}}</style>' +
  '<rect width="16" height="9"/></svg>'
const OFF_KEY = 'off'

// Night-blue glass in dark mode, frosted white in light: surfaces tinted toward indigo, a periwinkle accent.
const { theme, problems } = makeColors({
  label: 'Liquid Glass',
  roles: { accent: '#7aa2ff', danger: '#ff6b81', success: '#4ade80', warning: '#fbbf24', pro: '#c084fc' },
  dark: {
    gray: {
      anchors: {
        'surface-0': GLASS,
        'surface-1': GLASS,
        'surface-2': GLASS,
        'surface-3': GLASS,
        'text-primary': '#eef1ff',
        'text-secondary': '#c3c8e6',
        'text-muted': '#9aa0c4',
      },
    },
  },
  light: {
    gray: {
      anchors: {
        'surface-0': GLASS_LIGHT,
        'surface-1': GLASS_LIGHT,
        'surface-2': GLASS_LIGHT,
        'surface-3': GLASS_LIGHT,
        'text-primary': '#11131c',
        'text-secondary': '#3b4054',
        'text-muted': '#5b6176',
      },
    },
  },
})

// iMessage-style bubbles: blue on the right with a tail for the person, grey with a tail on the left for Claude.
// The four message colours differ by mode, so the bubbles name them instead of raw colours.
const BLUE = '#2563eb'
const GREY = '#2c2c30'
const GREY_LIGHT = '#e5e5ea'

const COLORS: ThemeSetArgs['colors'] = {
  ...theme,
  inputs: {
    ...theme.inputs,
    dark: {
      ...theme.inputs?.dark,
      'bg-user-message': BLUE,
      'text-user-message': '#ffffff',
      'bg-assistant-message': GREY,
      'text-assistant-message': '#f2f2f7',
    },
    light: {
      ...theme.inputs?.light,
      'bg-user-message': BLUE,
      'text-user-message': '#ffffff',
      'bg-assistant-message': GREY_LIGHT,
      'text-assistant-message': '#11131c',
    },
  },
}

// A flat tint behind frosted panels, so every area (the composer band too) is the same glass.
const BACKDROP: ThemeSetArgs = {
  backdrop: { scene: SCENE_ID, glass: { blur: 0, tint: GLASS, opacity: 0 } },
}

// Each bubble is a nine-sliced drawing (corners drawn once, the middle stretched), so the tail fits any length.

const USER_BUBBLE = {
  viewBox: [60, 40],
  slice: [18, 24, 18, 18],
  paths: [{
    d: 'M18 0H36A18 18 0 0 1 54 18V26C54 32 56.5 37 60 39.5C56 40.5 51.5 39.5 48.5 37.5C45.5 39.2 41 40 36 40H18A18 18 0 0 1 0 22V18A18 18 0 0 1 18 0Z',
    color: 'bg-user-message',
  }, {
    d: 'M18 0.6H36A17.4 17.4 0 0 1 53.4 18V26M0.6 22V18A17.4 17.4 0 0 1 18 0.6',
    strokeWidth: 1,
    color: '#ffffff59',
  }, {
    d: 'M18 39.4H36M0.6 22A17.4 17.4 0 0 0 18 39.4',
    strokeWidth: 1,
    color: '#ffffff1f',
  }],
} as const

const CLAUDE_BUBBLE = {
  viewBox: [60, 40],
  slice: [18, 18, 18, 24],
  paths: [{
    d: 'M42 0H24A18 18 0 0 0 6 18V26C6 32 3.5 37 0 39.5C4 40.5 8.5 39.5 11.5 37.5C14.5 39.2 19 40 24 40H42A18 18 0 0 0 60 22V18A18 18 0 0 0 42 0Z',
    color: 'bg-assistant-message',
  }, {
    d: 'M42 0.6H24A17.4 17.4 0 0 0 6.6 18V26M59.4 22V18A17.4 17.4 0 0 0 42 0.6',
    strokeWidth: 1,
    color: '#ffffff33',
  }, {
    d: 'M42 39.4H24M59.4 22A17.4 17.4 0 0 1 42 39.4',
    strokeWidth: 1,
    color: '#ffffff14',
  }],
} as const

// Soft, original cues (no system sounds copied): a little rising pop with a breath of air when you send,
// a gentle two-note pop when the reply is done, a quiet double tap for a question, a low dip for an error.
// The desktop app plays them only once the speaker in the session's title bar is on.
const SOUND: ThemeSetArgs['sound'] = {
  cues: {
    // A short airy whoosh that rises, with a soft high blip on top.
    send: {
      layers: [
        { wave: 'white', attack: 0.02, release: 0.2, gain: 0.16, filter: { type: 'bandpass', hz: 900, to: 6500 } },
        { wave: 'sine', notes: ['B5'], glide: 7, attack: 0.03, release: 0.09, gain: 0.18 },
      ],
    },
    // Two quick round pops, low then high.
    done: {
      layers: [
        { wave: 'sine', notes: ['F5', 'C6'], step: 0.075, attack: 0.003, release: 0.14, gain: 0.32, glide: 1 },
        { wave: 'triangle', notes: ['F6', 'C7'], step: 0.075, attack: 0.002, release: 0.05, gain: 0.08 },
      ],
      reverb: 0.1,
    },
    ask: {
      layers: [{ wave: 'sine', notes: ['A5', 'A5'], step: 0.13, attack: 0.004, release: 0.1, gain: 0.25 }],
    },
    error: {
      layers: [{ wave: 'triangle', notes: ['E4', 'C4'], step: 0.1, attack: 0.006, release: 0.2, gain: 0.25, filter: { type: 'lowpass', hz: 1800 } }],
    },
  },
}

const LOOK_SILENT: ThemeSetArgs = {
  ...BACKDROP,
  colors: COLORS,
  style: {
    Text: { fontFamily: ['sans'], fontSize: 15, lineHeight: 21 },
    UserMessage: {
      color: 'text-user-message',
      backgroundColor: 'bg-user-message',
      fill: { vector: USER_BUBBLE },
      shadow: 'none',
      paddingTop: 8,
      paddingBottom: 9,
      paddingLeft: 14,
      paddingRight: 20,
    },
    AssistantMessage: {
      color: 'text-assistant-message',
      backgroundColor: 'bg-assistant-message',
      fill: { vector: CLAUDE_BUBBLE },
      shadow: 'none',
      paddingTop: 8,
      paddingBottom: 9,
      paddingLeft: 20,
      paddingRight: 14,
    },
    // Tool rows step back, like the small system notes in a chat: no fill or border of their own.
    ToolUse: {
      borderWidth: 0,
      radius: 10,
      paddingX: 8,
      paddingY: 2,
    },
  },
}


const LOOK: ThemeSetArgs = { ...LOOK_SILENT, sound: SOUND }

/** Sets the whole look, and steps down to fewer parts where this build refuses one. */
async function apply($: EngineInterface): Promise<string> {
  const unpainted = problems.find(line => line.startsWith("Desktop won't paint"))

  if (unpainted !== undefined) {
    $.ui.log(unpainted)
  }

  for (const look of [LOOK, LOOK_SILENT, { ...BACKDROP, colors: COLORS }, BACKDROP]) {
    try {
      const set = await $.theme.set(look)

      return set.isDrawn ? 'Liquid Glass aplicado.' : `Liquid Glass definido, mas não desenhado aqui: ${set.reason}`
    } catch (error) {
      $.ui.log(`liquid-glass: ${String(error)}`)
    }
  }

  return 'Não foi possível aplicar o Liquid Glass (ver o registo).'
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: 'liquid-glass',
      description: 'Liga o tema Liquid Glass (ou "off" para o desligar)',
    })

    if ((await $.store.get(OFF_KEY)) !== true) {
      await apply($)
    }

    return next(e)
  })

  on('command.run', { command: 'liquid-glass' }, async ($, e) => {
    if (e.args.trim().toLowerCase() === 'off') {
      await $.store.set(OFF_KEY, true)
      await $.theme.clear()

      return { text: 'Liquid Glass desligado. /liquid-glass volta a ligá-lo.' }
    }

    await $.store.delete(OFF_KEY)

    return { text: await apply($) }
  })

  on('ui.render', { component: 'Backdrop' }, ($, e, next) => {
    if (e.props.scene !== SCENE_ID || (e.surface !== 'desktop' && e.surface !== 'mobile')) {
      return next(e)
    }

    const { Svg } = $.ui.resolve(e)

    return <Svg source={TINT_SVG} alt="" />
  })
}
