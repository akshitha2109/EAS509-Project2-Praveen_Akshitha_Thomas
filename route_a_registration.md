# Route A registration | Signed forecast bias

**Thomas Joseph, Praveen Kumar and Akshitha Tolupunuri ·**

## Model and decision

The **seasonal ARIMA(0,1,1)(0,1,1)[12]** was chosen as the challenger model. We then compared the two models using the one-month MAE metric, using 34 selection origins. The selected challenger model had a MAE of **13.053 million AUD**. This time we used the New South Wales clothing retailing series, A3349399C. If the expected turnover is less than 102% of the turnover of the corresponding month of the previous year, the buying planner will review discretionary orders for next month.

## Three hypotheses, one family

The signed error for each forecast lead will be computed by deducting our forecast from the actual turnover, which is expressed in AUD millions. A positive average error indicates that our forecasts are, on average, smaller than the actual values. We formulate three two-sided hypotheses.

| Hypothesis | Lead from each monthly origin | Null mean signed error |
|---|---|---|
| H1 | One month | 0 million AUD |
| H2 | Two months | 0 million AUD |
| H3 | Three months | 0 million AUD |

The familywise error rate is set to **0.05** and Holm correction method is used on the three p-values. The minimum absolute mean bias of importance for us will be taken as **AUD 10 million** per lead. This level was chosen prior to considering the calibration errors. This is equivalent to about 3% of the AUD 323.9 million seasonal naïve forecast that we calculated manually in our Stage 1. The multiplier and the costs remain the same as before.

## Dates and dependence

We will use the dated errors from the chosen challenger model in 34 full three-month paths for forecasts that are produced monthly between 30 June 2014 and 31 March 2017. We have 34 planned errors per each lead, exceeding the minimum number of 30. For lead one, we will use July 2014 to April 2017. For lead two, we will use August 2014 to May 2017, and for lead three, September 2014 to June 2017.

For each lead, the errors will be sorted according to their origin dates, and a simple regression with only the intercept estimated. The Newey-West standard error of the intercept will be estimated with Bartlett weights, lag 2 origins, without pre-whitening and with finite sample adjustment. Here, lag 2 is selected since there are overlaps among consecutive three-month forecast horizons. Lag 2 will be used for testing all three hypotheses. The ratio of mean error over its robust standard error will be calculated and then tested via a two-sided t-test with 33 degrees of freedom. If the robust standard error is 0, or we have less than 30 errors, then it means the particular hypothesis cannot be tested.

## Stage 3 reporting

The primary table will have information about the sample size, mean signed error, robust standard error, unadjusted p-value, and Holm-adjusted p-value for each lead. Even when we do not reject the null hypothesis, we would still like to provide the direction and magnitude of bias. The AUD 10 million planning tolerance would be discussed separately from statistical significance. A positive bias in the one-month lead could result in redundant reviews because the forecast is underestimated. Since there are only 34 monthly errors, it is not easy to determine the bias that is persistent. In the case of 16 frozen final origins, we will show the direction and magnitude of bias for each lead. We will follow the same buying policy that was used during calibration.

