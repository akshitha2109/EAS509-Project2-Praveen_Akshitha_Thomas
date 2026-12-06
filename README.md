# Stage 2 · Forecast and choose

**Thomas Joseph, Praveen Kumar and Akhshitha Tolupunuri · EAS 509**

We investigated the months in which a clothing buyer in New South Wales should check the discretionary orders for the following month. **We concluded that we should check the orders if the lower boundary of the seasonal ARIMA 90% confidence interval is below 102% of the previous year’s turnover for the same month.** Of 34 decisions to calibrate, our criteria failed to detect one shortage while providing 16 false positives. The total cost was 20 planning-hours equivalent, compared to 23 for monthly checks. [Stage 2 report](Praveen_Akshitha_Thomas_Stage1.pdf)· [Frozen protocol](protocol.md)

## Forecast comparison

The monthly turnover of clothing from the Australian Bureau of Statistics is used in millions of AUD. The training of the models was based on the data set for the period from April 1982 to June 2011. Then, at the end of each month, we included the most recent data and re-fitted the model and made the forecast for the next three months. All the models were compared against each other based on the same 34 forecast start dates.

| Model | 1 month MAE / RMSE | 2 months MAE / RMSE | 3 months MAE / RMSE |
|---|---:|---:|---:|
| Seasonal naïve | 37.48 / 45.17 | 37.80 / 45.39 | 38.44 / 45.90 |
| Seasonal ARIMA | 13.05 / 16.45 | 16.16 / 20.29 | 18.79 / 23.22 |
| Calendar regression | 28.47 / 32.73 | 27.14 / 31.37 | 26.98 / 31.12 |

The selected model was seasonal ARIMA(0,1,1)(0,1,1)[12] on the basis of one-month MAE. We used this criterion in stage 1 because of the buyer’s one-month forecast horizon. Seasonal naïve was still used as our baseline model. The autocorrelation of one-month errors at lag 1 was equal to 0.36 for seasonal ARIMA, 0.80 for seasonal naïve and 0.83 for calendar regression. This indicates that even our best model had some autocorrelation between consecutive months’ errors. Selection strategy · Forecast performance scores

In all 28 years of our training dataset December was the month with the highest turnover. Even without the last five years the loading vector cosine similarity of the first principal component of the normalized monthly turnover profile was very high – 0.99947. Since there was always December peak every year, we used month dummy variables together with time trend in our log-turnover regression model.

For instance, as of June 30, 2011, the purchaser was aware of the turnover of July 2010 that was AUD 331.50 million. In light of that, the cutoff value for the turnover of July 2011 would be AUD 338.13 million. The seasonal ARIMA model forecasted the value of AUD 325.47 million, which was lower than the cutoff point, and thus, it would require a review. Actual turnover of July wasAUD 305.60 million. Dated Selection Forecasts

## Prediction intervals and buying costs

We computed model-based and empirical 90% prediction intervals for both of the final models. For both models and for both horizons, the 34 errors of the absolute calibration error were sorted by size, and the 32nd observation was taken to be the empirical radius. All six radii were computed independently. For the buying decision, the lower bound of the model-based interval was used at each forecast point in time. For one month forecast horizon, the seasonal ARIMA model-based interval covered only 26 out of 34 observations, which is below the anticipated coverage of 90%. [Empirical radii](results/calibration_radii.csv) · [Interval results](results/calibration_interval_summary.csv)

Calibration period was July 2014 - June 2017. Out of 34 possible one-month decisions, there were 11 shortfall. We assumed that four planner-hours equivalence is the cost of a miss and one for a false alarm. Last three columns correspond to the overall cost if the cost of miss is set to be equal to two, four or eight units.

| Policy | Misses | False alarms | Cost at 2 | Cost at 4 | Cost at 8 |
|---|---:|---:|---:|---:|---:|
| Seasonal naïve point | 0 | 23 | 23 | 23 | 23 |
| Seasonal naïve lower bound | 0 | 23 | 23 | 23 | 23 |
| Seasonal ARIMA point | 7 | 4 | 18 | 32 | 60 |
| **Seasonal ARIMA lower bound** | **1** | **16** | **18** | **20** | **24** |
| Always review | 0 | 23 | 23 | 23 | 23 |
| Never review | 11 | 0 | 22 | 44 | 88 |

Using the seasonal ARIMA lower bound approach compared to the point forecast, we found 6 additional shortfalls but 12 more false alarms. Taking into account our cost ratio of 4 to 1, we managed to decrease the overall cost from 32 to 20. Increasing the cost of missing a shortfall to 8 units made always reviewing cheaper than our chosen policy by 1 unit. [Replay of calibration](results/calibration_policy_summary.csv)

## Route A and the final evaluation

Before examining calibration errors, we registered three two-sided tests of whether seasonal ARIMA’s mean signed error equals zero, one at each forecast horizon of 1, 2, and 3 months. Signed error is actual turnover minus the point forecast. Each horizon has 34 dated calibration errors. In Stage 3, we will estimate the mean error at each horizon and test it using Newey–West standard errors with lag 2. We will report the estimated biases, raw p-values, and Holm-adjusted p-values using a familywise significance level of 0.05. We set AUD 10 million as the smallest practically important absolute mean bias. A positive mean indicates underforecasting and could trigger extra reviews.

July 2017 to December 2018 should be saved for Stage 3. We will test the frozen rule only once and use 16 eligible final origins. The result of this test will be reported first. R Markdown analysis repeats the results of tables from Stage 2 using the `aus_retail.csv` file. [R Markdown analysis](stage2.Rmd) · [Frozen protocol](protocol.md)
