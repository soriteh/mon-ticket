"use client";

import { useState } from "react";
import Link from "next/link";
import {
  Activity, ArrowDownToLine, ArrowLeftRight, BarChart3, Bell, Boxes,
  ChevronDown, CircleDollarSign, ClipboardList, LayoutDashboard, Menu,
  PackageCheck, Plus, Search, Settings, ShieldCheck, Store, Users, Wallet,
} from "lucide-react";

const nav = [
  { label: "Vue d'ensemble", icon: LayoutDashboard },
  { label: "Réceptions", icon: ArrowDownToLine },
  { label: "Distributions", icon: ArrowLeftRight },
  { label: "Vendeurs", icon: Users },
  { label: "Ventes", icon: Store },
  { label: "Versements", icon: Wallet },
  { label: "Commissions", icon: CircleDollarSign },
  { label: "Stocks", icon: Boxes },
  { label: "Rapports", icon: BarChart3 },
];

const recent = [
  { ref: "VTE-0008", seller: "Mamadou Diallo", quantity: "120 tickets", amount: "240 000 GNF", status: "Validée", tone: "green" },
  { ref: "VER-0014", seller: "Aissatou Bah", quantity: "—", amount: "180 000 GNF", status: "Affecté", tone: "blue" },
  { ref: "DST-0006", seller: "Ibrahima Camara", quantity: "200 tickets", amount: "—", status: "Distribuée", tone: "orange" },
  { ref: "VTE-0007", seller: "Aissatou Bah", quantity: "85 tickets", amount: "170 000 GNF", status: "À contrôler", tone: "gray" },
];

const money = (value: string) => value;

export default function Home() {
  const [active, setActive] = useState("Vue d'ensemble");
  const [sidebarOpen, setSidebarOpen] = useState(true);
  const [period, setPeriod] = useState("Aujourd'hui");

  return (
    <div className="min-h-screen md:flex">
      <aside className={`${sidebarOpen ? "w-[252px]" : "w-[76px]"} hidden shrink-0 flex-col bg-[#071a36] text-white transition-all duration-300 md:flex`}>
        <div className="flex h-[82px] items-center gap-3 border-b border-white/10 px-5">
          <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-[#0057b9] text-lg font-black">MT</div>
          {sidebarOpen && <div><div className="text-lg font-bold tracking-wide">MON-TICKET</div><div className="text-[10px] uppercase tracking-[.22em] text-blue-200">Gestion physique</div></div>}
        </div>
        <div className="px-3 py-6">
          {sidebarOpen && <p className="mb-3 px-3 text-[10px] font-semibold uppercase tracking-[.2em] text-slate-400">Espace de gestion</p>}
          <nav className="space-y-1">
            {nav.map(({ label, icon: Icon }) => {
              const href = label === "Réceptions" ? "/receptions" : label === "Distributions" ? "/distributions" : null;
              const className = `flex w-full items-center gap-3 rounded-xl px-3 py-3 text-left text-sm transition ${active === label ? "bg-[#0057b9] text-white shadow-lg shadow-blue-950/30" : "text-slate-300 hover:bg-white/10 hover:text-white"}`;
              return href ? <Link key={label} href={href} title={!sidebarOpen ? label : undefined} className={className}><Icon size={18}/>{sidebarOpen && <span>{label}</span>}</Link> : <button key={label} onClick={() => setActive(label)} title={!sidebarOpen ? label : undefined} className={className}><Icon size={18}/>{sidebarOpen && <span>{label}</span>}</button>;
            })}
          </nav>
        </div>
        <div className="mt-auto p-3">
          <button onClick={() => setActive("Paramètres")} className="flex w-full items-center gap-3 rounded-xl px-3 py-3 text-sm text-slate-300 hover:bg-white/10"><Settings size={18}/>{sidebarOpen && "Paramètres"}</button>
          <div className="mt-3 rounded-xl border border-white/10 bg-white/5 p-3">
            <div className="flex items-center gap-2 text-xs font-semibold"><ShieldCheck size={16} className="text-emerald-400"/> Suivi sécurisé</div>
            {sidebarOpen && <p className="mt-1 text-[11px] leading-5 text-slate-400">Les opérations sont historisées.</p>}
          </div>
        </div>
      </aside>

      <main className="min-w-0 flex-1">
        <header className="flex h-[82px] items-center justify-between border-b border-slate-200 bg-white px-5 md:px-8">
          <div className="flex items-center gap-3">
            <button onClick={() => setSidebarOpen(!sidebarOpen)} className="rounded-lg p-2 text-slate-600 hover:bg-slate-100"><Menu size={20}/></button>
            <div><p className="text-sm font-semibold text-slate-800">{active}</p><p className="text-xs text-slate-400">Mon-ticket / {active}</p></div>
          </div>
          <div className="flex items-center gap-3">
            <button className="relative rounded-xl border border-slate-200 p-2.5 text-slate-500"><Bell size={18}/><span className="absolute right-2 top-2 h-2 w-2 rounded-full bg-[#ff7800]"/></button>
            <div className="hidden items-center gap-2 sm:flex"><div className="flex h-9 w-9 items-center justify-center rounded-full bg-blue-100 text-xs font-bold text-[#0057b9]">AD</div><div><p className="text-xs font-semibold">Administrateur</p><p className="text-[10px] text-slate-400">Gestionnaire</p></div><ChevronDown size={14} className="text-slate-400"/></div>
          </div>
        </header>

        <div className="p-5 md:p-8">
          <div className="mb-7 flex flex-col justify-between gap-4 sm:flex-row sm:items-end">
            <div><p className="text-sm font-medium text-[#0057b9]">Tableau de bord</p><h1 className="mt-1 text-2xl font-bold tracking-tight text-[#071a36] md:text-3xl">Vue d'ensemble</h1><p className="mt-2 text-sm text-slate-500">Suivez les mouvements de tickets, les ventes et les encaissements.</p></div>
            <div className="flex flex-wrap items-center gap-2">
              <select value={period} onChange={e => setPeriod(e.target.value)} className="rounded-xl border border-slate-200 bg-white px-3 py-2.5 text-sm text-slate-700 outline-none focus:border-blue-500"><option>Aujourd'hui</option><option>Cette semaine</option><option>Ce mois</option></select>
              <button onClick={() => setActive("Nouvelle opération")} className="flex items-center gap-2 rounded-xl bg-[#0057b9] px-4 py-2.5 text-sm font-semibold text-white shadow-md shadow-blue-900/10 hover:bg-blue-800"><Plus size={17}/> Nouvelle opération</button>
            </div>
          </div>

          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
            <Metric title="Tickets reçus" value="12 500" detail="Toutes réceptions" icon={PackageCheck} color="blue"/>
            <Metric title="Tickets attribués" value="9 200" detail="Auprès des vendeurs" icon={Users} color="orange"/>
            <Metric title="Tickets vendus" value="6 840" detail="Ventes validées" icon={Activity} color="green"/>
            <Metric title="Stock disponible" value="5 660" detail="Distributeur + vendeurs" icon={Boxes} color="purple"/>
          </div>

          <div className="mt-5 grid grid-cols-1 gap-4 xl:grid-cols-3">
            <section className="rounded-2xl border border-slate-200 bg-white p-5 xl:col-span-2">
              <div className="flex items-center justify-between"><div><h2 className="font-bold text-[#071a36]">Situation financière</h2><p className="mt-1 text-xs text-slate-400">Période : {period.toLowerCase()}</p></div><button className="rounded-lg p-2 text-slate-400 hover:bg-slate-50"><BarChart3 size={18}/></button></div>
              <div className="mt-6 grid grid-cols-1 gap-4 sm:grid-cols-3">
                <Finance label="Chiffre d'affaires validé" value={money("13 680 000")} suffix="GNF" color="text-[#071a36]"/>
                <Finance label="Montant encaissé" value={money("9 450 000")} suffix="GNF" color="text-emerald-600"/>
                <Finance label="Reste à recouvrer" value={money("4 230 000")} suffix="GNF" color="text-[#ff7800]"/>
              </div>
              <div className="mt-7 rounded-xl bg-slate-50 p-4">
                <div className="mb-3 flex items-center justify-between text-xs"><span className="font-semibold text-slate-600">Encaissements / chiffre d'affaires</span><span className="font-bold text-emerald-600">69,1 %</span></div>
                <div className="h-3 overflow-hidden rounded-full bg-slate-200"><div className="h-full w-[69.1%] rounded-full bg-emerald-500"/></div>
                <div className="mt-3 flex justify-between text-[11px] text-slate-400"><span>Encaissé : 9 450 000 GNF</span><span>CA : 13 680 000 GNF</span></div>
              </div>
            </section>
            <section className="rounded-2xl border border-slate-200 bg-white p-5">
              <h2 className="font-bold text-[#071a36]">Commissions acquises</h2><p className="mt-1 text-xs text-slate-400">Calculées selon les règles actives</p>
              <div className="mt-6 space-y-5">
                <div><p className="text-xs text-slate-500">Fournisseur-receveur · 50 % des encaissements affectés</p><p className="mt-1 text-xl font-bold text-[#0057b9]">4 725 000 <span className="text-xs font-medium text-slate-400">GNF</span></p></div>
                <div className="h-px bg-slate-100"/>
                <div><p className="text-xs text-slate-500">Vendeurs · 5 % des ventes validées</p><p className="mt-1 text-xl font-bold text-[#ff7800]">684 000 <span className="text-xs font-medium text-slate-400">GNF</span></p></div>
                <div className="h-px bg-slate-100"/>
                <div className="flex items-center justify-between"><span className="text-xs text-slate-500">Commission distributeur</span><span className="text-sm font-bold text-slate-700">0 GNF</span></div>
              </div>
              <p className="mt-5 rounded-lg bg-amber-50 p-3 text-[11px] leading-5 text-amber-800">Les montants affichés sont des données de démonstration, à remplacer par les données réelles de la base.</p>
            </section>
          </div>

          <section className="mt-5 overflow-hidden rounded-2xl border border-slate-200 bg-white">
            <div className="flex flex-col justify-between gap-3 border-b border-slate-100 p-5 sm:flex-row sm:items-center"><div><h2 className="font-bold text-[#071a36]">Opérations récentes</h2><p className="mt-1 text-xs text-slate-400">Derniers mouvements enregistrés</p></div><div className="flex gap-2"><div className="flex items-center gap-2 rounded-lg border border-slate-200 px-3 py-2"><Search size={15} className="text-slate-400"/><input placeholder="Rechercher..." className="w-28 text-xs outline-none sm:w-40"/></div><button className="rounded-lg border border-slate-200 px-3 py-2 text-xs font-medium text-slate-600">Tout afficher</button></div></div>
            <div className="overflow-x-auto"><table className="w-full min-w-[650px] text-left text-sm"><thead className="bg-slate-50 text-[11px] uppercase tracking-wide text-slate-400"><tr><th className="px-5 py-3 font-semibold">Référence</th><th className="px-5 py-3 font-semibold">Vendeur / bénéficiaire</th><th className="px-5 py-3 font-semibold">Quantité</th><th className="px-5 py-3 font-semibold">Montant</th><th className="px-5 py-3 font-semibold">Statut</th></tr></thead><tbody>{recent.map(row => <tr key={row.ref} className="border-t border-slate-100"><td className="px-5 py-4 font-semibold text-[#0057b9]">{row.ref}</td><td className="px-5 py-4 text-slate-700">{row.seller}</td><td className="px-5 py-4 text-slate-500">{row.quantity}</td><td className="px-5 py-4 font-medium text-slate-700">{row.amount}</td><td className="px-5 py-4"><span className={`rounded-full px-2.5 py-1 text-[11px] font-semibold ${row.tone === "green" ? "bg-emerald-50 text-emerald-700" : row.tone === "blue" ? "bg-blue-50 text-blue-700" : row.tone === "orange" ? "bg-orange-50 text-orange-700" : "bg-slate-100 text-slate-600"}`}>{row.status}</span></td></tr>)}</tbody></table></div>
          </section>
          <p className="mt-6 text-center text-[11px] text-slate-400">Mon-ticket · Gestion des tickets WiFi physiques · Devise : GNF</p>
        </div>
      </main>
    </div>
  );
}

function Metric({ title, value, detail, icon: Icon, color }: { title: string; value: string; detail: string; icon: React.ElementType; color: string }) {
  const colors: Record<string, string> = { blue: "bg-blue-50 text-[#0057b9]", orange: "bg-orange-50 text-[#ff7800]", green: "bg-emerald-50 text-emerald-600", purple: "bg-violet-50 text-violet-600" };
  return <div className="rounded-2xl border border-slate-200 bg-white p-5 transition hover:-translate-y-0.5 hover:shadow-lg hover:shadow-slate-200/60"><div className="flex items-center justify-between"><p className="text-xs font-medium text-slate-500">{title}</p><div className={`rounded-xl p-2.5 ${colors[color]}`}><Icon size={19}/></div></div><p className="mt-4 text-2xl font-bold tracking-tight text-[#071a36]">{value}</p><p className="mt-1 text-[11px] text-slate-400">{detail}</p></div>;
}
function Finance({ label, value, suffix, color }: { label: string; value: string; suffix: string; color: string }) {
  return <div><p className="text-xs leading-5 text-slate-500">{label}</p><p className={`mt-2 text-xl font-bold ${color}`}>{value}</p><p className="text-[10px] font-semibold uppercase tracking-wider text-slate-400">{suffix}</p></div>;
}
