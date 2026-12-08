# Mon-ticket

Application de gestion commerciale et logistique des tickets WiFi physiques.

## Règle fondamentale

Mon-ticket ne crée, ne génère, n'importe et ne stocke aucun code ou identifiant d'accès WiFi. Il gère les stocks de tickets physiques, les attributions, les ventes déclarées, les versements et les commissions.

## Stack initiale

- Next.js App Router + React + TypeScript
- Tailwind CSS
- PostgreSQL
- Drizzle ORM (couche d'accès à préparer)
- Validation des entrées avec Zod

## Règles financières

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

Configurer `DATABASE_URL` avant d'activer les opérations persistantes.

## Base de données

Le schéma de départ se trouve dans `src/db/schema.sql`. Il doit être complété par les procédures transactionnelles, contrôles de stock, règles d'affectation FIFO, autorisations et tests avant utilisation en production.

## Documentation

Voir [les règles fonctionnelles](docs/functional-rules.md).

## Branche de développement

`feature/wifi-physical-distribution`

## Devise

GNF (franc guinéen).
