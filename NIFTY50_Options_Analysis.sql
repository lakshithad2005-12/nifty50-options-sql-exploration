-- =====================================================================
-- NIFTY 50 Options Data Exploration Using SQL
-- Database: SQLite   |   Data: one complete weekly expiry (4 Jan 2024)
-- Main table : nifty50_expiry_2024_01_04      (53,991 one-minute rows)
-- Spot table : nifty50_spot_2024_01_01_to_04  (NIFTY 50 index, 1 minute)
-- Volume note: volume is traded quantity per minute (not cumulative).
--              One negative volume row is excluded where noted (volume >= 0).
-- =====================================================================


-- ---------------------------------------------------------------------
-- SECTION 1: DATASET OVERVIEW
-- ---------------------------------------------------------------------

-- 1.1 Size and coverage
SELECT COUNT(*)                    AS total_records,
       MIN(datetime)               AS first_timestamp,
       MAX(datetime)               AS last_timestamp,
       COUNT(DISTINCT expiry)      AS expiries,
       COUNT(DISTINCT strike)      AS strikes,
       COUNT(DISTINCT source)      AS sources
FROM nifty50_expiry_2024_01_04;

-- 1.2 Calls (CE) vs puts (PE): record counts
SELECT option_type,
       COUNT(*)                AS records,
       COUNT(DISTINCT strike)  AS strikes
FROM nifty50_expiry_2024_01_04
GROUP BY option_type;


-- ---------------------------------------------------------------------
-- SECTION 2: DATA QUALITY
-- ---------------------------------------------------------------------

-- 2.1 Missing, zero, negative and very low values
SELECT COUNT(*) AS total_records,
       SUM(CASE WHEN datetime IS NULL OR close IS NULL
                  OR volume IS NULL OR oi IS NULL THEN 1 ELSE 0 END) AS rows_with_missing_values,
       SUM(CASE WHEN volume = 0     THEN 1 ELSE 0 END) AS zero_volume_rows,
       SUM(CASE WHEN volume < 0     THEN 1 ELSE 0 END) AS negative_volume_rows,
       SUM(CASE WHEN close <= 0.05  THEN 1 ELSE 0 END) AS low_close_rows
FROM nifty50_expiry_2024_01_04;

-- 2.2 What are the zero-volume rows? Flat bars (open = high = low = close)
--     suggest a minute with no trades, where the price is carried forward
SELECT COUNT(*) AS zero_volume_rows,
       SUM(CASE WHEN open = high AND high = low AND low = close THEN 1 ELSE 0 END) AS flat_bars,
       ROUND(100.0 * SUM(CASE WHEN open = high AND high = low AND low = close THEN 1 ELSE 0 END)
             / COUNT(*), 1) AS flat_pct
FROM nifty50_expiry_2024_01_04
WHERE volume = 0;

-- 2.2b Which contracts have the most zero-volume rows?
SELECT strike, option_type, COUNT(*) AS zero_volume_rows
FROM nifty50_expiry_2024_01_04
WHERE volume = 0
GROUP BY strike, option_type
ORDER BY zero_volume_rows DESC
LIMIT 5;

-- 2.3 The negative-volume record
SELECT datetime, strike, option_type, close, volume, oi
FROM nifty50_expiry_2024_01_04
WHERE volume < 0;

-- 2.4 Same contract, minutes around it (are neighbouring volumes normal?)
SELECT datetime, close, volume, oi
FROM nifty50_expiry_2024_01_04
WHERE strike = 21650 AND option_type = 'CE'
  AND datetime BETWEEN '2024-01-04 15:08' AND '2024-01-04 15:14'
ORDER BY datetime;

-- 2.5 Test of one possible cause: add 2^32 (4,294,967,296) to the negative value
--     This is only a clue, the real cause is not known
SELECT volume, volume + 4294967296 AS volume_plus_2_pow_32
FROM nifty50_expiry_2024_01_04
WHERE volume < 0;

-- 2.6 Is volume cumulative or per-minute? (window function LAG)
--     If it were cumulative it would almost never fall within a day
WITH v AS (
    SELECT volume,
           LAG(volume) OVER (PARTITION BY strike, option_type, SUBSTR(datetime, 1, 10)
                             ORDER BY datetime) AS prev_volume
    FROM nifty50_expiry_2024_01_04
    WHERE volume >= 0
)
SELECT COUNT(*) AS minutes_compared,
       SUM(CASE WHEN volume < prev_volume THEN 1 ELSE 0 END) AS volume_fell,
       ROUND(100.0 * SUM(CASE WHEN volume < prev_volume THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_fell
FROM v
WHERE prev_volume IS NOT NULL;

-- 2.7 Missing minutes: a full day has 375 one-minute bars (09:15 to 15:29)
SELECT strike, option_type, SUBSTR(datetime, 1, 10) AS trade_date,
       COUNT(*) AS bars, 375 - COUNT(*) AS missing_minutes
FROM nifty50_expiry_2024_01_04
GROUP BY strike, option_type, SUBSTR(datetime, 1, 10)
HAVING COUNT(*) < 375
ORDER BY trade_date, strike;


-- ---------------------------------------------------------------------
-- SECTION 3: VOLUME ANALYSIS (negative volume row excluded)
-- ---------------------------------------------------------------------

-- 3.1 Volume by option type
SELECT option_type,
       COUNT(*)            AS records,
       SUM(volume)         AS total_volume,
       ROUND(AVG(volume))  AS avg_volume_per_minute,
       MAX(volume)         AS max_volume
FROM nifty50_expiry_2024_01_04
WHERE volume >= 0
GROUP BY option_type;

-- 3.2 Ten highest-volume minutes
SELECT datetime, strike, option_type, close, volume, oi
FROM nifty50_expiry_2024_01_04
WHERE volume >= 0
ORDER BY volume DESC
LIMIT 10;

-- 3.3 Top 5 strikes by volume, ranked separately for CE and PE (window function RANK)
WITH strike_volume AS (
    SELECT strike, option_type, SUM(volume) AS total_volume
    FROM nifty50_expiry_2024_01_04
    WHERE volume >= 0
    GROUP BY strike, option_type
),
ranked AS (
    SELECT option_type, strike, total_volume,
           RANK() OVER (PARTITION BY option_type ORDER BY total_volume DESC) AS volume_rank
    FROM strike_volume
)
SELECT * FROM ranked
WHERE volume_rank <= 5
ORDER BY option_type, volume_rank;

-- 3.4 Daily volume (contracts per day are not equal, see column contracts)
SELECT SUBSTR(datetime, 1, 10)                          AS trade_date,
       COUNT(DISTINCT strike || option_type)            AS contracts,
       COUNT(*)                                         AS records,
       SUM(CASE WHEN volume >= 0 THEN volume ELSE 0 END) AS total_volume
FROM nifty50_expiry_2024_01_04
GROUP BY SUBSTR(datetime, 1, 10)
ORDER BY trade_date;

-- 3.5 Volume by hour. The 15:00 hour has only 30 minutes, so compare the
--     average per record, not the total
SELECT SUBSTR(datetime, 12, 2) AS hour,
       COUNT(*)                AS records,
       SUM(volume)             AS total_volume,
       ROUND(AVG(volume))      AS avg_volume_per_record
FROM nifty50_expiry_2024_01_04
WHERE volume >= 0
GROUP BY SUBSTR(datetime, 12, 2)
ORDER BY avg_volume_per_record DESC;


-- ---------------------------------------------------------------------
-- SECTION 4: NIFTY 50 SPOT PRICE AND JOIN
-- Spot data ends at 15:15 each day, so the last 14 minutes have no match
-- ---------------------------------------------------------------------

-- 4.0 Daily summary of the NIFTY 50 index (spot) for the same four days
SELECT DATE(datetime)       AS trading_date,
       ROUND(AVG(close), 2) AS average_spot_close,
       MIN(close)           AS lowest_spot_close,
       MAX(close)           AS highest_spot_close,
       COUNT(*)             AS records
FROM nifty50_spot_2024_01_01_to_04
GROUP BY DATE(datetime)
ORDER BY trading_date;

-- 4.1 How many option rows found a spot price at the same minute?
SELECT COUNT(*) AS option_rows,
       SUM(CASE WHEN s.datetime IS NOT NULL THEN 1 ELSE 0 END) AS matched_rows,
       ROUND(100.0 * SUM(CASE WHEN s.datetime IS NOT NULL THEN 1 ELSE 0 END) / COUNT(*), 1) AS matched_pct
FROM nifty50_expiry_2024_01_04 o
LEFT JOIN nifty50_spot_2024_01_01_to_04 s ON s.datetime = o.datetime;

-- 4.2 Share of volume by moneyness, per day (my own definition, see README)
--     ATM = strike within 50 points of spot, ITM = in the money, OTM = out of the money
--     Only rows with a matching spot minute are used (91-96% of each day's volume)
SELECT SUBSTR(o.datetime, 1, 10) AS trade_date,
       CASE WHEN ABS(o.strike - s.close) <= 50 THEN '1 ATM'
            WHEN (o.option_type = 'CE' AND o.strike < s.close)
              OR (o.option_type = 'PE' AND o.strike > s.close) THEN '2 ITM'
            ELSE '3 OTM' END    AS moneyness,
       SUM(o.volume)            AS total_volume,
       ROUND(100.0 * SUM(o.volume)
             / SUM(SUM(o.volume)) OVER (PARTITION BY SUBSTR(o.datetime, 1, 10)), 1) AS pct_of_day
FROM nifty50_expiry_2024_01_04 o
JOIN nifty50_spot_2024_01_01_to_04 s ON s.datetime = o.datetime
WHERE o.volume >= 0
GROUP BY SUBSTR(o.datetime, 1, 10), moneyness
ORDER BY trade_date, moneyness;
