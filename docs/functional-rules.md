# Règles fonctionnelles — Mon-ticket

## Périmètre
L'application suit les tickets WiFi physiques déjà imprimés et remis aux acteurs. Elle ne génère aucun ticket, code d'accès, identifiant ou mot de passe WiFi.

## Circuit
1. Le fournisseur-receveur remet un lot physique au distributeur.
2. Le distributeur enregistre une réception par type et quantité.
3. Le distributeur attribue des quantités à chaque vendeur. Un bordereau est produit.
4. Le vendeur déclare ses ventes par type de ticket. Une validation est requise.
5. Le vendeur effectue un ou plusieurs versements.
6. Les versements sont affectés aux ventes ouvertes, par défaut selon FIFO. Un excédent reste en avance/crédit.
7. Les commissions sont calculées et suivies séparément de leur paiement.

## Calculs confirmés
- Fournisseur-receveur : 50 % des montants réellement encaissés et affectés aux ventes.
- Vendeur : 5 % de la valeur totale des ventes validées, même si le versement est partiel.
- Distributeur : 0 %.

Les commissions acquises, payées et restant à payer sont des soldes distincts. Les taux sont figés sur chaque calcul afin que les changements futurs ne réécrivent pas l'historique.

## Stocks
- Stock distributeur = réceptions confirmées + retours entrants + ajustements entrants - distributions confirmées - ajustements sortants.
- Stock vendeur = distributions confirmées + retours entrants + ajustements entrants - ventes validées - retours sortants - ajustements sortants.
- Aucun stock négatif n'est autorisé.
- Le journal des mouvements est la source de vérité; pas de modification directe du solde.

## Contrôles
- Retours, transferts, pertes et régularisations doivent être tracés et autorisés.
- Toute correction passe par une contre-opération historisée, jamais par suppression silencieuse.
- Les paiements partiels sont permis.
- Les versements excédentaires sont conservés en crédit.
- Les commissions distributeur sont interdites.
- Devise par défaut : GNF.

## Limite de contrôle
Sans connexion au système hotspot qui active les tickets, l'application ne peut pas confirmer automatiquement qu'une vente déclarée correspond à un accès réellement utilisé. La validation repose sur les procédures de contrôle et rapprochement.
