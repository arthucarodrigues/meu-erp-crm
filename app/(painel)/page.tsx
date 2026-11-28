import Link from "next/link";
import { modulos } from "@/lib/modulos";

const exemplos = ["24", "8", "5", "R$ 12.450,00"];

export default function Dashboard() {
  return (
    <>
      <h1 className="text-3xl font-bold tracking-tight sm:text-4xl">Dashboard</h1>
      <p className="mt-2 text-sm text-slate-600">Visão geral com dados de exemplo.</p>
      <div className="mt-8 grid gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {modulos.slice(1).map(({ segmento, titulo, icone: Icone }, indice) => (
          <Link href={`/${segmento}`} key={segmento} className="rounded-2xl border border-slate-200 bg-white p-5 shadow-sm hover:border-teal-600">
            <Icone className="mb-5 text-teal-800" size={23} aria-hidden="true" />
            <p className="text-sm font-medium text-slate-600">{titulo}</p>
            <p className="mt-2 text-2xl font-bold tabular-nums">{exemplos[indice]}</p>
          </Link>
        ))}
      </div>
    </>
  );
}
