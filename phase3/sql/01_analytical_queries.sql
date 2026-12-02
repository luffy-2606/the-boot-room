-- ============================================================
-- The Boot Room — Phase 3
-- Script 01: Analytical SQL Queries (Aggregations)
-- ============================================================
-- SUM / AVG / COUNT aggregations over the football warehouse.
-- "Revenue" from the Phase 3 manual is mapped to Goals (and xG).

SET search_path TO project_dw, project_reporting;

-- ------------------------------------------------------------------
-- AQ-01: Monthly Goals with Growth  (SUM + LAG)
-- The manual's "Monthly Revenue: Month | Revenue | Growth" example.
-- ------------------------------------------------------------------
WITH monthly AS (
    SELECT
        dd.year,
        dd.month,
        dd.month_name,
        SUM(fpm.goals)                    AS total_goals,
        COUNT(DISTINCT fpm.match_key)     AS matches,
        ROUND(AVG(fpm.goals), 3)          AS avg_goals_per_player_match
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
    avg_goals_per_player_match,
    LAG(total_goals) OVER (ORDER BY year, month) AS prev_month_goals,
    ROUND(
        100.0 * (total_goals - LAG(total_goals) OVER (ORDER BY year, month))
        / NULLIF(LAG(total_goals) OVER (ORDER BY year, month), 0),
        2
    )                                            AS growth_pct
FROM monthly
ORDER BY year, month;

-- ------------------------------------------------------------------
-- AQ-02: Top 10 Goal Scorers  (SUM + COUNT + AVG)
-- ------------------------------------------------------------------
SELECT
    dp.player_name,
    dt.team_name,
    COUNT(*)                          AS matches,
    SUM(fpm.goals)                    AS total_goals,
    ROUND(AVG(fpm.goals), 3)          AS goals_per_match,
    ROUND(SUM(fpm.xg), 2)             AS total_xg
FROM project_dw.fact_player_match fpm
JOIN project_dw.dim_player dp ON fpm.player_key = dp.player_key
JOIN project_dw.dim_team   dt ON fpm.team_key   = dt.team_key
GROUP BY dp.player_name, dt.team_name
HAVING SUM(fpm.goals) > 0
ORDER BY total_goals DESC, total_xg DESC
LIMIT 10;

-- ------------------------------------------------------------------
-- AQ-03: Team Attack — Goals vs Expected Goals  (SUM)
-- ------------------------------------------------------------------
SELECT
    dt.team_name,
    ds.competition_name,
    SUM(fpm.goals)                    AS goals,
    ROUND(SUM(fpm.xg), 2)             AS xg,
    ROUND(SUM(fpm.goals)::NUMERIC - SUM(fpm.xg), 2) AS xg_differential
FROM project_dw.fact_player_match fpm
JOIN project_dw.dim_team   dt ON fpm.team_key   = dt.team_key
JOIN project_dw.dim_season ds ON fpm.season_key = ds.season_key
GROUP BY dt.team_name, ds.competition_name
ORDER BY goals DESC
LIMIT 15;

-- ------------------------------------------------------------------
-- AQ-04: Team Pass Accuracy  (SUM + AVG)
-- ------------------------------------------------------------------
SELECT
    dt.team_name,
    SUM(fpm.passes_completed)         AS passes_completed,
    SUM(fpm.passes_attempted)         AS passes_attempted,
    ROUND(100.0 * SUM(fpm.passes_completed) / NULLIF(SUM(fpm.passes_attempted), 0), 1)
                                       AS pass_accuracy_pct,
    ROUND(AVG(fpm.passes_attempted), 1) AS avg_passes_per_player_match
FROM project_dw.fact_player_match fpm
JOIN project_dw.dim_team dt ON fpm.team_key = dt.team_key
GROUP BY dt.team_name
HAVING SUM(fpm.passes_attempted) > 0
ORDER BY pass_accuracy_pct DESC;

-- ------------------------------------------------------------------
-- AQ-05: Final League Standings  (COUNT over periodic snapshot)
-- ------------------------------------------------------------------
SELECT
    dt.team_name,
    ds.season_name,
    fls.league_position,
    fls.points,
    fls.games_played,
    fls.goals_for,
    fls.goals_against,
    fls.goal_difference,
    fls.form_last_5
FROM project_dw.fact_league_standing fls
JOIN project_dw.dim_team   dt ON fls.team_key   = dt.team_key
JOIN project_dw.dim_season ds ON fls.season_key = ds.season_key
WHERE fls.matchday = (
    SELECT MAX(matchday)
    FROM project_dw.fact_league_standing fls2
    WHERE fls2.season_key = fls.season_key
)
ORDER BY ds.season_name, fls.league_position;

-- ------------------------------------------------------------------
-- AQ-06: Player Goal Involvement  (SUM goals + assists, COUNT matches)
-- ------------------------------------------------------------------
SELECT
    dp.player_name,
    dp.nationality,
    COUNT(*)                              AS matches,
    SUM(fpm.goals)                        AS goals,
    SUM(fpm.assists)                      AS assists,
    SUM(fpm.goals) + SUM(fpm.assists)     AS goal_involvements
FROM project_dw.fact_player_match fpm
JOIN project_dw.dim_player dp ON fpm.player_key = dp.player_key
GROUP BY dp.player_name, dp.nationality
HAVING SUM(fpm.goals) + SUM(fpm.assists) > 0
ORDER BY goal_involvements DESC
LIMIT 15;
