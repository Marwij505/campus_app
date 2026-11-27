import { createClient } from 'npm:@supabase/supabase-js@2.99.2';
import { createHandler, digest, type Evidence } from './handler.ts';
const url = Deno.env.get('SUPABASE_URL')!;
const options = { auth: { persistSession: false, autoRefreshToken: false } };
const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, options);
const scoped = (token: string) => createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, {
  ...options, global: { headers: { Authorization: `Bearer ${token}` } },
});
const bucket = admin.storage.from('permission-evidence');
Deno.serve(createHandler({
  async user(token) {
    const { data, error } = await admin.auth.getUser(token);
    return error ? null : data.user?.id ?? null;
  },
  async command(token, action, input) {
    const { data, error } = await scoped(token).rpc('m2_permission_file', { p_action: action, p_data: input });
    if (error) throw error;
    return data as Evidence;
  },
  async readable(token, id) {
    const { data, error } = await scoped(token).from('m2_permission_files').select('*').eq('id', id).maybeSingle();
    if (error) throw error;
    return data as Evidence | null;
  },
  async put(path, bytes, contentType) {
    const { error } = await bucket.upload(path, bytes, { contentType, upsert: false });
    if (!error) return;
    if (String(error.statusCode) !== '409' && String(error.statusCode) !== '400') throw error;
    const { data, error: readError } = await bucket.download(path);
    if (readError || !data || data.size !== bytes.length ||
      await digest(new Uint8Array(await data.arrayBuffer())) !== await digest(bytes)) throw error;
  },
  async get(path) {
    const { data, error } = await bucket.download(path);
    if (error || !data || data.size > 524288) throw error ?? new Error('Unavailable');
    return new Uint8Array(await data.arrayBuffer());
  },
}));
