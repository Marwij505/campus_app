import { createHandler, digest, type Dependencies, type Evidence } from './handler.ts';
const id = '40000000-0000-4000-8000-000000000001';
const bytes = new TextEncoder().encode('%PDF-1.4\nfixture');
const assert = (value: unknown, message: string) => { if (!value) throw new Error(message); };
async function fixture() {
  const record: Evidence = { id, request_id: id, path: `owner/${id}/${id}`, sha256: await digest(bytes),
    size_bytes: bytes.length, mime_type: 'application/pdf', state: 'ready', request_version: 2 };
  const calls: string[] = [];
  const deps: Dependencies = {
    async user() { calls.push('auth'); return 'owner'; },
    async readable() { calls.push('read'); return record; },
    async command(_token, action, data) {
      calls.push(action);
      if (action === 'reserve') {
        assert(data.sha256 === record.sha256 && data.size_bytes === bytes.length, 'server computes digest/size');
        return { ...record, state: 'pending' };
      }
      assert(data.version === 2, 'finish uses reserved server version');
      return record;
    },
    async put(path) { assert(path === record.path, 'canonical path only'); calls.push('put'); },
    async get(path) { assert(path === record.path, 'canonical read'); calls.push('get'); return bytes; },
  };
  return { deps, calls, record };
}
const request = (input: unknown, token = 'fixture') => new Request('http://fixture.invalid', {
  method: 'POST', headers: { Authorization: `Bearer ${token}` }, body: JSON.stringify(input),
});
const upload = () => ({ action: 'upload', request_id: id, version: 1, upload_key: id,
  file_name: 'bukti.pdf', base64: btoa(String.fromCharCode(...bytes)) });

Deno.test('6.3 gateway upload: server digest, ordered reserve/write/finish', async () => {
  const f = await fixture(); const response = await createHandler(f.deps)(request(upload()));
  assert(response.status === 200, 'uploaded');
  assert(f.calls.join(',') === 'auth,reserve,put,finish', 'ordered operations');
  assert(response.headers.get('Cache-Control')?.includes('no-store'), 'private response');
});
Deno.test('6.3 gateway rejects invalid JWT before Storage', async () => {
  const f = await fixture(); f.deps.user = async () => null;
  assert((await createHandler(f.deps)(request(upload()))).status === 401, 'invalid user');
  assert(f.calls.length === 0, 'no file operations');
});
Deno.test('6.3 gateway rejects spoofed formats, traversal and excessive bytes', async () => {
  for (const input of [
    { ...upload(), file_name: '../bukti.pdf' }, { ...upload(), file_name: 'bukti.png' },
    { ...upload(), base64: btoa('<script>not a PDF</script>') },
    { ...upload(), base64: 'A'.repeat(720000) },
  ]) {
    const f = await fixture();
    assert((await createHandler(f.deps)(request(input))).status >= 400, 'invalid rejected');
    assert(f.calls.join(',') === 'auth', 'no reservation for invalid bytes');
  }
});
Deno.test('6.3 gateway download rechecks RLS after Storage', async () => {
  const f = await fixture(); const response = await createHandler(f.deps)(request({ action: 'download', id }));
  assert(response.status === 200 && (await response.arrayBuffer()).byteLength === bytes.length, 'file received');
  assert(f.calls.join(',') === 'auth,read,get,read', 'double authorization');
  assert(response.headers.get('Content-Type') === 'application/octet-stream', 'not rendered as HTML');
});
Deno.test('6.3 gateway revocation during download never releases bytes', async () => {
  const f = await fixture(); let reads = 0;
  f.deps.readable = async () => ++reads === 1 ? f.record : null;
  const response = await createHandler(f.deps)(request({ action: 'download', id }));
  assert(response.status === 403, 'revoked');
  assert(!(await response.text()).includes('%PDF'), 'no private bytes');
});
Deno.test('6.3 gateway hides corrupt objects and upstream errors', async () => {
  const f = await fixture(); f.deps.get = async () => new Uint8Array(bytes.length);
  assert((await createHandler(f.deps)(request({ action: 'download', id }))).status === 403, 'digest mismatch');
  f.deps.get = async () => { throw new Error('SECRET path token'); };
  const response = await createHandler(f.deps)(request({ action: 'download', id }));
  assert(response.status === 503 && !(await response.text()).includes('SECRET'), 'redacted failure');
});
Deno.test('6.3 gateway ready retry skips storage; denied reserve never writes', async () => {
  const f = await fixture(); f.deps.command = async () => f.record;
  assert((await createHandler(f.deps)(request(upload()))).status === 200, 'idempotent ready');
  assert(!f.calls.includes('put'), 'no overwrite');
  f.deps.command = async () => { throw { code: '42501' }; };
  assert((await createHandler(f.deps)(request(upload()))).status === 403, 'denied');
  assert(!f.calls.includes('put'), 'no unauthorized write');
});
