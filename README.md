# Mon-ticket

Application de gestion commerciale et logistique des tickets WiFi physiques.

## Principe

Mon-ticket ne génère, ne crée et ne stocke aucun identifiant de ticket WiFi. L'application suit uniquement les réceptions physiques, les attributions aux vendeurs, les ventes déclarées, les versements, les stocks et les commissions.

## Règles initiales de commission

- Fournisseur-receveur : 50 % des montants effectivement encaissés et affectés aux ventes.
- Vendeur : 5 % du chiffre d'affaires des ventes validées.
- Distributeur : aucune commission.
- Devise par défaut : GNF.

Les taux et règles sont historisés. Les commissions acquises et les commissions effectivement payées sont suivies séparément.

## Développement

Le développement initial est réalisé sur `feature/wifi-physical-distribution`. La branche `main` sert de base stable.
