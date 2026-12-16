// admin.ts
// Cliente con la clave SECRETA: se salta el RLS.
// Úsalo solo en el servidor y solo para lo que el público no puede hacer
// directamente: enviar el formulario y leer la lista pública.

// Si alguien importa este archivo desde un Client Component, el build falla.
import "server-only";

import { createClient } from "@supabase/supabase-js";

import type { Database } from "./database.types";
import { supabaseUrl } from "./env";

export function createAdminClient() {
  const secretKey = process.env.SUPABASE_SECRET_KEY;

  if (!secretKey) {
    throw new Error("Falta SUPABASE_SECRET_KEY. Revisa tu archivo .env.local.");
  }

  return createClient<Database>(supabaseUrl, secretKey, {
    // No hay usuario: no guardamos ni renovamos ninguna sesión.
    auth: { persistSession: false, autoRefreshToken: false },
  });
}
