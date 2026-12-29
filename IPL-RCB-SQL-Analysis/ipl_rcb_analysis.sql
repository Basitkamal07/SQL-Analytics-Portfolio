/* =====================================================================
   RCB IPL STRATEGY — STUDENT ANSWER TEMPLATE
   ===================================================================== */

USE ipl;

-- Objective averages use runs per batting match, not runs per dismissal.
-- Objective bowling averages use wickets per bowling match, not runs per wicket.
-- Each answer is independent; only original dataset tables are read.
-- MySQL 8.0+; derived tables exist only within their SELECT statement.
-- Team ID 2 = RCB; ordinary innings only.

/* =====================================================================
   OBJECTIVE QUESTIONS
   ===================================================================== */

-- O1.
-- List the different dtypes of columns in table "ball_by_ball" (using
-- information schema)

SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE, COLUMN_KEY FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = 'ipl' AND LOWER(TABLE_NAME) = 'ball_by_ball' ORDER BY ORDINAL_POSITION;



-- O2.
-- What is the total number of runs scored in 1st season by RCB (bonus: also
-- include the extra runs using the extra runs table)

-- First available season in Matches is 2013; 2008 has no match records.
SELECT SUM(d.bat_runs) AS bat_runs, SUM(d.extra_runs) AS extra_runs, SUM(d.bat_runs+d.extra_runs) AS total_with_extras
FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) d JOIN Matches m ON m.Match_Id=d.Match_Id
WHERE d.Team_Batting=2 AND m.Season_Id=(SELECT MIN(Season_Id) FROM Matches);



-- O3.
-- How many players were more than the age of 25 during season 2014?

-- Age at first match of 2014 for players who appeared that season.
SELECT COUNT(DISTINCT p.Player_Id) AS players_over_25_in_2014
FROM Player p JOIN Player_Match pm ON pm.Player_Id=p.Player_Id
JOIN Matches m ON m.Match_Id=pm.Match_Id JOIN Season s ON s.Season_Id=m.Season_Id
WHERE s.Season_Year=2014 AND TIMESTAMPDIFF(YEAR,p.DOB,(SELECT MIN(m2.Match_Date) FROM Matches m2 JOIN Season s2 ON s2.Season_Id=m2.Season_Id WHERE s2.Season_Year=2014))>25;



-- O4.
-- How many matches did RCB win in 2013?

SELECT COUNT(*) AS rcb_wins_2013 FROM Matches m JOIN Season s ON s.Season_Id=m.Season_Id WHERE s.Season_Year=2013 AND m.Match_Winner=2;



-- O5.
-- List the top 10 players according to their strike rate in the last 4
-- seasons

SELECT p.Player_Name, SUM(d.bat_runs) AS runs, SUM(d.faced) AS balls_faced,
ROUND(100.0*SUM(d.bat_runs)/NULLIF(SUM(d.faced),0),2) AS strike_rate
FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) d JOIN Player p ON p.Player_Id=d.Striker JOIN Matches m ON m.Match_Id=d.Match_Id JOIN Season s ON s.Season_Id=m.Season_Id
WHERE s.Season_Year BETWEEN (SELECT MAX(Season_Year)-3 FROM Season) AND (SELECT MAX(Season_Year) FROM Season)
GROUP BY p.Player_Id,p.Player_Name HAVING SUM(d.faced)>0 ORDER BY strike_rate DESC,p.Player_Name LIMIT 10;



-- O6.
-- What are the average runs scored by each batsman considering all the
-- seasons?

WITH stats AS (SELECT player_id,SUM(runs) AS total_runs,COUNT(DISTINCT Match_Id) AS matches,1.0*SUM(runs)/COUNT(DISTINCT Match_Id) AS avg_runs FROM (
SELECT Match_Id,Innings_No,Striker AS player_id,Team_Batting AS team_id,SUM(bat_runs) AS runs,SUM(faced) AS balls FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No,Striker,Team_Batting
) AS src GROUP BY player_id) SELECT p.Player_Name,total_runs,matches,ROUND(avg_runs,2) AS avg_runs_per_match FROM stats JOIN Player p ON p.Player_Id=stats.player_id ORDER BY avg_runs DESC,p.Player_Name;



-- O7.
-- What are the average wickets taken by each bowler considering all the
-- seasons?

WITH stats AS (SELECT player_id,SUM(wickets) AS total_wickets,COUNT(DISTINCT Match_Id) AS matches,1.0*SUM(wickets)/COUNT(DISTINCT Match_Id) AS avg_wkts FROM (
SELECT Match_Id,Innings_No,Bowler AS player_id,Team_Bowling AS team_id,SUM(bowler_wicket) AS wickets,SUM(legal_ball) AS legal_balls,SUM(conceded) AS conceded FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No,Bowler,Team_Bowling
) AS src GROUP BY player_id HAVING SUM(wickets)>0) SELECT p.Player_Name,total_wickets,matches,ROUND(avg_wkts,2) AS avg_wickets_per_match FROM stats JOIN Player p ON p.Player_Id=stats.player_id ORDER BY avg_wkts DESC,p.Player_Name;



-- O8.
-- List all the players who have average runs scored greater than the overall
-- average and who have taken wickets greater than the overall average

WITH bat AS (SELECT player_id,SUM(runs) AS total_runs,COUNT(DISTINCT Match_Id) AS matches,1.0*SUM(runs)/COUNT(DISTINCT Match_Id) AS avg_runs FROM (
SELECT Match_Id,Innings_No,Striker AS player_id,Team_Batting AS team_id,SUM(bat_runs) AS runs,SUM(faced) AS balls FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No,Striker,Team_Batting
) AS src GROUP BY player_id), bowl AS (SELECT player_id,SUM(wickets) AS total_wickets,COUNT(DISTINCT Match_Id) AS matches,1.0*SUM(wickets)/COUNT(DISTINCT Match_Id) AS avg_wkts FROM (
SELECT Match_Id,Innings_No,Bowler AS player_id,Team_Bowling AS team_id,SUM(bowler_wicket) AS wickets,SUM(legal_ball) AS legal_balls,SUM(conceded) AS conceded FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No,Bowler,Team_Bowling
) AS src GROUP BY player_id HAVING SUM(wickets)>0) SELECT p.Player_Name,ROUND(bat.avg_runs,2) AS avg_runs,ROUND(bowl.avg_wkts,2) AS avg_wkts FROM bat JOIN bowl USING(player_id) JOIN Player p ON p.Player_Id=bat.player_id WHERE bat.avg_runs>(SELECT AVG(avg_runs) FROM bat) AND bowl.avg_wkts>(SELECT AVG(avg_wkts) FROM bowl) ORDER BY bat.avg_runs DESC,p.Player_Name;



-- O9.
-- Create a table rcb_record table that shows the wins and losses of RCB in an
-- individual venue.

DROP TABLE IF EXISTS rcb_record;
CREATE TABLE rcb_record AS SELECT v.Venue_Id,v.Venue_Name,SUM(CASE WHEN m.Match_Winner=2 THEN 1 ELSE 0 END) AS wins,SUM(CASE WHEN m.Match_Winner IN (m.Team_1,m.Team_2) AND m.Match_Winner<>2 THEN 1 ELSE 0 END) AS losses FROM Matches m JOIN Venue v ON v.Venue_Id=m.Venue_Id WHERE 2 IN (m.Team_1,m.Team_2) GROUP BY v.Venue_Id,v.Venue_Name;
SELECT Venue_Id,Venue_Name,wins,losses FROM rcb_record ORDER BY wins DESC,Venue_Name;



-- O10.
-- What is the impact of bowling style on wickets taken?

WITH stats AS (SELECT player_id,SUM(wickets) AS total_wickets,COUNT(DISTINCT Match_Id) AS matches,1.0*SUM(wickets)/COUNT(DISTINCT Match_Id) AS avg_wkts FROM (
SELECT Match_Id,Innings_No,Bowler AS player_id,Team_Bowling AS team_id,SUM(bowler_wicket) AS wickets,SUM(legal_ball) AS legal_balls,SUM(conceded) AS conceded FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No,Bowler,Team_Bowling
) AS src GROUP BY player_id HAVING SUM(wickets)>0) SELECT bs.Bowling_skill AS bowling_style,SUM(total_wickets) AS total_wickets,COUNT(*) AS num_bowlers,ROUND(1.0*SUM(total_wickets)/COUNT(*),2) AS wickets_per_bowler FROM stats JOIN Player p ON p.Player_Id=stats.player_id JOIN Bowling_Style bs ON bs.Bowling_Id=p.Bowling_skill GROUP BY bs.Bowling_skill ORDER BY total_wickets DESC;



-- O11.
-- Write the SQL query to provide a status of whether the performance of the
-- team is better than the previous year's performance on the basis of the
-- number of runs scored by the team in the season and the number of
-- wickets taken

WITH yearly AS (SELECT s.Season_Year,
SUM(CASE WHEN d.Team_Batting=2 THEN d.bat_runs+d.extra_runs ELSE 0 END) AS runs,
SUM(CASE WHEN d.Team_Bowling=2 THEN d.team_wicket ELSE 0 END) AS wickets
FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) d JOIN Matches m ON m.Match_Id=d.Match_Id JOIN Season s ON s.Season_Id=m.Season_Id WHERE 2 IN (d.Team_Batting,d.Team_Bowling) GROUP BY s.Season_Year),
prev AS (SELECT yearly.*,LAG(runs) OVER(ORDER BY Season_Year) AS prev_runs,LAG(wickets) OVER(ORDER BY Season_Year) AS prev_wickets FROM yearly)
SELECT Season_Year,runs,wickets AS wkts,runs-prev_runs AS runs_vs_prev,wickets-prev_wickets AS wkts_vs_prev,CASE WHEN prev_runs IS NULL THEN 'No previous data' WHEN runs>prev_runs AND wickets>prev_wickets THEN 'Better' WHEN runs<prev_runs AND wickets<prev_wickets THEN 'Worse' WHEN runs=prev_runs AND wickets=prev_wickets THEN 'Same' ELSE 'Mixed' END AS performance_status FROM prev ORDER BY Season_Year;



-- O12.
-- Can you derive more KPIs for the team strategy?

SELECT s.Season_Year,COUNT(*) AS played,SUM(CASE WHEN m.Match_Winner=2 THEN 1 ELSE 0 END) AS wins,ROUND(100.0*SUM(CASE WHEN m.Match_Winner=2 THEN 1 ELSE 0 END)/COUNT(*),2) AS win_pct FROM Matches m JOIN Season s ON s.Season_Id=m.Season_Id WHERE 2 IN (m.Team_1,m.Team_2) GROUP BY s.Season_Year ORDER BY s.Season_Year;
SELECT ROUND(100.0*SUM(CASE WHEN bat_runs IN (4,6) THEN bat_runs ELSE 0 END)/NULLIF(SUM(bat_runs),0),2) AS pct_runs_from_boundaries FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src WHERE Team_Batting=2;
SELECT p.Player_Name,SUM(d.bat_runs) AS runs FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) d JOIN Player p ON p.Player_Id=d.Striker WHERE d.Team_Batting=2 GROUP BY p.Player_Id,p.Player_Name ORDER BY runs DESC,p.Player_Name LIMIT 5;



-- O13.
-- Using SQL, write a query to find out the average wickets taken by each
-- bowler in each venue. Also, rank bowlers within each venue based on their
-- average wickets.

WITH stats AS (SELECT m.Venue_Id,b.player_id,SUM(b.wickets) AS wickets,1.0*SUM(b.wickets)/COUNT(DISTINCT b.Match_Id) AS avg_wickets FROM (
SELECT Match_Id,Innings_No,Bowler AS player_id,Team_Bowling AS team_id,SUM(bowler_wicket) AS wickets,SUM(legal_ball) AS legal_balls,SUM(conceded) AS conceded FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No,Bowler,Team_Bowling
) b JOIN Matches m ON m.Match_Id=b.Match_Id GROUP BY m.Venue_Id,b.player_id HAVING SUM(b.wickets)>0)
SELECT v.Venue_Name,p.Player_Name,stats.wickets,ROUND(stats.avg_wickets,2) AS avg_wickets,DENSE_RANK() OVER(PARTITION BY stats.Venue_Id ORDER BY stats.avg_wickets DESC) AS venue_rank FROM stats JOIN Venue v ON v.Venue_Id=stats.Venue_Id JOIN Player p ON p.Player_Id=stats.player_id ORDER BY v.Venue_Name,venue_rank,p.Player_Name;



-- O14.
-- Which of the given players have consistently performed well in past
-- seasons? (will you use any visualization to solve the problem)

WITH yearly AS (SELECT b.player_id,s.Season_Year,SUM(b.runs) AS runs FROM (
SELECT Match_Id,Innings_No,Striker AS player_id,Team_Batting AS team_id,SUM(bat_runs) AS runs,SUM(faced) AS balls FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No,Striker,Team_Batting
) b JOIN Matches m ON m.Match_Id=b.Match_Id JOIN Season s ON s.Season_Id=m.Season_Id GROUP BY b.player_id,s.Season_Year)
SELECT p.Player_Name,COUNT(*) AS seasons_played,ROUND(AVG(y.runs),2) AS avg_runs_per_season,MIN(y.runs) AS worst_season,MAX(y.runs) AS best_season,ROUND(STDDEV_POP(y.runs),2) AS runs_stddev FROM yearly y JOIN Player p ON p.Player_Id=y.player_id GROUP BY p.Player_Id,p.Player_Name HAVING COUNT(*)=4 ORDER BY avg_runs_per_season DESC,runs_stddev,p.Player_Name;
-- Chart: average season runs versus standard deviation; high average and low variation indicate consistency.



-- O15.
-- Are there players whose performance is more suited to specific venues or
-- conditions? (how would you present this using charts?)

SELECT p.Player_Name,v.Venue_Name,SUM(b.runs) AS runs,SUM(b.balls) AS balls,ROUND(100.0*SUM(b.runs)/NULLIF(SUM(b.balls),0),2) AS strike_rate FROM (
SELECT Match_Id,Innings_No,Striker AS player_id,Team_Batting AS team_id,SUM(bat_runs) AS runs,SUM(faced) AS balls FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No,Striker,Team_Batting
) b JOIN Player p ON p.Player_Id=b.player_id JOIN Matches m ON m.Match_Id=b.Match_Id JOIN Venue v ON v.Venue_Id=m.Venue_Id GROUP BY p.Player_Id,p.Player_Name,v.Venue_Id,v.Venue_Name HAVING SUM(b.balls)>=60 ORDER BY strike_rate DESC,p.Player_Name,v.Venue_Name LIMIT 25;
-- Chart: player-by-venue strike-rate heatmap.


/* =====================================================================
   SUBJECTIVE QUESTIONS
   ===================================================================== */

-- S1.
-- How does the toss decision affect the result of the match? (which
-- visualizations could be used to present your answer better) And is the
-- impact limited to only specific venues?

SELECT t.Toss_Name,COUNT(*) AS decided_matches,SUM(CASE WHEN m.Toss_Winner=m.Match_Winner THEN 1 ELSE 0 END) AS toss_winner_wins,ROUND(100.0*AVG(CASE WHEN m.Toss_Winner=m.Match_Winner THEN 1.0 ELSE 0.0 END),2) AS win_pct FROM Matches m JOIN Toss_Decision t ON t.Toss_Id=m.Toss_Decide WHERE m.Match_Winner IN (m.Team_1,m.Team_2) GROUP BY t.Toss_Name;
SELECT v.Venue_Name,t.Toss_Name,COUNT(*) AS matches,ROUND(100.0*AVG(CASE WHEN m.Toss_Winner=m.Match_Winner THEN 1.0 ELSE 0.0 END),2) AS win_pct FROM Matches m JOIN Venue v ON v.Venue_Id=m.Venue_Id JOIN Toss_Decision t ON t.Toss_Id=m.Toss_Decide WHERE m.Match_Winner IN (m.Team_1,m.Team_2) GROUP BY v.Venue_Name,t.Toss_Name HAVING COUNT(*)>=5 ORDER BY v.Venue_Name,t.Toss_Name;
-- Compare grouped bars for bat vs field and venue heatmap; association is not causation.
-- Finding: Field: 85/153 (55.56%); bat: 43/100 (43.00%). Eden Gardens: field 62.50%, bat 30.00%.


-- S2.
-- Suggest some of the players who would be best fit for the team.

SELECT p.Player_Name,SUM(b.runs) AS runs,ROUND(100.0*SUM(b.runs)/NULLIF(SUM(b.balls),0),2) AS strike_rate FROM (
SELECT Match_Id,Innings_No,Striker AS player_id,Team_Batting AS team_id,SUM(bat_runs) AS runs,SUM(faced) AS balls FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No,Striker,Team_Batting
) b JOIN Player p ON p.Player_Id=b.player_id GROUP BY p.Player_Id,p.Player_Name HAVING SUM(b.balls)>=300 ORDER BY runs DESC LIMIT 10;
SELECT p.Player_Name,SUM(b.wickets) AS wickets,ROUND(6.0*SUM(b.conceded)/NULLIF(SUM(b.legal_balls),0),2) AS economy FROM (
SELECT Match_Id,Innings_No,Bowler AS player_id,Team_Bowling AS team_id,SUM(bowler_wicket) AS wickets,SUM(legal_ball) AS legal_balls,SUM(conceded) AS conceded FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No,Bowler,Team_Bowling
) b JOIN Player p ON p.Player_Id=b.player_id GROUP BY p.Player_Id,p.Player_Name HAVING SUM(b.legal_balls)>=300 ORDER BY wickets DESC LIMIT 10;
-- Use historical leaders as candidates, not confirmed auction availability.
-- Finding: Historical candidates: V Kohli (2467 runs), DA Warner (2348), AB de Villiers (1955, SR 167.38); B Kumar (74 wickets, economy 7.12), SP Narine (61, economy 6.39). Retain existing core where feasible.


-- S3.
-- What are some of the parameters that should be focused on while selecting
-- the players?

-- Focus on runs per innings, strike rate, consistency, economy, wickets per innings, phase performance, venue suitability and sample size. Auction price, fitness, availability and leadership need external data.



-- S4.
-- Which players offer versatility in their skills and can contribute
-- effectively with both bat and ball? (can you visualize the data for the
-- same)

WITH bat AS (SELECT player_id,SUM(runs) AS runs,SUM(balls) AS balls FROM (
SELECT Match_Id,Innings_No,Striker AS player_id,Team_Batting AS team_id,SUM(bat_runs) AS runs,SUM(faced) AS balls FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No,Striker,Team_Batting
) AS src GROUP BY player_id), bowl AS (SELECT player_id,SUM(wickets) AS wickets,SUM(legal_balls) AS balls FROM (
SELECT Match_Id,Innings_No,Bowler AS player_id,Team_Bowling AS team_id,SUM(bowler_wicket) AS wickets,SUM(legal_ball) AS legal_balls,SUM(conceded) AS conceded FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No,Bowler,Team_Bowling
) AS src GROUP BY player_id)
SELECT p.Player_Name,bat.runs,bowl.wickets,ROUND(100.0*bat.runs/NULLIF(bat.balls,0),2) AS strike_rate FROM bat JOIN bowl USING(player_id) JOIN Player p ON p.Player_Id=bat.player_id WHERE bat.runs>=300 AND bowl.wickets>=15 ORDER BY bowl.wickets DESC,bat.runs DESC;
-- Scatter chart: runs on X, wickets on Y, label players. Thresholds are analytical choices.
-- Finding: SR Watson: 1309 runs, 46 wickets; RA Jadeja: 670 runs, 51 wickets; AD Russell: 527 runs, 30 wickets, SR 172.79.


-- S5.
-- Are there players whose presence positively influences the morale and
-- performance of the team? (justify your answer using visualization)

WITH rcb_matches AS (SELECT Match_Id,CASE WHEN Match_Winner=2 THEN 1 ELSE 0 END AS won FROM Matches WHERE 2 IN (Team_1,Team_2) AND Match_Winner IN (Team_1,Team_2)), roster AS (SELECT DISTINCT Player_Id FROM Player_Match WHERE Team_Id=2)
SELECT p.Player_Name,SUM(CASE WHEN pm.Player_Id IS NOT NULL THEN 1 ELSE 0 END) AS played,SUM(CASE WHEN pm.Player_Id IS NULL THEN 1 ELSE 0 END) AS absent,ROUND(100.0*AVG(CASE WHEN pm.Player_Id IS NOT NULL THEN r.won END),2) AS win_pct_with,ROUND(100.0*AVG(CASE WHEN pm.Player_Id IS NULL THEN r.won END),2) AS win_pct_without FROM roster a JOIN Player p ON p.Player_Id=a.Player_Id CROSS JOIN rcb_matches r LEFT JOIN Player_Match pm ON pm.Match_Id=r.Match_Id AND pm.Player_Id=a.Player_Id AND pm.Team_Id=2 GROUP BY p.Player_Id,p.Player_Name HAVING SUM(CASE WHEN pm.Player_Id IS NOT NULL THEN 1 ELSE 0 END)>=5 AND SUM(CASE WHEN pm.Player_Id IS NULL THEN 1 ELSE 0 END)>=5 ORDER BY win_pct_with DESC;
-- Use paired bars for win rates with/without players; morale is not measured and selection/opponent effects confound the comparison.
-- Finding: CJ Jordan: 77.78% with (9 matches), 47.06% without (51); Mandeep Singh: 69.23% with (13), 46.81% without (47). These are associations, not causal effects.


-- S6.
-- What would you suggest to RCB before going to the mega auction?

-- Use S2, S4, O10 and O15 to shortlist balanced batters, wicket-taking bowlers and all-rounders. Reserve budget for economical death bowlers; verify availability, prices and squad rules separately.
-- Finding: Prioritize B Kumar/SP Narine-type economical bowlers and Watson/Russell-type all-rounders, subject to availability. RCB opposition scoring rate was 8.83 in 2016.


-- S7.
-- What do you think could be the factors contributing to the high-scoring
-- matches and the impact on viewership and team strategies

WITH innings AS (SELECT Match_Id,Innings_No,SUM(bat_runs+extra_runs) AS runs,SUM(CASE WHEN bat_runs IN (4,6) THEN bat_runs ELSE 0 END) AS boundary_runs FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) AS src GROUP BY Match_Id,Innings_No)
SELECT v.Venue_Name,COUNT(*) AS innings,ROUND(AVG(i.runs),2) AS avg_score,SUM(CASE WHEN i.runs>=180 THEN 1 ELSE 0 END) AS innings_180_plus,ROUND(100.0*SUM(i.boundary_runs)/NULLIF(SUM(i.runs),0),2) AS boundary_run_pct FROM innings i JOIN Matches m ON m.Match_Id=i.Match_Id JOIN Venue v ON v.Venue_Id=m.Venue_Id GROUP BY v.Venue_Name ORDER BY avg_score DESC;
-- Boundary hitting, venue and bowling quality may explain scoring; viewership is not recorded, so its effect cannot be measured.



-- S8.
-- Analyze the impact of home-ground advantage on team performance and
-- identify strategies to maximize this advantage for RCB.

SELECT CASE WHEN Venue_Id=1 THEN 'Home' ELSE 'Other venues' END AS venue_group,COUNT(*) AS matches,SUM(CASE WHEN Match_Winner=2 THEN 1 ELSE 0 END) AS wins,ROUND(100.0*SUM(CASE WHEN Match_Winner=2 THEN 1 ELSE 0 END)/NULLIF(SUM(CASE WHEN Match_Winner IN (Team_1,Team_2) THEN 1 ELSE 0 END),0),2) AS win_pct FROM Matches WHERE 2 IN (Team_1,Team_2) GROUP BY CASE WHEN Venue_Id=1 THEN 'Home' ELSE 'Other venues' END;
-- Compare home vs other venues using bars; tailor bowling and batting plans to observed venue performance.
-- Finding: Home: 16 wins in 29 matches (27 decided), 59.26%; other venues: 15 wins in 33, 45.45%. Difference 13.81 percentage points.


-- S9.
-- Come up with a visual and analytical analysis of the RCB's past season's
-- performance and potential reasons for them not winning a trophy.

SELECT s.Season_Year,COUNT(*) AS matches_played,SUM(CASE WHEN m.Match_Winner=2 THEN 1 ELSE 0 END) AS wins,
ROUND(100.0*SUM(CASE WHEN m.Match_Winner=2 THEN 1 ELSE 0 END)/NULLIF(SUM(CASE WHEN m.Match_Winner IN (m.Team_1,m.Team_2) THEN 1 ELSE 0 END),0),2) AS win_pct
FROM Matches m JOIN Season s ON s.Season_Id=m.Season_Id WHERE 2 IN (m.Team_1,m.Team_2) GROUP BY s.Season_Year ORDER BY s.Season_Year;
SELECT s.Season_Year,ROUND(6.0*SUM(CASE WHEN d.Team_Batting=2 THEN d.bat_runs+d.extra_runs ELSE 0 END)/NULLIF(SUM(CASE WHEN d.Team_Batting=2 THEN d.legal_ball ELSE 0 END),0),2) AS scoring_rate,
ROUND(6.0*SUM(CASE WHEN d.Team_Bowling=2 THEN d.bat_runs+d.extra_runs ELSE 0 END)/NULLIF(SUM(CASE WHEN d.Team_Bowling=2 THEN d.legal_ball ELSE 0 END),0),2) AS opposition_scoring_rate,
ROUND(100.0*SUM(CASE WHEN d.Team_Batting=2 AND d.bat_runs IN (4,6) THEN 1 ELSE 0 END)/NULLIF(SUM(CASE WHEN d.Team_Batting=2 THEN d.faced ELSE 0 END),0),2) AS boundary_pct
FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) d JOIN Matches m ON m.Match_Id=d.Match_Id JOIN Season s ON s.Season_Id=m.Season_Id WHERE 2 IN (d.Team_Batting,d.Team_Bowling) GROUP BY s.Season_Year ORDER BY s.Season_Year;
WITH yearly AS (SELECT s.Season_Year,
SUM(CASE WHEN d.Team_Batting=2 THEN d.bat_runs+d.extra_runs ELSE 0 END) AS runs,
SUM(CASE WHEN d.Team_Bowling=2 THEN d.team_wicket ELSE 0 END) AS wickets
FROM (
SELECT b.*,COALESCE(b.Runs_Scored,0) AS bat_runs,COALESCE(e.Extra_Runs,0) AS extra_runs,
CASE WHEN e.Extra_Type_Id=2 THEN 0 ELSE 1 END AS faced,
CASE WHEN e.Extra_Type_Id IN (2,4) THEN 0 ELSE 1 END AS legal_ball,
COALESCE(b.Runs_Scored,0)+CASE WHEN e.Extra_Type_Id IN (2,4) THEN COALESCE(e.Extra_Runs,0) ELSE 0 END AS conceded,
CASE WHEN w.Kind_Out IN (1,2,4,6,7,8) THEN 1 ELSE 0 END AS bowler_wicket,
CASE WHEN w.Kind_Out IS NOT NULL AND w.Kind_Out<>5 THEN 1 ELSE 0 END AS team_wicket
FROM Ball_by_Ball b LEFT JOIN Extra_Runs e ON e.Match_Id=b.Match_Id AND e.Innings_No=b.Innings_No AND e.Over_Id=b.Over_Id AND e.Ball_Id=b.Ball_Id
LEFT JOIN Wicket_Taken w ON w.Match_Id=b.Match_Id AND w.Innings_No=b.Innings_No AND w.Over_Id=b.Over_Id AND w.Ball_Id=b.Ball_Id WHERE b.Innings_No IN (1,2)
) d JOIN Matches m ON m.Match_Id=d.Match_Id JOIN Season s ON s.Season_Id=m.Season_Id WHERE 2 IN (d.Team_Batting,d.Team_Bowling) GROUP BY s.Season_Year),
prev AS (SELECT yearly.*,LAG(runs) OVER(ORDER BY Season_Year) AS prev_runs,LAG(wickets) OVER(ORDER BY Season_Year) AS prev_wickets FROM yearly)
SELECT prev.*,CASE WHEN prev_runs IS NULL THEN 'No previous data' WHEN runs>prev_runs AND wickets>prev_wickets THEN 'Better' WHEN runs<prev_runs AND wickets<prev_wickets THEN 'Worse' WHEN runs=prev_runs AND wickets=prev_wickets THEN 'Same' ELSE 'Mixed' END AS performance_status FROM prev ORDER BY Season_Year;
-- Use season-wise line charts of wins, scoring rate and wickets; totals depend on matches played. Dataset lacks explicit playoff stage and trophy fields; causes are hypotheses, not proof.
-- Finding: 2013: 9 wins, 2571 runs, 103 wickets; 2014: 5, 2093, 73; 2015: 8, 2311, 103; 2016: 9, 2977, 98. 2014 scoring rate 7.79 vs opposition 8.07; 2016 scoring improved to 9.61 but opposition rate rose to 8.83. Focus on bowling and consistency. Trophy history beyond 2016 is outside scope.


-- S10.
-- How would you approach this problem, if the objective and subjective
-- questions weren't given?

-- Define the business goal, audit data coverage and keys, clean data, build match/innings metrics, compare RCB against other teams, analyze seasons and venues, shortlist players, visualize findings and validate recommendations.



-- S11.
-- In the "Match" table, some entries in the "Opponent_Team" column are
-- incorrectly spelled as "Delhi_Capitals" instead of "Delhi_Daredevils".
-- Write an SQL query to replace all occurrences of "Delhi_Capitals" with
-- "Delhi_Daredevils".

-- Hypothetical schema in question (not present in supplied database):
-- UPDATE `Match` SET Opponent_Team='Delhi_Daredevils' WHERE Opponent_Team='Delhi_Capitals';
-- Actual schema: team names are stored in Team. Existing name is Delhi Daredevils.
SELECT Team_Id,Team_Name FROM Team WHERE Team_Name LIKE 'Delhi%';
UPDATE Team SET Team_Name='Delhi Daredevils' WHERE Team_Id=6 AND Team_Name IN ('Delhi_Capitals','Delhi Capitals');
SELECT Team_Id,Team_Name FROM Team WHERE Team_Id=6;



/* ===================================== END OF FILE ===================================== */
