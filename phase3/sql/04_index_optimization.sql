-- ============================================================
-- The Boot Room — Phase 3
-- Script 04: Query Optimization — Indexing
-- ============================================================
-- Optimizes a representative analytical query: "top goal scorers".
--
-- BEFORE (no partial index) — Seq Scan, cost 479.88, 2.42 ms:
--   Sort  (cost=479.88..482.83 ...) (actual time=2.252..2.272 ...)
--     ->  HashAggregate  (cost=407.80..419.61 ...)
--           ->  Seq Scan on fact_player_match  (cost=0.00..400.81 ...)
--                 Filter: (goals > 0)
--                 Rows Removed by Filter: 13627
--                 Buffers: shared hit=213
--   Execution Time: 2.423 ms
--
-- AFTER (partial index) — Index Only Scan, cost 120.31, 0.85 ms:
--   Sort  (cost=120.31..123.27 ...) (actual time=0.730..0.750 ...)
--     ->  GroupAggregate  (cost=0.28..60.05 ...)
--           ->  Index Only Scan using idx_fpm_scorers on fact_player_match
--                 (cost=0.28..41.25 ...) (actual time=0.238..0.400 ...)
--                 Heap Fetches: 0
--                 Buffers: shared hit=1 read=4
--   Execution Time: 0.852 ms
--
-- Result: query cost dropped ~75% (479.88 -> 120.31), execution time
-- ~65% faster (2.42 ms -> 0.85 ms), page reads cut from 213 to 5.
-- ============================================================

-- The query being optimized: top goal scorers.
SELECT
    player_key,
    SUM(goals) AS total_goals
FROM project_dw.fact_player_match
WHERE goals > 0
GROUP BY player_key
ORDER BY total_goals DESC;

-- The partial index that enables the Index Only Scan.
-- It covers only rows where a player scored, which is ~9% of the fact table,
-- so the optimizer no longer scans the full 15,025-row table.
CREATE INDEX IF NOT EXISTS idx_fpm_scorers
    ON project_dw.fact_player_match (player_key, goals)
    WHERE goals > 0;
