-- ============================================================
-- The Boot Room — Phase 3
-- Script 02: OLAP Queries — ROLLUP and CUBE
-- ============================================================
-- ROLLUP hierarchy: Country → Position Group → Player  (Goals)
-- CUBE dimensions : Competition × Home/Away           (Goals)

SET search_path TO project_dw;

-- ------------------------------------------------------------------
-- OLAP-01: ROLLUP — Country → Position Group → Player
-- Produces player totals, position-group subtotals, country subtotals,
-- and a grand total (NULL markers indicate subtotal rows).
-- ------------------------------------------------------------------
WITH base AS (
    SELECT
        dt.country_name,
        CASE
            WHEN COALESCE(fpm.position_played, dp.primary_position) ILIKE '%goalkeeper%' THEN 'Goalkeeper'
            WHEN COALESCE(fpm.position_played, dp.primary_position) ILIKE '%back%'      THEN 'Defender'
            WHEN COALESCE(fpm.position_played, dp.primary_position) ILIKE '%midfield%'  THEN 'Midfielder'
            WHEN COALESCE(fpm.position_played, dp.primary_position) ILIKE '%wing%'
              OR COALESCE(fpm.position_played, dp.primary_position) ILIKE '%forward%'
              OR COALESCE(fpm.position_played, dp.primary_position) ILIKE '%striker%'   THEN 'Forward'
            ELSE 'Unknown'
        END                                AS position_group,
        dp.player_name,
        fpm.goals,
        fpm.xg
    FROM project_dw.fact_player_match fpm
    JOIN project_dw.dim_player dp ON fpm.player_key = dp.player_key
    JOIN project_dw.dim_team   dt ON fpm.team_key   = dt.team_key
)
SELECT
    country_name,
    position_group,
    player_name,
    SUM(goals)               AS total_goals,
    ROUND(SUM(xg), 2)        AS total_xg,
    COUNT(*)                 AS appearances
FROM base
GROUP BY ROLLUP (country_name, position_group, player_name)
ORDER BY country_name NULLS LAST,
         position_group NULLS LAST,
         player_name   NULLS LAST;

-- ------------------------------------------------------------------
-- OLAP-02: CUBE — Competition × Home/Away
-- Produces all combinations plus every subtotal and the grand total.
-- ------------------------------------------------------------------
WITH base AS (
    SELECT
        ds.competition_name,
        CASE WHEN fpm.team_key = dm.home_team_key THEN 'Home' ELSE 'Away' END
                                AS home_away,
        fpm.goals
    FROM project_dw.fact_player_match fpm
    JOIN project_dw.dim_match  dm ON fpm.match_key  = dm.match_key
    JOIN project_dw.dim_season ds ON fpm.season_key = ds.season_key
)
SELECT
    competition_name,
    home_away,
    SUM(goals)               AS total_goals,
    COUNT(*)                 AS appearances
FROM base
GROUP BY CUBE (competition_name, home_away)
ORDER BY competition_name NULLS LAST,
         home_away        NULLS LAST;
