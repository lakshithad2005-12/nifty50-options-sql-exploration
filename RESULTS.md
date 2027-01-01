# Results - NIFTY 50 Options Data Exploration Using SQL

Data: one weekly expiry (4 Jan 2024), 53,991 one-minute rows. All numbers come from `sql/NIFTY50_Options_Analysis.sql`. The one negative-volume row is excluded from volume totals.

## 1. Dataset overview
| Metric | Value |
|---|---|
| Records | 53,991 |
| First / last timestamp | 2024-01-01 09:15 / 2024-01-04 15:29 |
| Expiries / strikes / sources | 1 / 20 / 1 |
| CE records | 26,996 (20 strikes) |
| PE records | 26,995 (20 strikes) |

## 2. Data quality
| Check | Result | Meaning |
|---|---|---|
| Missing values (datetime, close, volume, OI) | 0 | Complete |
| Zero-volume rows | 1,409 (2.6%) | 98.3% are flat bars: no-trade minutes, price carried forward |
| Negative-volume rows | 1 | -4,259,883,546 (21,650 CE, 15:11). Plus 2^32 = 35,083,750, in line with neighbours. Excluded, not deleted |
| Close <= 0.05 | 341 | Very cheap options near expiry |
| Volume fell vs previous minute | 51.2% | Volume is per-minute, not cumulative |
| Contract-days with missing minutes | 2 of 144 | 9 minutes: 21,250 CE (4) and 22,150 PE (5), both on 1 Jan |

## 3. Volume
| Type | Records | Total volume | Avg per minute | Max |
|---|---:|---:|---:|---:|
| CE | 26,995 | 10,507,593,750 | 389,242 | 69,172,450 |
| PE | 26,995 | 10,336,529,650 | 382,905 | 45,834,300 |

CE and PE are nearly equal (CE is 1.6% higher). Total volume does not show bullish or bearish sentiment.

Top strikes (volume rank within type):
| Rank | CE strike | CE volume | PE strike | PE volume |
|---:|---:|---:|---:|---:|
| 1 | 21,650 | 2,818,086,750 | 21,600 | 2,200,374,050 |
| 2 | 21,700 | 1,920,828,450 | 21,650 | 2,161,209,650 |
| 3 | 21,600 | 1,315,128,200 | 21,500 | 1,060,655,350 |

Highest single minute: 69,172,450 at 21,650 CE, 2024-01-04 15:00 (close 4.60, OI 55,041,000). All top 10 minutes were on 4 Jan at strike 21,650.

## 4. Volume by day
| Date | Contracts | Records | Volume |
|---|---:|---:|---:|
| 1 Jan | 38 | 14,241 | 1,789,118,800 |
| 2 Jan | 38 | 14,250 | 2,628,433,800 |
| 3 Jan | 34 | 12,750 | 3,538,869,850 |
| 4 Jan (expiry) | 34 | 12,750 | 12,887,700,950 |

Expiry day = 62% of the 4-day total, with fewer contracts than 1-2 Jan.

## 5. Volume by hour (sorted by average per record)
| Hour | Records | Total | Avg per record |
|---|---:|---:|---:|
| 15 (15:00-15:29 only) | 4,319 | 3,205,245,150 | 742,127 |
| 09 (from 09:15) | 6,471 | 3,366,504,600 | 520,245 |
| 14 | 8,640 | 4,131,179,100 | 478,146 |
| 10 | 8,640 | 3,175,683,900 | 367,556 |
| 13 | 8,640 | 2,442,806,550 | 282,732 |
| 12 | 8,640 | 2,368,490,800 | 274,131 |
| 11 | 8,640 | 2,154,213,300 | 249,330 |

The 14:00 hour has the largest **total** only because the 15:00 hour is half as long. Per minute, the last 30 minutes are busiest. Expiry day makes up 57-69% of each hour's volume, so this pattern mainly reflects expiry-day trading.

## 6. NIFTY 50 spot (index) summary
| Date | Average close | Lowest | Highest | Records |
|---|---:|---:|---:|---:|
| 1 Jan | 21,742.56 | 21,687.90 | 21,831.80 | 361 |
| 2 Jan | 21,639.46 | 21,560.10 | 21,741.45 | 361 |
| 3 Jan | 21,566.28 | 21,510.40 | 21,628.55 | 361 |
| 4 Jan (expiry) | 21,644.51 | 21,582.80 | 21,673.05 | 361 |

On expiry day the index traded in its narrowest range of the four days (about 90 points between the lowest and highest minute close, versus 118-181 points on the other days). The most-traded strikes (21,600-21,700) sit close to where the index traded.

## 7. Options and spot join (moneyness)
`INNER JOIN` on `datetime`: 51,975 of 53,991 option rows matched (96.3%). The spot file ends at 15:15 each day, so minutes 15:16-15:29 are not matched. Those unmatched minutes hold 4-9% of each day's volume (4.0% on 4 Jan), so the table below covers 91-96% of volume per day.

| Date | ATM % | ITM % | OTM % |
|---|---:|---:|---:|
| 1 Jan | 31.6 | 13.3 | 55.1 |
| 2 Jan | 28.5 | 13.7 | 57.8 |
| 3 Jan | 32.6 | 13.1 | 54.2 |
| 4 Jan (expiry) | 50.0 | 6.2 | 43.8 |

ATM = strike within 50 points of the index. On expiry day volume concentrated at and around the current index level.

## Corrections made during the project
- First 50,000 rows were an incomplete slice (all CE, part of PE), so the early CE/PE comparison was invalid.
- The CE volume total in an earlier table included the negative row (6.25B). The corrected figure is 10.51B, and the "PE has higher volume" conclusion was withdrawn.
- Average close and average OI across all strikes were removed: they mix in-the-money and out-of-the-money options and do not mean much.
