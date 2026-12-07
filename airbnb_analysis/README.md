# NYC Airbnb Price Analysis (2019)

An end-to-end data analytics project on the Kaggle **New York City Airbnb Open Data** dataset
(48,895 listings). It covers cleaning, EDA and visualisation in Python (pandas, NumPy, matplotlib),
SQL analysis in SQLite, and a Power BI dashboard.

## Business questions
1. What do NYC Airbnb listings cost, and how is price distributed?
2. Which boroughs, neighbourhoods and room types are most and least expensive?
3. What drives price: location, room type, availability, minimum nights, reviews?
4. How do single-listing hosts differ from commercial hosts?

## Project structure
```
airbnb_project/
  airbnb_analysis.ipynb      Jupyter notebook (same steps as the script)
  airbnb_analysis.py         Full pipeline: clean -> EDA -> charts -> regression -> SQL -> exports
  airbnb_queries.sql         18 SQL queries (CTEs, window functions, CASE WHEN, JOIN, NTILE)
  airbnb_clean.csv           Cleaned dataset (48,884 rows, 23 columns)
  airbnb.db                  SQLite database (table: listings)
  regression_coefficients.csv
  data/                      Raw Kaggle file
  assets/                    NYC borough map image
  charts/                    11 PNG charts
  sql_results/               Output of each SQL query (q1.csv ... q18.csv)
  powerbi/                   Power BI-ready CSVs + POWER_BI_GUIDE.md (steps and DAX)
```

## How to run
```bash
pip install -r requirements.txt
python airbnb_analysis.py          # or open airbnb_analysis.ipynb and run all cells
```
Run it from the project folder. The script rebuilds every chart, the database and the exports.

## Process
**1. Cleaning (pandas)**
- Dropped 11 listings priced at $0. No duplicate rows or IDs were found.
- `reviews_per_month` was blank for the 10,052 listings with no reviews, so it was filled with 0.
- `last_review` was parsed to a date. Missing `name` and `host_name` values were set to "Unknown".
- Price outliers were **flagged, not deleted**, using the IQR rule (fence = $334; 6.1% of listings).

**2. Feature engineering:** `price_tier`, `host_type`, `availability_band`, `min_nights_band`,
`has_reviews`, `log_price`, `is_price_outlier`.

**3. EDA and charts (pandas, NumPy, matplotlib):** distributions, borough and room-type comparisons,
neighbourhood rankings, correlation heatmap, price vs availability / minimum nights / reviews,
price-tier mix, host types, and a price map over the supplied borough image.

**4. Modelling (NumPy):** a log-linear regression solved with `numpy.linalg.lstsq` (R-squared = 0.52).

**5. SQL (SQLite):** KPIs, median via `ROW_NUMBER`, pivots with `CASE WHEN`, per-borough
`RANK`, CTE + JOIN premium vs borough average, `NTILE` price quartiles, host segmentation.

**6. Power BI:** step-by-step build, DAX measures and layout in `powerbi/POWER_BI_GUIDE.md`.

## Key findings
| | Finding |
|---|---|
| Price level | Median **$106**, mean **$153**. The mean is pulled up by a long tail of luxury listings (skew = 19). |
| Supply | Manhattan (44%) and Brooklyn (41%) hold **85%** of listings. |
| Boroughs | Manhattan is the most expensive (avg **$197**, median $150). Brooklyn avg $124, Queens $100, Bronx $88. |
| Room type | Entire homes average **$212** vs **$90** private rooms and **$70** shared rooms. |
| Neighbourhoods | Priciest (30+ listings): **Tribeca** (median $295), NoHo, Flatiron, Midtown. Cheapest: Corona, Woodhaven, Borough Park. |
| Price tiers | 32% Budget, 33% Standard, 27% Premium, **8% Luxury ($300+)**. Luxury is **13%** in Manhattan vs 2 to 5% elsewhere. |
| Drivers | Room type and borough dominate. Relative to an entire home in Manhattan, a private room is about **54% cheaper**, a shared room **69% cheaper**, and a Bronx or Staten Island listing about **43% cheaper**. |
| Hosts | 514 commercial hosts (5+ listings) control **11.5%** of listings and are available **247 days/yr** vs **79** for single-listing hosts. |
| Reviews | The cheapest three quartiles average 23 to 26 reviews; the top quartile averages 18. About 20% of listings have never been reviewed. |

## Data-quality note
The most expensive listings ($7,500 to $10,000/night) include a private room in Astoria and several
listings with `availability_365 = 0`. These look like placeholder or test prices rather than real
rates, which is why medians and the IQR outlier flag are used for most comparisons. A sensible next
step would be to exclude them with `is_price_outlier = 0`.

## Limitations and next steps
- The data is a 2019 snapshot with no booking or calendar information, so price is the *listed* price, not the price paid.
- The dataset has no bedrooms, bathrooms or ratings, which limits the model. The Inside Airbnb city files include them.
- Possible extensions: gradient-boosting price prediction, neighbourhood clustering, text analysis of listing names.
