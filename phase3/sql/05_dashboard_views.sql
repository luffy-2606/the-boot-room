-- The Boot Room: views for the Power BI dashboard
-- Run after 03_reporting_views.sql

-- One row per TEAM per MATCH (from match scores, so it covers every match)
DROP VIEW IF EXISTS project_reporting.vw_team_match;
CREATE VIEW project_reporting.vw_team_match AS
WITH sides AS (
    SELECT match_key, season_key, match_date, home_team_key AS team_key,
           'Home' AS home_away, home_score AS goals_for, away_score AS goals_against
    FROM project_dw.dim_match
    UNION ALL
    SELECT match_key, season_key, match_date, away_team_key,
           'Away', away_score, home_score
    FROM project_dw.dim_match
),
scored AS (
    SELECT s.*,
        CASE WHEN goals_for > goals_against THEN 'Win'
             WHEN goals_for = goals_against THEN 'Draw' ELSE 'Loss' END AS result,
        CASE WHEN goals_for > goals_against THEN 3
             WHEN goals_for = goals_against THEN 1 ELSE 0 END AS points
    FROM sides s
),
with_ppg AS (
    SELECT sc.*, AVG(points) OVER (PARTITION BY team_key, season_key) AS ppg
    FROM scored sc
)
SELECT
    w.match_key, w.season_key, w.team_key, w.match_date,
    DATE_TRUNC('month', w.match_date)::DATE AS month_start,
    w.home_away, w.goals_for, w.goals_against, w.result, w.points,
    CASE WHEN ds.season_name = '2015/2016'
          AND ds.competition_name IN ('La Liga','Premier League','Serie A','Ligue 1')
         THEN 1 ELSE 0 END AS full_season,
    CASE WHEN w.ppg >= 2.0 THEN '1. Title contender'
         WHEN w.ppg >= 1.5 THEN '2. European chaser'
         WHEN w.ppg >= 1.1 THEN '3. Mid-table'
         ELSE '4. Struggler' END AS team_segment
FROM with_ppg w
JOIN project_dw.dim_season ds ON ds.season_key = w.season_key;

-- One row per PLAYER per MATCH (only the matches that have event data)
DROP VIEW IF EXISTS project_reporting.vw_player_match;
CREATE VIEW project_reporting.vw_player_match AS
SELECT
    f.match_key, f.season_key, f.team_key, f.player_key, p.player_name,
    CASE
        WHEN f.position_played ILIKE '%goalkeeper%' THEN 'Goalkeeper'
        WHEN f.position_played ILIKE '%back%'       THEN 'Defender'
        WHEN f.position_played ILIKE '%midfield%'   THEN 'Midfielder'
        WHEN f.position_played ILIKE '%wing%'
          OR f.position_played ILIKE '%forward%'
          OR f.position_played ILIKE '%striker%'    THEN 'Forward'
        ELSE 'Unknown'
    END AS position_group,
    f.minutes_played, f.goals, f.assists, f.xg, f.shots
FROM project_dw.fact_player_match f
JOIN project_dw.dim_player p ON p.player_key = f.player_key;
