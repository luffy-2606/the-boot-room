-- ============================================================
-- The Boot Room — Phase 3
-- Script 03: Reporting Views
-- ============================================================
-- Phase 3 manual views, mapped to football:
--   vw_monthly_sales        -> vw_monthly_goals
--   vw_customer_analysis    -> vw_team_analysis
--   vw_product_performance  -> vw_player_performance

SET search_path TO project_reporting, project_dw;

-- ------------------------------------------------------------------
-- vw_monthly_goals  (Month | Goals | Growth)
-- ------------------------------------------------------------------
DROP VIEW IF EXISTS project_reporting.vw_monthly_goals CASCADE;
CREATE VIEW project_reporting.vw_monthly_goals AS
WITH monthly AS (
    SELECT
        dd.year,
        dd.month,
        dd.month_name,
        SUM(fpm.goals)                    AS total_goals,
        COUNT(DISTINCT fpm.match_key)     AS matches
    FROM project_dw.fact_player_match fpm
    JOIN project_dw.dim_date dd ON fpm.date_key = dd.date_key
    GROUP BY dd.year, dd.month, dd.month_name
)
SELECT
    year,
    month,
    month_name,
    total_goals,
    matches,
    LAG(total_goals) OVER (ORDER BY year, month) AS prev_month_goals,
    ROUND(
        100.0 * (total_goals - LAG(total_goals) OVER (ORDER BY year, month))
        / NULLIF(LAG(total_goals) OVER (ORDER BY year, month), 0),
        2
    )                                            AS growth_pct
FROM monthly;

-- ------------------------------------------------------------------
-- vw_team_analysis  (team = "customer")
-- ------------------------------------------------------------------
DROP VIEW IF EXISTS project_reporting.vw_team_analysis CASCADE;
CREATE VIEW project_reporting.vw_team_analysis AS
SELECT
    dt.team_key,
    dt.team_name,
    dt.country_name,
    ds.competition_name,
    ds.season_name,
    COUNT(DISTINCT fpm.match_key)  AS matches,
    SUM(fpm.goals)                 AS goals,
    ROUND(SUM(fpm.xg), 2)          AS xg,
    SUM(fpm.shots)                 AS shots,
    SUM(fpm.shots_on_target)       AS shots_on_target,
    SUM(fpm.passes_completed)      AS passes_completed,
    SUM(fpm.passes_attempted)      AS passes_attempted,
    ROUND(100.0 * SUM(fpm.passes_completed) / NULLIF(SUM(fpm.passes_attempted), 0), 1)
                                   AS pass_accuracy_pct,
    SUM(fpm.yellow_cards)          AS yellow_cards,
    SUM(fpm.red_cards)             AS red_cards
FROM project_dw.fact_player_match fpm
JOIN project_dw.dim_team   dt ON fpm.team_key   = dt.team_key
JOIN project_dw.dim_season ds ON fpm.season_key = ds.season_key
GROUP BY dt.team_key, dt.team_name, dt.country_name,
         ds.competition_name, ds.season_name;

-- ------------------------------------------------------------------
-- vw_player_performance  (player = "product")
-- ------------------------------------------------------------------
DROP VIEW IF EXISTS project_reporting.vw_player_performance CASCADE;
CREATE VIEW project_reporting.vw_player_performance AS
SELECT
    dp.player_key,
    dp.player_name,
    dp.nationality,
    CASE
        WHEN COALESCE(MAX(fpm.position_played), dp.primary_position) ILIKE '%goalkeeper%' THEN 'Goalkeeper'
        WHEN COALESCE(MAX(fpm.position_played), dp.primary_position) ILIKE '%back%'      THEN 'Defender'
        WHEN COALESCE(MAX(fpm.position_played), dp.primary_position) ILIKE '%midfield%'  THEN 'Midfielder'
        WHEN COALESCE(MAX(fpm.position_played), dp.primary_position) ILIKE '%wing%'
          OR COALESCE(MAX(fpm.position_played), dp.primary_position) ILIKE '%forward%'
          OR COALESCE(MAX(fpm.position_played), dp.primary_position) ILIKE '%striker%'   THEN 'Forward'
        ELSE 'Unknown'
    END                                AS position_group,
    dt.team_name,
    ds.competition_name,
    COUNT(*)                           AS matches,
    SUM(fpm.goals)                     AS goals,
    SUM(fpm.assists)                   AS assists,
    ROUND(SUM(fpm.xg), 2)              AS xg,
    SUM(fpm.shots)                     AS shots,
    SUM(fpm.shots_on_target)           AS shots_on_target,
    SUM(fpm.key_passes)                AS key_passes,
    SUM(fpm.minutes_played)            AS minutes,
    ROUND(SUM(fpm.goals)::NUMERIC / NULLIF(COUNT(*), 0), 3) AS goals_per_match
FROM project_dw.fact_player_match fpm
JOIN project_dw.dim_player dp ON fpm.player_key = dp.player_key
JOIN project_dw.dim_team   dt ON fpm.team_key   = dt.team_key
JOIN project_dw.dim_season ds ON fpm.season_key = ds.season_key
GROUP BY dp.player_key, dp.player_name, dp.nationality, dp.primary_position,
         dt.team_name, ds.competition_name;
