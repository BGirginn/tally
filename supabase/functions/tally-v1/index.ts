import { handle } from "./handler.ts";

Deno.serve((request) =>
  handle(request, {
    supabaseUrl: Deno.env.get("SUPABASE_URL") ?? "",
    publishableKey: Deno.env.get("SUPABASE_ANON_KEY") ?? "",
    send: fetch,
  })
);
