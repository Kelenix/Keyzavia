import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { FileRejected, fitIn, sniff } from '../src/lib/files';
import { readFontInfo } from '../src/lib/fonts';
import { slugify, SLUG_PATTERN } from '../src/lib/format';

const bytes = (...values: number[]) => new Uint8Array([...values, ...new Array(16).fill(0)]);
const font = (name: string) => {
  const file = readFileSync(new URL(`../../assets/fonts/catalog/${name}`, import.meta.url));
  return file.buffer.slice(file.byteOffset, file.byteOffset + file.byteLength) as ArrayBuffer;
};

describe('sniff: the real type, whatever the name of the file', () => {
  it('recognizes pictures and fonts by their first bytes', () => {
    expect(sniff(bytes(0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a))).toBe('png');
    expect(sniff(bytes(0xff, 0xd8, 0xff, 0xe0))).toBe('jpeg');
    expect(sniff(bytes(0x52, 0x49, 0x46, 0x46, 1, 2, 3, 4, 0x57, 0x45, 0x42, 0x50))).toBe('webp');
    expect(sniff(bytes(0x00, 0x01, 0x00, 0x00))).toBe('ttf');
    expect(sniff(bytes(0x4f, 0x54, 0x54, 0x4f))).toBe('otf');
  });

  it('refuses anything else, such as a script renamed .png or a RIFF audio file', () => {
    expect(sniff(new TextEncoder().encode('<svg onload="alert(1)">'))).toBeNull();
    expect(sniff(new TextEncoder().encode('<?php echo 1; ?>'))).toBeNull();
    expect(sniff(bytes(0x52, 0x49, 0x46, 0x46, 1, 2, 3, 4, 0x57, 0x41, 0x56, 0x45))).toBeNull();
  });
});

describe('fitIn', () => {
  it('shrinks into the box and keeps the proportions', () => {
    expect(fitIn(2880, 1920, 1440)).toEqual({ width: 1440, height: 960 });
    expect(fitIn(600, 1200, 512)).toEqual({ width: 256, height: 512 });
  });
  it('never enlarges', () => {
    expect(fitIn(300, 200, 512)).toEqual({ width: 300, height: 200 });
  });
});

describe('slugify', () => {
  it('makes identifiers the database accepts', () => {
    expect(slugify('Aurore Boréale ✨')).toBe('aurore-boreale');
    expect(slugify('  Été -- 2026 ! ')).toBe('ete-2026');
    expect(SLUG_PATTERN.test(slugify('Nuit d’été à Noël'))).toBe(true);
    expect(slugify('x'.repeat(100))).toHaveLength(64);
  });
});

describe('readFontInfo', () => {
  it('reads the family and the open license of a catalog font', () => {
    const info = readFontInfo(font('Comfortaa-Variable.ttf'));
    expect(info.family).toBe('Comfortaa');
    expect(info.license).toBe('SIL Open Font License 1.1');
    expect(info.embeddable).toBe(true);
  });

  it('marks a font whose license forbids embedding (fsType restricted)', () => {
    const buffer = font('Pacifico-Regular.ttf');
    const view = new DataView(buffer);
    for (let i = 0; i < view.getUint16(4); i++) {
      const record = 12 + i * 16;
      if (String.fromCharCode(...new Uint8Array(buffer, record, 4)) === 'OS/2') {
        view.setUint16(view.getUint32(record + 8) + 8, 0x0002);
      }
    }
    expect(readFontInfo(buffer).embeddable).toBe(false);
  });

  it('refuses a file that is not a font', () => {
    expect(() => readFontInfo(new TextEncoder().encode('not a font at all, really not').buffer)).toThrow(FileRejected);
  });
});
