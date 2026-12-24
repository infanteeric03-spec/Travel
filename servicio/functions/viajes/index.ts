import { createClient } from "npm:@supabase/supabase-js@2";
import { handle } from "./core.js";
const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!, { auth: { persistSession: false } });
const box = db.storage.from("viajes");
const must = (r: any) => { if (r.error) throw r.error; return r.data; };
const deps = {
  origins: ["https://infanteeric03-spec.github.io"],
  rpc: async (n: string, a: any) => must(await db.rpc(n, a)),
  store: {
    write: async (p: string) => must(await box.createSignedUploadUrl(p, { upsert: true })).signedUrl,
    read: async (p: string[], s: number) => Object.fromEntries(must(await box.createSignedUrls(p, s)).map((x: any) => [x.path.split("/")[1], x.signedUrl])),
    remove: async (p: string[]) => { for (let i = 0; i < p.length; i += 100) must(await box.remove(p.slice(i, i + 100))); },
  },
};
Deno.serve((r) => handle(r, deps));
