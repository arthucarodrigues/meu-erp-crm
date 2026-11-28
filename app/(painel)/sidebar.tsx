"use client";

import { Building2, LogOut } from "lucide-react";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { modulos } from "@/lib/modulos";
import { sair } from "@/app/login/actions";

export function Sidebar() {
  const pathname = usePathname();

  return (
    <aside className="flex flex-col gap-5 bg-slate-950 p-4 text-white md:min-h-dvh md:p-6">
      <Link className="flex items-center gap-3 px-2 text-lg font-bold" href="/">
        <span className="rounded-lg bg-teal-700 p-2"><Building2 size={19} /></span>
        Meu ERP CRM
      </Link>
      <nav aria-label="Menu principal" className="flex flex-wrap gap-1 md:flex-col">
        {modulos.map(({ segmento, titulo, icone: Icone }) => {
          const href = `/${segmento}`;
          const ativo = pathname === href;
          return (
            <Link key={href} href={href} aria-current={ativo ? "page" : undefined}
              className={`flex items-center gap-2 rounded-lg px-3 py-2.5 text-sm font-medium ${ativo ? "bg-teal-800 text-white" : "text-slate-200 hover:bg-slate-800"}`}>
              <Icone size={18} aria-hidden="true" /> {titulo}
            </Link>
          );
        })}
      </nav>
      <form action={sair} className="md:mt-auto">
        <button className="flex items-center gap-2 rounded-lg px-3 py-2 text-sm text-slate-200 hover:bg-slate-800">
          <LogOut size={18} aria-hidden="true" /> Sair
        </button>
      </form>
    </aside>
  );
}
