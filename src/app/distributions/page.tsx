"use client";

import { useMemo, useState } from "react";
import type { ReactNode } from "react";
import { Plus, Trash2, ClipboardList, ArrowLeftRight } from "lucide-react";
import { OperationShell, PendingConnectionNotice } from "@/components/operation-shell";

type Line = { id: number; ticketType: string; available: string; quantity: string; unitPrice: string };

export default function DistributionsPage() {
  const [reference,setReference]=useState("");
  const [distributor,setDistributor]=useState("");
  const [seller,setSeller]=useState("");
  const [date,setDate]=useState(new Date().toISOString().slice(0,10));
  const [notes,setNotes]=useState("");
  const [lines,setLines]=useState<Line[]>([{id:1,ticketType:"",available:"0",quantity:"0",unitPrice:"0"}]);
  const total=useMemo(()=>lines.reduce((s,l)=>s+Math.max(0,Number(l.quantity)||0),0),[lines]);
  const value=useMemo(()=>lines.reduce((s,l)=>s+Math.max(0,Number(l.quantity)||0)*Math.max(0,Number(l.unitPrice)||0),0),[lines]);
  const hasOverdraw=lines.some(l=>(Number(l.quantity)||0)>(Number(l.available)||0));

  function updateLine(id:number,key:keyof Omit<Line,"id">,value:string){setLines(v=>v.map(l=>l.id===id?{...l,[key]:value}:l));}

  return <OperationShell title="Distribution aux vendeurs" subtitle="Attribuer au vendeur une quantité de tickets déjà présente dans le stock du distributeur.">
    <PendingConnectionNotice/>
    <div className="grid gap-6 xl:grid-cols-[minmax(0,1fr)_330px]">
      <section className="rounded-2xl border border-slate-200 bg-white p-5 md:p-7">
        <div className="mb-6 flex items-center gap-3"><div className="rounded-xl bg-orange-50 p-3 text-[#ff7800]"><ArrowLeftRight size={21}/></div><div><h2 className="font-bold text-[#071a36]">Nouveau bordereau d'attribution</h2><p className="text-xs text-slate-400">Chaque attribution diminue le stock distributeur et augmente celui du vendeur.</p></div></div>
        <div className="grid gap-4 md:grid-cols-2">
          <Field label="Référence du bordereau"><input value={reference} onChange={e=>setReference(e.target.value)} placeholder="DST-2026-0001" className={input}/></Field>
          <Field label="Date de distribution"><input type="date" value={date} onChange={e=>setDate(e.target.value)} className={input}/></Field>
          <Field label="Distributeur"><input value={distributor} onChange={e=>setDistributor(e.target.value)} placeholder="Nom du distributeur" className={input}/></Field>
          <Field label="Vendeur bénéficiaire"><input value={seller} onChange={e=>setSeller(e.target.value)} placeholder="Nom du vendeur" className={input}/></Field>
        </div>
        <div className="mt-8 flex items-center justify-between"><div><h3 className="font-bold text-[#071a36]">Tickets à attribuer</h3><p className="mt-1 text-xs text-slate-400">Le stock disponible sera chargé depuis PostgreSQL après connexion.</p></div><button onClick={()=>setLines(v=>[...v,{id:Math.max(0,...v.map(x=>x.id))+1,ticketType:"",available:"0",quantity:"0",unitPrice:"0"}])} className="inline-flex items-center gap-2 rounded-xl border border-blue-200 px-3 py-2 text-xs font-bold text-[#0057b9] hover:bg-blue-50"><Plus size={15}/> Ajouter</button></div>
        <div className="mt-4 space-y-3">
          {lines.map((line,index)=><div key={line.id} className="grid gap-3 rounded-xl border border-slate-200 p-3 md:grid-cols-[minmax(0,1.3fr)_0.8fr_0.8fr_1fr_auto] md:items-end">
            <Field label={`Type de ticket · ${index+1}`}><input value={line.ticketType} onChange={e=>updateLine(line.id,"ticketType",e.target.value)} placeholder="Type de ticket" className={input}/></Field>
            <Field label="Stock dispo."><input type="number" min="0" value={line.available} onChange={e=>updateLine(line.id,"available",e.target.value)} className={input}/></Field>
            <Field label="Quantité"><input type="number" min="1" value={line.quantity} onChange={e=>updateLine(line.id,"quantity",e.target.value)} className={input}/></Field>
            <Field label="Prix unitaire (GNF)"><input type="number" min="0" value={line.unitPrice} onChange={e=>updateLine(line.id,"unitPrice",e.target.value)} className={input}/></Field>
            <button disabled={lines.length===1} onClick={()=>setLines(v=>v.filter(x=>x.id!==line.id))} title="Supprimer la ligne" className="mb-0.5 rounded-lg p-2.5 text-slate-400 hover:bg-red-50 hover:text-red-600 disabled:opacity-30"><Trash2 size={17}/></button>
          </div>)}
        </div>
        {hasOverdraw&&<p className="mt-4 rounded-xl border border-red-200 bg-red-50 p-3 text-xs font-semibold text-red-700">Attention : une ou plusieurs quantités dépassent le stock disponible indiqué. La distribution ne pourra pas être confirmée.</p>}
        <Field label="Observations" className="mt-5"><textarea value={notes} onChange={e=>setNotes(e.target.value)} rows={3} placeholder="Remarques sur la remise des tickets..." className={input+" resize-y"}/></Field>
        <div className="mt-6 flex flex-wrap justify-end gap-3"><button disabled className="cursor-not-allowed rounded-xl bg-slate-100 px-4 py-3 text-sm font-semibold text-slate-400">Enregistrer en brouillon</button><button disabled className="inline-flex cursor-not-allowed items-center gap-2 rounded-xl bg-[#0057b9] px-4 py-3 text-sm font-semibold text-white opacity-50"><ClipboardList size={17}/> Confirmer l'attribution</button></div>
      </section>
      <aside className="space-y-4">
        <div className="rounded-2xl bg-[#071a36] p-5 text-white"><p className="text-xs font-semibold uppercase tracking-wider text-blue-200">Récapitulatif</p><p className="mt-5 text-3xl font-bold">{total.toLocaleString("fr-FR")}</p><p className="text-xs text-slate-300">Tickets à attribuer</p><div className="my-5 h-px bg-white/15"/><p className="text-xs text-slate-300">Valeur indicative</p><p className="mt-1 text-2xl font-bold">{value.toLocaleString("fr-FR")} <span className="text-xs font-medium text-slate-300">GNF</span></p></div>
        <div className="rounded-2xl border border-slate-200 bg-white p-5"><h3 className="font-bold text-[#071a36]">Contrôles automatiques prévus</h3><ul className="mt-4 space-y-3 text-xs leading-5 text-slate-600"><li>• Vérifier que le distributeur et le vendeur sont actifs.</li><li>• Vérifier le stock réel par type de ticket sous verrou transactionnel.</li><li>• Bloquer toute attribution supérieure au stock disponible.</li><li>• Produire un bordereau avec les quantités remises et reçues.</li><li>• Inscrire deux mouvements liés dans le journal de stock.</li></ul></div>
        <p className="px-1 text-[11px] leading-5 text-slate-400">Aucune commission n'est calculée sur la distribution : le distributeur a un taux de 0 %.</p>
      </aside>
    </div>
  </OperationShell>;
}

const input="mt-1.5 w-full rounded-xl border border-slate-200 bg-white px-3 py-2.5 text-sm text-slate-800 outline-none transition placeholder:text-slate-300 focus:border-[#0057b9] focus:ring-2 focus:ring-blue-100";
function Field({label,children,className=""}:{label:string;children:ReactNode;className?:string}){return <label className={className+" block text-xs font-semibold text-slate-600"}>{label}{children}</label>;}
