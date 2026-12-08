export const DEFAULT_COMMISSION_RULES = {
  supplierReceiver: {
    rate: 50,
    basis: "collected_amount_allocated_to_sales",
    description: "50 % des montants réellement encaissés et affectés aux ventes",
  },
  seller: {
    rate: 5,
    basis: "validated_sales_amount",
    description: "5 % du chiffre d'affaires des ventes validées, même en cas de versement partiel",
  },
  distributor: {
    rate: 0,
    basis: "none",
    description: "Aucune commission distributeur",
  },
} as const;

export type CommissionBeneficiary = "supplier_receiver" | "seller";
export type CommissionStatus = "accrued" | "partially_paid" | "paid" | "reversed";

export function calculatePercentageCommission(baseAmount: number, rate: number): number {
  if (!Number.isFinite(baseAmount) || baseAmount < 0) throw new Error("La base de calcul doit être positive ou nulle.");
  if (!Number.isFinite(rate) || rate < 0 || rate > 100) throw new Error("Le taux doit être compris entre 0 et 100.");
  return Math.round((baseAmount * rate) / 100);
}

export function calculateSellerCommission(validatedSalesAmount: number): number {
  return calculatePercentageCommission(validatedSalesAmount, DEFAULT_COMMISSION_RULES.seller.rate);
}

export function calculateSupplierReceiverCommission(allocatedCollectedAmount: number): number {
  return calculatePercentageCommission(allocatedCollectedAmount, DEFAULT_COMMISSION_RULES.supplierReceiver.rate);
}
