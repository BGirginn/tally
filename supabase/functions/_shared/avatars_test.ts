import { stripAvatarMetadata } from "./avatars.ts";

function equalBytes(actual: Uint8Array, expected: number[]) {
  if (
    actual.length !== expected.length ||
    !actual.every((byte, i) => byte === expected[i])
  ) throw Error("Byte mismatch");
}
const text = (s: string) => [...new TextEncoder().encode(s)];

Deno.test("JPEG removes EXIF and trailing data but retains escaped scan bytes", () => {
  const start = [255, 216];
  const scan = [255, 218, 0, 2, 9, 255, 0, 255, 208, 7, 255, 217];
  const input = new Uint8Array([
    ...start,
    255,
    225,
    0,
    6,
    ...text("Exif"),
    ...scan,
    12,
  ]);
  equalBytes(stripAvatarMetadata(input, "image/jpeg"), [...start, ...scan]);
});

Deno.test("PNG keeps complete image chunks and removes text metadata", () => {
  const clean = [
    ...atob(
      "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=",
    ),
  ]
    .map((s) => s.charCodeAt(0));
  const input = new Uint8Array([
    ...clean.slice(0, -12),
    0,
    0,
    0,
    4,
    ...text("tEXt"),
    ...text("test"),
    0,
    0,
    0,
    0,
    ...clean.slice(-12),
  ]);
  equalBytes(stripAvatarMetadata(input, "image/png"), clean);
});

Deno.test("WebP strips EXIF, updates length and retains pixel data", () => {
  const data = [...text("WEBPVP8L"), 1, 0, 0, 0, 42, 0];
  const input = new Uint8Array([
    ...text("RIFF"),
    24,
    0,
    0,
    0,
    ...data,
    ...text("EXIF"),
    2,
    0,
    0,
    0,
    1,
    2,
  ]);
  equalBytes(stripAvatarMetadata(input, "image/webp"), [
    ...text("RIFF"),
    14,
    0,
    0,
    0,
    ...data,
  ]);
});

Deno.test("malformed or oversized avatars are rejected", () => {
  for (const size of [0, 30, 2097153]) {
    let rejected = false;
    try {
      stripAvatarMetadata(new Uint8Array(size), "image/jpeg");
    } catch {
      rejected = true;
    }
    if (!rejected) throw Error("Invalid image accepted");
  }
});
