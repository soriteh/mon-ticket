import Link from "next/link";
import type { ReactNode } from "react";
import { ArrowLeft, ArrowLeftRight, ArrowDownToLine, Boxes, LayoutDashboard } from "lucide-react";

const links = [
  { href: "/", label: "Tableau de bord", icon: LayoutDashboard },
  { href: "/receptions", label: "Réceptions", icon: ArrowDownToLine },
  { href: "/distributions", label: "Distributions", icon: ArrowLeftRight },
  { href: "/stocks", label: "Stocks", icon: Boxes },
];

export function OperationShell({ title, subtitle, children }: { title: string; subtitle: string; children: ReactNode }) {
  return (
    <main className="min-h-screen bg-[#f4f7fb]">
      <header className="border-b border-slate-200 bg-white">
        <div className="mx-auto flex max-w-7xl flex-col gap-4 px-5 py-5 sm:flex-row sm:items-center sm:justify-between md:px-8">
          <div>
            <Link href="/" className="mb-2 inline-flex items-center gap-2 text-xs font-semibold text-[#0057b9] hover:underline"><ArrowLeft size={14}/> Retour au tableau de bord</Link>
            <h1 className="text-2xl font-bold text-[#071a36]">{title}</h1>
            <p className="mt-1 text-sm text-slate-500">{subtitle}</p>
          </div>
          <nav className="flex flex-wrap gap-2">
            {links.map(({ href, label, icon: Icon }) => <Link key={href} href={href} className={`inline-flex items-center gap-2 rounded-xl border px-3 py-2 text-xs font-semibold transition ${href === (title === "Réceptions de tickets" ? "/receptions" : title === "Distribution aux vendeurs" ? "/distributions" : "") ? "border-[#0057b9] bg-blue-50 text-[#0057b9]" : "border-slate-200 bg-white text-slate-600 hover:bg-slate-50"}`}><Icon size={15}/>{label}</Link>)}
          </nav>
        </div>
      </header>
      <div className="mx-auto max-w-7xl px-5 py-7 md:px-8">{children}</div>
    </main>
  );
}

export function PendingConnectionNotice() {
  return <div className="mb-6 flex gap-3 rounded-2xl border border-amber-200 bg-amber-50 p-4 text-amber-900">
    <span className="mt-0.5 text-lg">!</span>
    <div><p className="text-sm font-bold">Mode de préparation — base de données non connectée</p><p className="mt-1 text-xs leading-5">L'interface et les contrôles de saisie sont en préparation. L'enregistrement et la confirmation des opérations seront activés après configuration de PostgreSQL et de l'authentification. Aucune opération n'est enregistrée pour le moment.</p></div>
  </div>;
}
