export type Evidence = {
  id: string; request_id: string; path: string; sha256: string;
  size_bytes: number; mime_type: string; state: string; request_version: number;
};
export interface Dependencies {
  user(token: string): Promise<string | null>;
  command(token: string, action: string, data: Record<string, unknown>): Promise<Evidence>;
  readable(token: string, id: string): Promise<Evidence | null>;
  put(path: string, bytes: Uint8Array, mime: string): Promise<void>;
  get(path: string): Promise<Uint8Array>;
}
const headers = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Cache-Control': 'private, no-store, max-age=0',
  'X-Content-Type-Options': 'nosniff',
};
const json = (status: number, data: unknown) => new Response(JSON.stringify(data), {
  status, headers: { ...headers, 'Content-Type': 'application/json' },
});
const failure = (status: number) => json(status, {
  message: 'Lampiran belum dapat diproses. Muat ulang; periksa sesi, versi draf, dan format berkas.',
});
const uuid = (s: unknown): s is string => typeof s === 'string' && /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(s);
const extensions: Record<string, RegExp> = {
  'application/pdf': /\.pdf$/i, 'image/jpeg': /\.jpe?g$/i, 'image/png': /\.png$/i,
};
export const digest = async (bytes: Uint8Array) => Array.from(new Uint8Array(
  await crypto.subtle.digest('SHA-256', bytes as Uint8Array<ArrayBuffer>),
)).map(v => v.toString(16).padStart(2, '0')).join('');
function mime(bytes: Uint8Array): string | null {
  if (bytes.length < 8) return null;
  if (bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) return 'image/jpeg';
  if ([137,80,78,71,13,10,26,10].every((v,i) => bytes[i] === v)) return 'image/png';
  if (new TextDecoder().decode(bytes.slice(0,5)) === '%PDF-') return 'application/pdf';
  return null;
}
export function createHandler(deps: Dependencies) {
  return async (req: Request): Promise<Response> => {
    if (req.method === 'OPTIONS') return new Response(null, { headers });
    if (req.method !== 'POST') return failure(405);
    const token = req.headers.get('Authorization')?.match(/^Bearer (\S+)$/i)?.[1];
    if (!token) return failure(401);
    try {
      if (!await deps.user(token)) return failure(401);
      // Bound bytes before parsing; never trust Content-Length alone.
      const reader = req.body?.getReader();
      if (!reader) return failure(400);
      const chunks: Uint8Array[] = []; let length = 0;
      while (true) {
        const { value, done } = await reader.read(); if (done) break;
        length += value.length;
        if (length > 710000) { await reader.cancel(); return failure(413); }
        chunks.push(value);
      }
      const buffer = new Uint8Array(length); let offset = 0;
      for (const chunk of chunks) { buffer.set(chunk, offset); offset += chunk.length; }
      const input = JSON.parse(new TextDecoder().decode(buffer));
      if (input?.action === 'download' && uuid(input.id)) {
        const file = await deps.readable(token, input.id);
        if (!file || file.state !== 'ready') return failure(403);
        const bytes = await deps.get(file.path);
        // Recheck RLS/session/assignment after Storage, before releasing private bytes.
        const current = await deps.readable(token, input.id);
        if (!current || current.state !== 'ready' || current.path !== file.path ||
          bytes.length !== file.size_bytes || await digest(bytes) !== file.sha256) return failure(403);
        return new Response(bytes as Uint8Array<ArrayBuffer>, {
          headers: { ...headers, 'Content-Type': 'application/octet-stream' },
        });
      }
      if (input?.action !== 'upload' || !uuid(input.request_id) || !uuid(input.upload_key) ||
        !Number.isInteger(input.version) || input.version < 1 ||
        typeof input.file_name !== 'string' || input.file_name.length < 1 || input.file_name.length > 120 ||
        /[\x00-\x1f\x7f/\\]/.test(input.file_name) || typeof input.base64 !== 'string') return failure(400);
      const bytes = Uint8Array.from(atob(input.base64), c => c.charCodeAt(0));
      const type = mime(bytes);
      if (bytes.length > 524288 || !type ||
        !extensions[type]?.test(input.file_name)) return failure(400);
      const sha256 = await digest(bytes);
      const file = await deps.command(token, 'reserve', {
        request_id: input.request_id, version: input.version, upload_key: input.upload_key,
        file_name: input.file_name, size_bytes: bytes.length, mime_type: type, sha256,
      });
      if (file.state === 'ready') return json(200, file);
      // put is immutable. An existing object is accepted only if the same hash matches.
      await deps.put(file.path, bytes, type);
      return json(200, await deps.command(token, 'finish', {
        request_id: file.request_id, id: file.id, version: file.request_version,
      }));
    } catch (error) {
      const code = (error as { code?: string })?.code;
      return failure(code === 'PT409' ? 409 : code === '42501' ? 403 : code === '22023' ? 400 : 503);
    }
  };
}
