import { notFound } from "next/navigation";
import { modulos } from "@/lib/modulos";

export default async function Modulo({ params }: { params: Promise<{ modulo: string }> }) {
  const { modulo } = await params;
  const item = modulos.find(({ segmento }) => segmento === modulo && segmento !== "");
  if (!item) notFound();

  return (
    <>
      <h1 className="text-3xl font-bold tracking-tight">{item.titulo}</h1>
      <p className="mt-2 text-sm text-slate-600">Este módulo será implementado em uma próxima etapa.</p>
    </>
  );
}
