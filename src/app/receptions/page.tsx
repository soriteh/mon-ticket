"use client";

import { useMemo, useState } from "react";
import type { ReactNode } from "react";
import { Plus, Trash2, ClipboardCheck, PackagePlus } from "lucide-react";
import { OperationShell, PendingConnectionNotice } from "@/components/operation-shell";

type Line = { id: number; ticketType: string; quantity: string; unitPrice: string };

export default function ReceptionsPage() {
  const [supplier, setSupplier] = useState("");
  const [distributor, setDistributor] = useState("");
  const [reference, setReference] = useState("");
  const [receivedAt, setReceivedAt] = useState(new Date().toISOString().slice(0, 10));
  const [notes, setNotes] = useState("");
  const [lines, setLines] = useState<Line[]>([{ id: 1, ticketType: "", quantity: "0", unitPrice: "0" }]);
  const total = useMemo(() => lines.reduce((sum, line) => sum + Math.max(0, Number(line.quantity) || 0) * Math.max(0, Number(line.unitPrice) || 0), 0), [lines]);
  const quantity = useMemo(() => lines.reduce((sum, line) => sum + Math.max(0, Number(line.quantity) || 0), 0), [lines]);

  function updateLine(id: number, key: keyof Omit<Line, "id">, value: string) {
    setLines(current => current.map(line => line.id === id ? { ...line, [key]: value } : line));
  }

  return <OperationShell title="Réceptions de tickets" subtitle="Enregistrer les lots physiques remis par le fournisseur-receveur au distributeur.">
    <PendingConnectionNotice />
    <div className="grid gap-6 xl:grid-cols-[minmax(0,1fr)_330px]">
      <section className="rounded-2xl border border-slate-200 bg-white p-5 md:p-7">
        <div className="mb-6 flex items-center gap-3"><div className="rounded-xl bg-blue-50 p-3 text-[#0057b9]"><PackagePlus size={21}/></div><div><h2 className="font-bold text-[#071a36]">Nouvelle réception</h2><p className="text-xs text-slate-400">Les quantités sont saisies par type de ticket, jamais par code individuel.</p></div></div>
        <div className="grid gap-4 md:grid-cols-2">
          <Field label="Référence du bordereau"><input value={reference} onChange={e=>setReference(e.target.value)} placeholder="REC-2026-0001" className={input}/></Field>
          <Field label="Date de réception"><input type="date" value={receivedAt} onChange={e=>setReceivedAt(e.target.value)} className={input}/></Field>
          <Field label="Fournisseur-receveur"><input value={supplier} onChange={e=>setSupplier(e.target.value)} placeholder="Nom du fournisseur-receveur" className={input}/></Field>
          <Field label="Distributeur destinataire"><input value={distributor} onChange={e=>setDistributor(e.target.value)} placeholder="Nom du distributeur" className={input}/></Field>
        </div>
        <div className="mt-8 flex items-center justify-between"><div><h3 className="font-bold text-[#071a36]">Détail des tickets reçus</h3><p className="mt-1 text-xs text-slate-400">Ajouter une ligne par type et tarif.</p></div><button onClick={()=>setLines(v=>[...v,{id:Math.max(0,...v.map(x=>x.id))+1,ticketType:"",quantity:"0",unitPrice:"0"}])} className="inline-flex items-center gap-2 rounded-xl border border-blue-200 px-3 py-2 text-xs font-bold text-[#0057b9] hover:bg-blue-50"><Plus size={15}/> Ajouter une ligne</button></div>
        <div className="mt-4 space-y-3">
          {lines.map((line,index)=><div key={line.id} className="grid gap-3 rounded-xl border border-slate-200 p-3 md:grid-cols-[minmax(0,1.5fr)_1fr_1fr_auto] md:items-end">
            <Field label={`Type de ticket · ligne ${index+1}`}><input value={line.ticketType} onChange={e=>updateLine(line.id,"ticketType",e.target.value)} placeholder="Ex. 1 heure, 24 heures..." className={input}/></Field>
            <Field label="Quantité"><input type="number" min="1" step="1" value={line.quantity} onChange={e=>updateLine(line.id,"quantity",e.target.value)} className={input}/></Field>
            <Field label="Prix unitaire (GNF)"><input type="number" min="1" step="1" value={line.unitPrice} onChange={e=>updateLine(line.id,"unitPrice",e.target.value)} className={input}/></Field>
            <button disabled={lines.length===1} onClick={()=>setLines(v=>v.filter(x=>x.id!==line.id))} title="Supprimer la ligne" className="mb-0.5 rounded-lg p-2.5 text-slate-400 hover:bg-red-50 hover:text-red-600 disabled:opacity-30"><Trash2 size={17}/></button>
          </div>)}
        </div>
        <Field label="Observations / référence du lot" className="mt-5"><textarea value={notes} onChange={e=>setNotes(e.target.value)} rows={3} placeholder="Informations complémentaires..." className={input+" resize-y"}/></Field>
        <div className="mt-6 flex flex-wrap justify-end gap-3"><button disabled className="cursor-not-allowed rounded-xl bg-slate-100 px-4 py-3 text-sm font-semibold text-slate-400">Enregistrer en brouillon</button><button disabled className="inline-flex cursor-not-allowed items-center gap-2 rounded-xl bg-[#0057b9] px-4 py-3 text-sm font-semibold text-white opacity-50"><ClipboardCheck size={17}/> Confirmer la réception</button></div>
      </section>
      <aside className="space-y-4">
        <div className="rounded-2xl bg-[#071a36] p-5 text-white"><p className="text-xs font-semibold uppercase tracking-wider text-blue-200">Récapitulatif de saisie</p><p className="mt-5 text-3xl font-bold">{quantity.toLocaleString("fr-FR")}</p><p className="text-xs text-slate-300">Tickets physiques déclarés</p><div className="my-5 h-px bg-white/15"/><p className="text-xs text-slate-300">Valeur indicative du lot</p><p className="mt-1 text-2xl font-bold">{total.toLocaleString("fr-FR")} <span className="text-xs font-medium text-slate-300">GNF</span></p></div>
        <div className="rounded-2xl border border-slate-200 bg-white p-5"><h3 className="font-bold text-[#071a36]">Circuit de validation</h3><ol className="mt-4 space-y-4 text-xs text-slate-600"><Step n="1" title="Saisie" text="Le lot et les quantités sont enregistrés en brouillon."/><Step n="2" title="Vérification" text="Le fournisseur, le destinataire et les lignes sont contrôlés."/><Step n="3" title="Confirmation" text="Le stock du distributeur augmente dans le journal de mouvements."/></ol></div>
        <p className="px-1 text-[11px] leading-5 text-slate-400">La confirmation sera atomique : si une ligne échoue, aucun mouvement de cette réception ne sera conservé.</p>
      </aside>
    </div>
  </OperationShell>;
}

const input = "mt-1.5 w-full rounded-xl border border-slate-200 bg-white px-3 py-2.5 text-sm text-slate-800 outline-none transition placeholder:text-slate-300 focus:border-[#0057b9] focus:ring-2 focus:ring-blue-100";
function Field({label,children,className=""}:{label:string;children:ReactNode;className?:string}) { return <label className={className+" block text-xs font-semibold text-slate-600"}>{label}{children}</label>; }
function Step({n,title,text}:{n:string;title:string;text:string}) { return <li className="flex gap-3"><span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-full bg-blue-50 text-[11px] font-bold text-[#0057b9]">{n}</span><div><p className="font-bold text-slate-700">{title}</p><p className="mt-0.5 leading-5 text-slate-500">{text}</p></div></li>; }
