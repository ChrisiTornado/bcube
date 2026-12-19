export interface Rgb {
  r: number;
  g: number;
  b: number;
}

export type LightMode = 'white' | 'color' | 'scene';
export type SceneId = 'sunset' | 'ocean' | 'forest' | 'campfire';

/** The strip shows one mode at a time; the other modes keep their settings. */
export interface LightProfile {
  /** 0-100; 0 turns the strip off */
  brightness: number;
  mode: LightMode;
  /** Colour temperature in Kelvin, used in white mode */
  colorTem: number;
  /** Used in colour mode */
  color: Rgb;
  scene: SceneId;
}

export const SWATCHES: { name: string; color: Rgb }[] = [
  { name: $localize`Rot`, color: { r: 255, g: 40, b: 30 } },
  { name: $localize`Orange`, color: { r: 255, g: 135, b: 40 } },
  { name: $localize`Gelb`, color: { r: 255, g: 240, b: 60 } },
  { name: $localize`Grün`, color: { r: 80, g: 255, b: 70 } },
  { name: $localize`Blau`, color: { r: 0, g: 20, b: 255 } },
  { name: $localize`Türkis`, color: { r: 100, g: 250, b: 255 } },
  { name: $localize`Violett`, color: { r: 135, g: 25, b: 245 } },
  { name: $localize`Weiß`, color: { r: 255, g: 255, b: 255 } }
];

/** PLACEHOLDER scenes: names and colours are ours, not Govee's scene definitions. */
export const SCENES: { id: SceneId; name: string; colors: Rgb[] }[] = [
  { id: 'sunset', name: $localize`Sonnenuntergang`, colors: [{ r: 255, g: 94, b: 40 }, { r: 255, g: 45, b: 110 }, { r: 150, g: 40, b: 200 }] },
  { id: 'ocean', name: $localize`Ozean`, colors: [{ r: 0, g: 90, b: 255 }, { r: 0, g: 200, b: 220 }, { r: 30, g: 40, b: 200 }] },
  { id: 'forest', name: $localize`Wald`, colors: [{ r: 40, g: 190, b: 70 }, { r: 150, g: 220, b: 50 }, { r: 0, g: 130, b: 90 }] },
  { id: 'campfire', name: $localize`Lagerfeuer`, colors: [{ r: 255, g: 110, b: 0 }, { r: 255, g: 60, b: 0 }, { r: 255, g: 160, b: 20 }] }
];

/**
 * Ranges of the Govee WiFi LED strip, model H6159, taken 1:1 from the Govee Developer API Reference
 * (commands "turn", "brightness", "color", "colorTem").
 * https://govee-public.s3.amazonaws.com/developer-docs/GoveeDeveloperAPIReference.pdf
 */
export const LIGHT_LIMITS = {
  brightness: { min: 0, max: 100, step: 1 },
  colorTem: { min: 2000, max: 9000, step: 1 }
} as const;

export const DEFAULT_LIGHT_PROFILE: LightProfile = {
  brightness: 70,
  mode: 'white',
  colorTem: 4000,
  color: { r: 255, g: 135, b: 40 },
  scene: 'sunset'
};

/** The `cmd` object of Govee's device control request. */
export type GoveeCommand =
  | { name: 'turn'; value: 'on' | 'off' }
  | { name: 'brightness'; value: number }
  | { name: 'color'; value: Rgb }
  | { name: 'colorTem'; value: number };

/** Scenes have no command in the API reference: they are UI preparation only. */
export function hasGoveeCommand(mode: LightMode): boolean {
  return mode === 'white' || mode === 'color';
}

/**
 * The commands that put the strip into this profile, one request each. Note Govee's limit of 10
 * control requests per minute and device: send on save or on entry, never while a slider moves.
 */
export function toGoveeCommands(profile: LightProfile): GoveeCommand[] {
  if (profile.brightness === 0) {
    return [{ name: 'turn', value: 'off' }];
  }

  const commands: GoveeCommand[] = [
    { name: 'turn', value: 'on' },
    { name: 'brightness', value: profile.brightness }
  ];
  if (profile.mode === 'white') {
    commands.push({ name: 'colorTem', value: profile.colorTem });
  } else if (profile.mode === 'color') {
    commands.push({ name: 'color', value: profile.color });
  }
  return commands;
}

/** What the preview cycles through, and how fast. Never faster than 600 ms (no flashing). */
export function previewSequence(profile: LightProfile): { colors: string[]; intervalMs: number } {
  switch (profile.mode) {
    case 'white':
      return { colors: [`rgb(${kelvinToRgb(profile.colorTem).join(' ')})`], intervalMs: 0 };
    case 'color':
      return { colors: [rgbToHex(profile.color)], intervalMs: 0 };
    case 'scene':
      return { colors: SCENES.find(scene => scene.id === profile.scene)!.colors.map(rgbToHex), intervalMs: 2500 };
  }
}

export function rgbToHex({ r, g, b }: Rgb): string {
  return '#' + [r, g, b].map(channel => channel.toString(16).padStart(2, '0')).join('');
}

export function hexToRgb(hex: string): Rgb {
  const value = Number.parseInt(hex.slice(1), 16);
  return { r: (value >> 16) & 255, g: (value >> 8) & 255, b: value & 255 };
}

/**
 * Approximates the RGB colour of white light at a colour temperature (Tanner Helland's fit of the
 * black-body curve). Good enough for a preview; it is not a calibration of the studio's LEDs.
 */
export function kelvinToRgb(kelvin: number): [number, number, number] {
  const t = kelvin / 100;
  const clamp = (v: number) => Math.round(Math.min(255, Math.max(0, v)));

  const red = t <= 66 ? 255 : 329.698727446 * Math.pow(t - 60, -0.1332047592);
  const green = t <= 66 ? 99.4708025861 * Math.log(t) - 161.1195681661 : 288.1221695283 * Math.pow(t - 60, -0.0755148492);
  const blue = t >= 66 ? 255 : t <= 19 ? 0 : 138.5177312231 * Math.log(t - 10) - 305.0447927307;

  return [clamp(red), clamp(green), clamp(blue)];
}

/** Common lighting terms, so the setting does not rely on seeing the colour. */
export function describeKelvin(kelvin: number): string {
  if (kelvin < 3300) {
    return $localize`Warmweiß`;
  }
  return kelvin <= 5300 ? $localize`Neutralweiß` : $localize`Tageslichtweiß`;
}
