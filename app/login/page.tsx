import { Building2 } from "lucide-react";
import Link from "next/link";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";
import { autenticar } from "./actions";

const erros: Record<string, string> = {
  configuracao: "Configure a conexão com o Supabase antes de continuar.",
  campos: "Confira os campos preenchidos e os requisitos da senha.",
  cadastro: "Não foi possível concluir o cadastro. Confira os dados e tente novamente.",
  login: "Não foi possível entrar. Confira suas credenciais e a confirmação do e-mail.",
  confirmacao: "O link de confirmação está inválido ou expirado.",
  sair: "Não foi possível encerrar a sessão. Tente novamente.",
};

const campo = "mt-2 w-full rounded-lg border border-slate-300 bg-white px-3 py-2.5 focus:border-teal-700 focus:outline-2 focus:outline-teal-700";

export default async function Login({ searchParams }: {
  searchParams: Promise<{ modo?: string; erro?: string; aviso?: string }>;
}) {
  const { modo, erro, aviso } = await searchParams;
  const supabase = await createClient();
  const sessao = await supabase?.auth.getUser();
  if (sessao?.data.user && erro !== "sair") redirect("/");
  const cadastro = modo === "cadastro";
  const mensagem = erro && Object.hasOwn(erros, erro) ? erros[erro] : null;

  return (
    <main className="grid min-h-dvh place-items-center p-5">
      <section className="w-full max-w-md rounded-2xl border border-slate-200 bg-white p-7 shadow-sm sm:p-10">
        <div className="mb-7 flex items-center gap-3 font-semibold">
          <span className="rounded-lg bg-teal-800 p-2 text-white"><Building2 size={20} /></span>
          Meu ERP CRM
        </div>
        <h1 className="text-3xl font-bold tracking-tight">{cadastro ? "Criar conta" : "Entrar"}</h1>
        {!supabase && <p className="mt-4 text-sm text-amber-800" role="status">{erros.configuracao}</p>}
        {mensagem && <p className="mt-4 text-sm text-red-700" role="alert">{mensagem}</p>}
        {aviso === "confirmar" && <p className="mt-4 text-sm text-teal-800" role="status">Confira sua caixa de entrada para confirmar o e-mail.</p>}
        <form action={autenticar} className="mt-6 space-y-4">
          <input type="hidden" name="modo" value={cadastro ? "cadastro" : "entrar"} />
          {cadastro && <label className="block text-sm font-medium">Nome
            <input className={campo} name="nome" autoComplete="name" maxLength={120} required />
          </label>}
          <label className="block text-sm font-medium">E-mail
            <input className={campo} name="email" type="email" autoComplete="email" required />
          </label>
          <label className="block text-sm font-medium">Senha
            <input className={campo} name="senha" type="password" autoComplete={cadastro ? "new-password" : "current-password"} minLength={cadastro ? 8 : undefined} required />
          </label>
          {cadastro && <p className="text-sm text-slate-600">Use pelo menos 8 caracteres.</p>}
          <button disabled={!supabase} className="w-full rounded-lg bg-teal-800 px-4 py-3 font-semibold text-white hover:bg-teal-900 disabled:opacity-50">
            {cadastro ? "Cadastrar" : "Entrar"}
          </button>
        </form>
        <Link className="mt-5 inline-block text-sm font-semibold text-teal-800 underline underline-offset-4" href={cadastro ? "/login" : "/login?modo=cadastro"}>
          {cadastro ? "Já tenho conta" : "Criar uma conta"}
        </Link>
      </section>
    </main>
  );
}
