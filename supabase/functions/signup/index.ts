// Kullanıcı adı + şifre ile kayıt (e-posta yok). İsimden sahte, onaylı bir e-posta türetilir.
import { createClient } from 'jsr:@supabase/supabase-js@2';
const CORS = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type', 'Access-Control-Allow-Methods': 'POST, OPTIONS' };
const json = (b: unknown, s = 200) => new Response(JSON.stringify(b), { status: s, headers: { ...CORS, 'Content-Type': 'application/json' } });
async function mailOf(name: string) {
  const key = name.trim().toLowerCase();
  const buf = await crypto.subtle.digest('SHA-256', new TextEncoder().encode('odak:' + key));
  const hex = [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, '0')).join('').slice(0, 32);
  return 'u' + hex + '@odak-kullanici.com';
}
Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  if (req.method !== 'POST') return json({ error: 'POST gerekli' }, 405);
  let b: { name?: string; password?: string };
  try { b = await req.json(); } catch { return json({ error: 'Geçersiz istek' }, 400); }
  const name = String(b.name ?? '').trim().replace(/\s+/g, ' ');
  const password = String(b.password ?? '');
  if (name.length < 2 || name.length > 20) return json({ error: 'İsim 2-20 karakter olmalı' }, 400);
  if (!/^[\p{L}\p{N}._ -]+$/u.test(name)) return json({ error: 'İsimde yalnızca harf, rakam, boşluk, nokta, tire ve alt çizgi olabilir' }, 400);
  if (password.length < 6 || password.length > 72) return json({ error: 'Şifre en az 6 karakter olmalı' }, 400);
  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, { auth: { persistSession: false, autoRefreshToken: false } });
  const { error } = await admin.auth.admin.createUser({ email: await mailOf(name), password, email_confirm: true, user_metadata: { full_name: name } });
  if (error) {
    const taken = /already|registered|exists|database error/i.test(error.message);
    return json({ error: taken ? 'Bu isim alınmış, başka bir isim dene' : error.message }, taken ? 409 : 400);
  }
  return json({ ok: true });
});
