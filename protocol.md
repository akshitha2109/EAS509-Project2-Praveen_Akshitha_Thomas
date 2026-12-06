# Stage 2 freeze | New South Wales clothing retailing

**Thomas Joseph, Praveen Kumar and Akhshitha Tolupunuri · EAS 509**  

## Our operating rule

Three forecasts for the monthly statewide clothing turnover in AUD millions are produced. After the end of every month, when the lower 90% prediction limit of the onemonth SARIMA forecast is less than 1.02 times the turnover of the corresponding month from the previous year, the buying planner will analyze the next discretionary orders. This cut-off level is applied to the actual turnover to see whether the shortage exists. If the values are equal, then the objective is achieved. The comparison of the forecast to the cut-off is conducted with full precision. As for the actual value, which is calculated in tenths of a million, it is multiplied by 100, whereas the previous year value is multiplied by 102.

Four planner-hours are considered in case of missing a shortage, one in case of a false alarm, and zero = when the decision is right. One decision is made for every eligible forecast origin using the one month-ahead forecast.

## Dates, inputs and updating

The assumption made is that the data for each month becomes available by the end of that month. We use the original data from April 1982 onwards, add the newly available monthly data and re-run the models every time based on all the data available till then. Model specification, seasonality, scoring criteria and policy remain same throughout. In case of both the final models, 1, 2 and 3 month ahead forecasts are computed using the same forecast origin. An origin is considered only when all three forecasted months are within the same block. The forecasts are scored after the realization of the target month's actual data.

| Block | Target-month window | First and last eligible origin | Complete paths |
|---|---|---|---:|
| Initial training | Apr 1982–Jun 2011 | Mar 31, 1983–Mar 31, 2011 | 337 |
| Selection | Jul 2011–Jun 2014 | Jun 30, 2011–Mar 31, 2014 | 34 |
| Calibration | Jul 2014–Jun 2017 | Jun 30, 2014–Mar 31, 2017 | 34 |
| Final | Jul 2017–Dec 2018 | Jun 30, 2017–Sep 30, 2018 | 16 |

## Our finalists and intervals

Signed Error is calculated by taking the difference between the point forecast and the actual value in AUD millions. Positive error indicates that our forecast is less than the actual value. MAE and RMSE are calculated independently for each forecast horizon. Our choice of challenger model is based on one-month MAE. The MAE for SARIMA was 13.053 while for the log-turnover regression with linear trend and months indicator was 28.472. Seasonal naïve benchmark had MAE of 37.479. In case of same MAE for two models, we chose the one with lower one-month RMSE. If both were the same, we chose calendar regression.

Seasonal naïve. We rely on the last known value of the same month for our predictions. For the computation of the model based interval, we derive the root mean square of the previous 12 months’ differences that are known at each forecasting horizon. As all three forecast horizons fall within one seasonal cycle, we compute the lower and upper boundaries by subtracting and adding the above value multiplied by the 95th percentile of the standard normal distribution to the point forecast.

Seasonal ARIMA. The model ARIMA(0,1,1)(0,1,1)[12] is estimated by maximum likelihood on the original turnover data without the drift component. From the estimated model, we derive three forecasts along with their corresponding prediction standard errors. The model-based interval is computed as follows: the standard error is multiplied by the 95th percentile of the standard normal distribution and then subtracted and added to the point forecast.

We also compute the empirical symmetric 90% interval for each selected model based on the point forecast and frozen radius. For each finalist and forecast horizon, we sort the 34 absolute calibration errors and use the 32nd smallest as the empirical radius. Six frozen radii are used. The numbers in the table are in millions of Australian dollars and rounded to six decimal places. The raw values are used for final scoring. [Frozen radii](results/calibration_radii.csv)

| Finalist | Lead 1 radius | Lead 2 radius | Lead 3 radius |
|---|---:|---:|---:|
| Seasonal naïve | 52.400000 | 52.400000 | 52.400000 |
| Seasonal ARIMA | 39.864311 | 46.367737 | 35.533290 |

The radii in the empirical case remain constant in the last block. The model-based intervals are re-computed at every new origin based on the history thus far. The decision rules for the lower bound make use of their respective model-based bounds in both the replays. The empirical coverage in calibration is purely descriptive as the same errors were used to find the radii.

## Calibration decision

Among the 34 calibrated lead-one targets, 11 targets fell below the target. The rule with the minimum cost was chosen, where each miss incurred a cost of four units. In cases where there was more than one rule with equal cost, the preference was given to the rule that had the fewest number of misses. In case of a tie, we follow this hierarchy: Always Review, Never Review, Benchmark Point, SARIMA Point, Benchmark Lower Bound, SARIMA Lower Bound.

| Policy | Flags | Misses | False alarms | Cost at 2 | Cost at 4 | Cost at 8 |
|---|---:|---:|---:|---:|---:|---:|
| Seasonal naïve point | 34 | 0 | 23 | 23 | 23 | 23 |
| Seasonal naïve lower | 34 | 0 | 23 | 23 | 23 | 23 |
| SARIMA point | 8 | 7 | 4 | 18 | 32 | 60 |
| **SARIMA lower** | **26** | **1** | **16** | **18** | **20** | **24** |
| Always review | 34 | 0 | 23 | 23 | 23 | 23 |
| Never review | 0 | 11 | 0 | 22 | 44 | 88 |

The cost associated with the rule chosen was 20 for the approved ratio, which is three units lower than always reviewing. For the cost of missing one observation being 2 units, the cost associated with both SARIMA point and lower rules was equal to 18. For the cost of missing one observation being 8 units, the cost associated with always reviewing and both seasonal naïve rules was 23, which is one unit lower than that of the SARIMA lower rule.

## Route A and final evaluation

We registered three two sided SARIMA mean-error hypotheses before examining the calibration errors. At each lead (1, 2 and 3 months), the null is a mean signed error of zero. Our practical threshold is an absolute mean bias of AUD 10 million. We use familywise alpha 0.05 and Holm adjustment across the three raw p-values.

At each forecast horizon, we will use a Bartlett Newey–West standard error with lag 2 origins, no prewhitening, and a finite-sample adjustment.
