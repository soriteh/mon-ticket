# Mon-ticket

Application de gestion commerciale et logistique des tickets WiFi physiques.

## Règle fondamentale

Mon-ticket ne crée, ne génère, n'importe et ne stocke aucun code ou identifiant d'accès WiFi. Il gère les stocks de tickets physiques, les attributions, les ventes déclarées, les versements et les commissions.

## Stack

- Next.js App Router + React + TypeScript
- Tailwind CSS
- PostgreSQL
- Drizzle ORM (couche d'accès à connecter)
- Validation des entrées avec Zod

## Règles financières confirmées

- Fournisseur-receveur : 50 % des montants réellement encaissés et affectés aux ventes.
- Vendeur : 5 % du montant des ventes validées.
- Distributeur : aucune commission.
- Devise par défaut : GNF.

Les commissions acquises et les commissions payées sont suivies séparément. Les taux sont historisés.

## Démarrage

```bash
npm install
cp .env.example .env.local
npm run dev
```

Configurer `DATABASE_URL` avant d'activer les opérations persistantes. Ne jamais committer de secrets.

## Base de données

- `src/db/schema.sql` : schéma initial.
- `src/db/migrations/0002_integrity_and_returns.sql` : retours, vue de stock, garde-fous sur les affectations de versements et crédits vendeurs.
- `src/db/migrations/0003_immutable_stock_ledger.sql` : journal de stock append-only.
- `src/db/migrations/0005_transactional_stock_operations.sql` : confirmation transactionnelle des réceptions et distributions, soumission/approbation des retours, régularisations et verrouillage des lignes après validation.

Les migrations sont des fichiers de référence et n'ont pas été exécutées sur une base distante. La migration 0005 apporte les fonctions transactionnelles de réception, distribution, retour et régularisation. Les écrans de saisie sont disponibles sur `/receptions` et `/distributions` ; leurs boutons d'enregistrement restent désactivés tant que la connexion PostgreSQL et l'authentification ne sont pas intégrées. Elle n'a pas été exécutée sur une base distante. Avant la production, il reste à intégrer les appels applicatifs/API avec authentification et autorisations, finaliser la vente et l'affectation FIFO des versements, le calcul idempotent des commissions, les contrepassations et les tests d'intégration. Les fonctions SQL doivent être appelées dans une transaction PostgreSQL et ne remplacent pas les contrôles d'accès.

## Règles métier

Voir [les règles fonctionnelles](docs/functional-rules.md).

## Branche de développement

`feature/wifi-physical-distribution`

La branche `main` reste la branche de référence.

## Devise

GNF (franc guinéen).
