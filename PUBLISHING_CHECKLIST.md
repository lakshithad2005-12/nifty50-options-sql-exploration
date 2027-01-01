# GitHub publishing checklist (phone, no laptop)

## A. Verification status: DONE
Confirmed on your phone and matching the documentation: dataset checks, CE/PE volume, JOIN (51,975 matched), spot summary, moneyness (4.2), zero-volume contracts (2.2b) and the 2^32 check (2.5). If you edit any query later, re-run it and compare with RESULTS.md before committing.

## B. Prepare the text
- Add your name at the top of README.md (optional) and today's date.
- Do not include personal details, phone notifications or file paths with your name in any screenshot.

## C. Create the GitHub account
1. Open github.com in Chrome and sign up with an email you will keep.
2. Turn on two-factor authentication (Settings > Password and authentication).

## D. Create the repository
1. Tap + > New repository.
2. Name: `nifty50-options-sql-exploration`. Visibility: **Public**.
3. Do not tick "Add a README". Tap Create repository.

## E. Add files (GitHub website > Add file > Create new file)
Typing a slash in the file name creates a folder. Paste the content of each file, then tap Commit changes.
1. `.gitignore` with these lines (blocks data files from ever being uploaded):
```
*.csv
*.xz
*.zip
*.sqlite
*.db
```
2. `README.md`
3. `sql/NIFTY50_Options_Analysis.sql`
4. `scripts/extract_expiry.py`
5. `results/RESULTS.md`
6. `docs/SQL_CONCEPTS.md`

## F. Verify the repository page
- README shows with tables displayed properly and the links to RESULTS.md and SQL_CONCEPTS.md open.
- No `.csv`, `.xz`, `.sqlite` or `.db` file is in the repo. **Do not upload `database.sqlite`, the spot CSV or the original data.**
- The repo has 6 files in 4 folders.

## G. Resume and applications
- Add the repo link under the project on your resume and LinkedIn.
- Suggested resume entry (every number is verified):

  **NIFTY 50 Options Data Exploration Using SQL | Personal project | GitHub link**
  - Analysed 53,991 one-minute option records from one weekly expiry (4 Jan 2024, 20 strikes, CE and PE) using SQL aggregations, CTEs, window functions (RANK, LAG) and a join with NIFTY 50 index data.
  - Validated data quality: flagged one negative-volume record, 1,409 zero-volume rows and 9 missing minutes; excluded the anomaly from totals without altering the source data.
  - Found that expiry day held 62% of the 4-day volume and that the at-the-money share of volume rose from roughly 30% to 50% on expiry day (this sample only).
  - Built entirely on Android using Termux, Python and SQLite.
- Do not say "analysed the NIFTY options market", and do not claim profits, predictions or sentiment.
- Be ready to explain: the sample mistake and fix, the negative volume, the JOIN match rate, RANK and LAG, and the limitations.

## Optional
- Add an MIT licence for your own code (Add file > Create new file > `LICENSE`, choose a template). It does not cover the dataset, which has its own terms.
