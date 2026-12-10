import { FileRejected } from './files';

export interface FontInfo {
  family: string;
  /** Short license name for the catalog (at most 200 characters, as the database requires). */
  license: string;
  /** False when the font forbids being shipped inside an application (OS/2 fsType "restricted"). */
  embeddable: boolean;
}

/**
 * Reads the names and the embedding permission of a TrueType or OpenType font (tables `name` and
 * `OS/2`). Enough to fill in the catalog and to refuse a font that may not be distributed.
 */
export function readFontInfo(buffer: ArrayBuffer): FontInfo {
  try {
    const view = new DataView(buffer);
    const tables = new Map<string, number>();
    for (let i = 0; i < view.getUint16(4); i++) {
      const record = 12 + i * 16;
      const tag = String.fromCharCode(...new Uint8Array(buffer, record, 4));
      tables.set(tag, view.getUint32(record + 8));
    }
    const nameTable = tables.get('name');
    if (nameTable === undefined) throw new Error('name');
    const strings = nameTable + view.getUint16(nameTable + 4);
    const names = new Map<number, string>();
    for (let i = 0; i < view.getUint16(nameTable + 2); i++) {
      const r = nameTable + 6 + i * 12;
      const [platform, encoding, language, id, length, offset] = [0, 2, 4, 6, 8, 10].map((o) => view.getUint16(r + o));
      const bytes = new Uint8Array(buffer, strings + offset, length);
      // Windows Unicode names, the US English ones first; old Macintosh names otherwise.
      if (platform === 3 && (encoding === 1 || encoding === 10) && (!names.has(id) || language === 0x409)) {
        names.set(id, new TextDecoder('utf-16be').decode(bytes));
      } else if (platform === 1 && encoding === 0 && !names.has(id)) {
        names.set(id, new TextDecoder('latin1').decode(bytes));
      }
    }
    const os2 = tables.get('OS/2');
    const fsType = os2 === undefined ? 0 : view.getUint16(os2 + 8);
    return {
      family: (names.get(16) ?? names.get(1) ?? '').trim(),
      license: shortLicense(names.get(13) ?? ''),
      embeddable: (fsType & 0x0002) === 0,
    };
  } catch {
    throw new FileRejected('Police illisible : le fichier est abîmé ou n’est pas une police TrueType ou OpenType.');
  }
}

function shortLicense(text: string): string {
  if (/open font license/i.test(text)) return 'SIL Open Font License 1.1';
  if (/apache license/i.test(text)) return 'Apache License 2.0';
  return text.trim().slice(0, 200);
}
