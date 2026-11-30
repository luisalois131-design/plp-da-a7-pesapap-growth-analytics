# PesaPap Growth Analytics

## Project Summary
This repository contains the analysis for "PesaPap", a Kenyan digital payments startup. We built a data pipeline from raw source data, cleaned anomalous pre-signup transactions, computed vital KPIs, ran cohort retention models, and statistically evaluated an onboarding A/B test.

## Database Description
- **users**:
  - `user_id` (Primary Key): Unique customer identifier
  - `signup_date`: Date the user registered on the app
  - `county`: Regional division of the user
  - `acquisition_channel`: Channel via which user signed up

- **transactions**:
  - `txn_id` (Primary Key): Unique transaction identifier
  - `user_id` (Foreign Key): References `users.user_id`
  - `txn_date`: Transaction occurrence date
  - `product`: Type of service (e.g. Airtime, Send Money)
  - `amount`: Transaction value

- **experiment**:
  - `user_id` (Primary Key, Foreign Key): References `users.user_id`
  - `group`: Target user split (A - Control, B - Simplified screen)
  - `converted`: Onboarding completion outcome (1 or 0)

## How to Run
1. Install required packages:
   ```bash
   pip install -r requirements.txt
   ```
2. Run the data generator to generate datasets:
   ```bash
   python generate_data.py
   ```
3. Run the analysis workbook: `pesapap_analysis.ipynb`.

## Headline Recommendation
**Delay the rollout of the simplified onboarding screen (Group B).** Although a raw comparison shows a +31.96% lift in conversion, a statistically significant **Sample Ratio Mismatch (SRM) (p = 0.0374)** indicates the experiment suffers from assignment or telemetry bias, rendering the conclusions unreliable until randomization integrity is fully audited and restored.
