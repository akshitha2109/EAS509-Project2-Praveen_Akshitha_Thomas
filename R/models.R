# New South Wales clothing retailing. Monetary values are in AUD millions.
stage2_models <- c("seasonal_naive", "sarima", "calendar")

load_retail <- function(csv_path, cutoff) {
  cutoff <- as.Date(format(as.Date(cutoff), "%Y-%m-01"))
  header <- names(read.csv(csv_path, nrows = 0, check.names = FALSE))
  keys <- c("State", "Industry", "Series ID", "Month")
  stopifnot(all(c(keys, "Turnover") %in% header))
  types <- setNames(rep("NULL", length(header)), header)
  types[keys] <- "character"
  index <- read.csv(csv_path, colClasses = types, check.names = FALSE)
  rows <- which(index$State == "New South Wales" & index$Industry == "Clothing retailing")
  stopifnot(length(rows) > 0, all(index[["Series ID"]][rows] == "A3349399C"))

  labels <- index$Month[rows]
  month_num <- match(substr(labels, 6, 8), month.abb)
  dates <- as.Date(sprintf("%s-%02d-01", substr(labels, 1, 4), month_num))
  stopifnot(!anyNA(dates))
  eligible <- dates <= cutoff
  rows <- rows[eligible]
  dates <- dates[eligible]
  expected <- seq(as.Date("1982-04-01"), cutoff, by = "month")
  stopifnot(length(rows) > 0, identical(sort(dates), expected))

  # Row 1 is the header, so skip = record index skips all preceding lines.
  runs <- split(rows, cumsum(c(TRUE, diff(rows) != 1L)))
  types[] <- "NULL"
  types["Turnover"] <- "numeric"
  amounts <- unlist(lapply(runs, function(ids) {
    read.csv(csv_path, skip = ids[1], nrows = length(ids), header = FALSE,
             col.names = header, colClasses = types, check.names = FALSE)$Turnover
  }), use.names = FALSE)
  data <- data.frame(month = dates, turnover = amounts, tenths = round(10 * amounts))
  stopifnot(all(is.finite(amounts)), all(amounts > 0),
            all(abs(amounts - data$tenths / 10) < 1e-8))
  data <- data[order(data$month), ]
  rownames(data) <- NULL
  data
}

forecast_origin <- function(history, origin, models = stage2_models) {
  origin <- as.Date(origin)
  n <- nrow(history)
  target <- seq(origin + 1, by = "month", length.out = 3)
  stopifnot(n >= 24L, length(models) > 0L, !anyDuplicated(models),
            all(models %in% stage2_models), format(target[1], "%d") == "01",
            history$month[n] == as.Date(format(origin, "%Y-%m-01")))
  reference_row <- n + 1:3 - 12L
  y <- history$turnover
  reference <- y[reference_row]
  threshold <- 102 * history$tenths[reference_row] / 1000
  z <- qnorm(0.95)
  output <- vector("list", length(models))

  for (i in seq_along(models)) {
    model <- models[i]
    if (model == "seasonal_naive") {
      point <- reference
      # All three horizons use one seasonal innovation in a period 12 random walk.
      sigma <- sqrt(mean(diff(y, lag = 12)^2))
      lower <- point - z * sigma
      upper <- point + z * sigma
    } else if (model == "sarima") {
      fit <- arima(y, order = c(0, 1, 1),
                   seasonal = list(order = c(0, 1, 1), period = 12),
                   include.mean = FALSE, method = "ML", optim.control = list(maxit = 400))
      if (fit$code != 0) stop("SARIMA did not converge at ", origin)
      pred <- predict(fit, n.ahead = 3)
      point <- as.numeric(pred$pred)
      lower <- point - z * as.numeric(pred$se)
      upper <- point + z * as.numeric(pred$se)
    } else {
      month_factor <- function(d) factor(format(d, "%m"), levels = sprintf("%02d", 1:12))
      train <- data.frame(y = y, time = seq_len(n), month = month_factor(history$month))
      future <- data.frame(time = n + 1:3, month = month_factor(target))
      fit <- lm(log(y) ~ time + month, data = train)
      pred <- exp(predict(fit, newdata = future, interval = "prediction", level = 0.90))
      point <- pred[, "fit"]  # conditional median in AUD millions for absolute error
      lower <- pred[, "lwr"]
      upper <- pred[, "upr"]
    }
    output[[i]] <- data.frame(
      origin = origin, horizon = 1:3, target = target, model = model,
      point = as.numeric(point), lower90 = as.numeric(lower), upper90 = as.numeric(upper),
      reference_month = history$month[reference_row], reference = reference,
      threshold = threshold, training_n = n, training_end = origin
    )
  }
  do.call(rbind, output)
}

replay_block <- function(data, start, end, models = stage2_models) {
  start <- as.Date(format(as.Date(start), "%Y-%m-01"))
  end <- as.Date(format(as.Date(end), "%Y-%m-01"))
  targets <- seq(start, end, by = "month")
  target_rows <- match(targets, data$month)
  stopifnot(length(target_rows) >= 3L, !anyNA(target_rows))
  first_targets <- head(target_rows, -2L)
  ledger <- do.call(rbind, lapply(first_targets, function(first) {
    history <- data[seq_len(first - 1L), , drop = FALSE]
    fc <- forecast_origin(history, data$month[first] - 1L, models)
    actual_row <- first + fc$horizon - 1L
    reference_row <- actual_row - 12L
    fc$actual <- data$turnover[actual_row]
    fc$event <- 100 * data$tenths[actual_row] < 102 * data$tenths[reference_row]
    fc$error <- fc$actual - fc$point
    fc
  }))
  rownames(ledger) <- NULL
  ledger
}

selection_scores <- function(ledger) {
  groups <- split(ledger, list(ledger$model, ledger$horizon), drop = TRUE)
  result <- do.call(rbind, lapply(groups, function(group) {
    data.frame(model = group$model[1], horizon = group$horizon[1], n = nrow(group),
               mae = mean(abs(group$error)), rmse = sqrt(mean(group$error^2)))
  }))
  rownames(result) <- NULL
  result
}

selection_diagnostic <- function(ledger) {
  one <- ledger[ledger$horizon == 1L, ]
  groups <- split(one, one$model)
  result <- do.call(rbind, lapply(groups, function(group) {
    e <- group$error[order(group$origin)]
    data.frame(model = group$model[1], n = length(e),
               lag1_acf = as.numeric(acf(e, lag.max = 1, plot = FALSE)$acf[2]))
  }))
  rownames(result) <- NULL
  result
}

choose_challenger <- function(scores) {
  one <- subset(scores, horizon == 1L & model %in% c("sarima", "calendar"))
  stopifnot(nrow(one) == 2L, !anyDuplicated(one$model))
  one$model[order(one$mae, one$rmse, one$model != "calendar")][1]
}
