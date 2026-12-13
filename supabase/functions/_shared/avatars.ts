// Strip metadata from validated still images before private Storage writes.
// The caller must decode/validate the image and derive the owner from auth.
export function stripAvatarMetadata(
  input: Uint8Array,
  mime: string,
): Uint8Array {
  function requireValid(valid: boolean) {
    if (!valid) throw new Error("invalid_avatar");
  }
  requireValid(input.length > 12 && input.length <= 2 * 1024 * 1024);
  const view = new DataView(input.buffer, input.byteOffset, input.byteLength);
  const output = new Uint8Array(input.length);
  let used = 0;
  function keep(start: number, end: number) {
    requireValid(start >= 0 && start < end && end <= input.length);
    output.set(input.subarray(start, end), used);
    used += end - start;
  }
  function tag(offset: number) {
    return String.fromCharCode(...input.subarray(offset, offset + 4));
  }

  if (mime === "image/png") {
    requireValid(
      view.getUint32(0) === 0x89504e47 && view.getUint32(4) === 0x0d0a1a0a,
    );
    keep(0, 8);
    let pos = 8;
    let pixels = false;
    while (pos + 12 <= input.length) {
      const type = tag(pos + 4);
      const end = pos + view.getUint32(pos) + 12;
      requireValid(end <= input.length && (pos !== 8 || type === "IHDR"));
      if (type === "IDAT") pixels = true;
      if (["IHDR", "PLTE", "IDAT", "tRNS", "IEND"].includes(type)) {
        keep(pos, end);
      }
      if (type === "IEND") {
        requireValid(pixels && end === pos + 12);
        return output.slice(0, used);
      }
      pos = end;
    }
  }

  if (mime === "image/webp") {
    requireValid(
      tag(0) === "RIFF" && tag(8) === "WEBP" &&
        view.getUint32(4, true) === input.length - 8,
    );
    keep(0, 12);
    let pos = 12;
    let pixels = false;
    while (pos + 8 <= input.length) {
      const type = tag(pos);
      const size = view.getUint32(pos + 4, true);
      const end = pos + 8 + size + size % 2;
      requireValid(end <= input.length);
      if (type === "VP8 " || type === "VP8L") pixels = true;
      if (type === "VP8X") {
        requireValid(pos === 12 && size === 10);
        keep(pos, end);
        output[20] &= 0x10; // Preserve alpha only.
      } else if (["VP8 ", "VP8L", "ALPH"].includes(type)) {
        keep(pos, end);
      }
      pos = end;
    }
    requireValid(pixels && pos === input.length);
    new DataView(output.buffer).setUint32(4, used - 8, true);
    return output.slice(0, used);
  }

  if (mime === "image/jpeg") {
    requireValid(view.getUint16(0) === 0xffd8);
    keep(0, 2);
    let pos = 2;
    let scan = false;
    let pixels = false;
    while (pos + 1 < input.length) {
      if (scan) {
        const start = pos;
        while (pos + 1 < input.length) {
          if (input[pos] !== 0xff) {
            pos++;
            continue;
          }
          const next = input[pos + 1];
          if (next !== 0 && !(next >= 0xd0 && next <= 0xd7)) break;
          pos += 2;
        }
        if (pos > start) keep(start, pos);
        scan = false;
      }
      requireValid(input[pos] === 0xff);
      while (input[pos + 1] === 0xff) pos++;
      const marker = input[pos + 1];
      if (marker === 0xd9) {
        requireValid(pixels);
        keep(pos, pos + 2);
        return output.slice(0, used);
      }
      requireValid(pos + 4 <= input.length);
      const length = view.getUint16(pos + 2);
      const end = pos + 2 + length;
      requireValid(length >= 2 && end <= input.length);
      if (marker !== 0xfe && !(marker >= 0xe0 && marker <= 0xef)) {
        keep(pos, end);
      }
      scan = marker === 0xda;
      if (scan) pixels = true;
      pos = end;
    }
  }
  throw new Error("invalid_avatar");
}
