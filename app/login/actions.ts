"use server";

import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export async function autenticar(formData: FormData) {
  const cadastro = formData.get("modo") === "cadastro";
  const pagina = cadastro ? "/login?modo=cadastro" : "/login?modo=entrar";
  const email = String(formData.get("email") ?? "").trim();
  const password = String(formData.get("senha") ?? "");
  const nome = String(formData.get("nome") ?? "").trim();
  const supabase = await createClient();

  if (!supabase) redirect(`${pagina}&erro=configuracao`);
  if (!email || !password || (cadastro && (!nome || password.length < 8))) {
    redirect(`${pagina}&erro=campos`);
  }

  if (cadastro) {
    const { data, error } = await supabase.auth.signUp({
      email,
      password,
      options: { data: { nome } },
    });
    if (error) redirect(`${pagina}&erro=cadastro`);
    if (!data.session) redirect("/login?aviso=confirmar");
  } else {
    const { error } = await supabase.auth.signInWithPassword({ email, password });
    if (error) redirect(`${pagina}&erro=login`);
  }

  redirect("/");
}

export async function sair() {
  const supabase = await createClient();
  const { error } = (await supabase?.auth.signOut({ scope: "local" })) ?? {};
  if (error) redirect("/login?erro=sair");
  redirect("/login");
}
