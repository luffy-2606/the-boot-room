# The Boot Room

Football analytics data warehouse built on StatsBomb Open Data — a player-match,
league-standing, and squad-selection star schema in PostgreSQL, surfaced in Power BI.

## What this is

The Boot Room is a data warehouse that turns raw, event-level football data into
decision-ready analytics for a club's analysis and recruitment staff. It models three
business processes — match performance, league standing, and squad selection — as a
star schema with three fact tables of three different types.

## Data source

Built on [StatsBomb Open Data](https://github.com/statsbomb/open-data) — free,
event-level JSON covering professional competitions (La Liga, Premier League,
World Cup, and more).

> **Attribution:** any analysis published from this project must credit StatsBomb as
> the source, per their terms.

## Star schema (Gold layer)

Six conformed dimensions around three fact tables:

| Fact table | Type | Grain |
|---|---|---|
| `fact_player_match` | Transactional | one player per match |
| `fact_league_standing` | Periodic snapshot | one team per matchday |
| `fact_matchday_squad` | Factless | one player per match |

Dimensions: `dim_season`, `dim_date`, `dim_team`, `dim_player`, `dim_match`, `dim_venue`.

See `phase1/06_schema.pdf`, `phase1/schema.dbml` (dbdiagram.io), and
`phase1/schema diagram.png`.

## Tech stack

- **PostgreSQL** — the warehouse (target database)
- **Power BI** — reporting and dashboards (DAX)
- **Python** — ingestion and transformation helpers
- **dbdiagram.io / draw.io** — schema design

## Project structure

```
phase1/        Phase 1 — design: proposal, requirements, business questions,
               fact/dimension identification, grain, schema, data dictionary
phase2/        Phase 2 — implementation: SQL (schemas, staging/DW/reporting DDL,
               dimension & fact loads, data quality), Python ETL, reports, data
phase3/        Phase 3 — analytics & BI: analytical + OLAP SQL, reporting views,
               index optimization, Power BI spec, reports, presentation
```

## Phase 1 — Business Analysis & Dimensional Design

The `phase1/` folder is the complete Phase 1 submission: project proposal, business
requirements document, 12 business questions, fact/dimension identification, grain
definitions, star schema, and data dictionary.

## Phase 2 — Physical DW Implementation & ETL

Three PostgreSQL schemas (`project_staging`, `project_dw`, `project_reporting`) in an
ELT pipeline: StatsBomb JSON → flat CSVs → staging → conformed dimensions (with
surrogate keys) → facts (business-key → surrogate-key mapping) → 20 automated data
quality checks. Loads 2,468 matches, 204 teams, 7,898 players, and 15,025
player-match fact rows with zero orphaned foreign keys.

## Phase 3 — OLAP Analytics, Optimization & BI

Analytical SQL aggregations, OLAP `ROLLUP`/`CUBE`, three reporting views, a
partial-index optimization (query cost cut ~75%), and a Power BI dashboard backed by
DAX measures. Business insights drawn from the warehouse (home advantage, La Liga
dominance, clinical finishers) feed a decision page.
