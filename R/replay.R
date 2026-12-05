# Stage 2 calibration. Each row is an origin, a target horizon and a finalist.
# We use the lower model based limit for operational replay. The empirical
# intervals below describe calibration and set the radii for the final block.
calibration_tables <- function(calibration, challenger) {
  stopifnot(length(challenger) == 1L, challenger %in% c("sarima", "calendar"))
  models <- c("seasonal_naive", challenger)
  columns <- c("model", "origin", "horizon", "target", "point", "lower90",
               "upper90", "threshold", "actual", "reference", "event", "error")
  if (!all(columns %in% names(calibration))) stop("Calibration forecast columns are missing.")
  x <- calibration[calibration$model %in% models, columns]
  x <- x[order(match(x$model, models), x$horizon, x$origin), ]
  rownames(x) <- NULL

  # Every finalist forecasts the same three targets from each of 34 month-ends.
  months <- seq(as.Date("2014-07-01"), as.Date("2017-06-01"), by = "month")
  expected_origins <- head(months, 34L) - 1L
  expected_targets <- unlist(lapply(1:3, function(h) months[seq_len(34L) + h - 1L]))
  stopifnot(identical(as.character(x$model), rep(models, each = 102L)),
            all(x$horizon == rep(1:3, each = 34L, times = 2L)),
            identical(as.Date(x$origin), rep(expected_origins, 6L)),
            identical(as.numeric(as.Date(x$target)), rep(unname(expected_targets), 2L)),
            is.logical(x$event), !anyNA(x$event))
  values <- c("point", "lower90", "upper90", "threshold", "actual", "reference", "error")
  stopifnot(all(vapply(x[values], function(v) all(is.finite(v)), logical(1))),
            all(x$lower90 <= x$point & x$point <= x$upper90),
            all(abs(x$error - (x$actual - x$point)) < 1e-8),
            all(abs(x$threshold - 1.02 * x$reference) < 1e-8),
            all(x$event == (100 * round(10 * x$actual) < 102 * round(10 * x$reference))))
  shared <- c("origin", "horizon", "target", "reference", "actual", "threshold", "event")
  stopifnot(isTRUE(all.equal(x[x$model == models[1], shared],
                             x[x$model == models[2], shared], check.attributes = FALSE)))

  groups <- split(x, list(x$model, x$horizon), drop = TRUE)
  radii <- do.call(rbind, lapply(groups, function(g) {
    n <- nrow(g)
    k <- ceiling(0.90 * (n + 1L))
    data.frame(model = g$model[1], horizon = g$horizon[1], n = n, rank = k,
               radius = sort(abs(g$error))[k])
  }))
  radii <- radii[order(match(radii$model, models), radii$horizon), ]
  rownames(radii) <- NULL
  group_key <- function(d) paste(d$model, d$horizon)
  q <- radii$radius[match(group_key(x), group_key(radii))]
  band_rows <- function(method, lower, upper) {
    data.frame(x, method = method, lower = lower, upper = upper,
               covered = lower <= x$actual & x$actual <= upper, width = upper - lower)
  }
  interval_rows <- rbind(band_rows("model_based", x$lower90, x$upper90),
                         band_rows("empirical", x$point - q, x$point + q))
  intervals <- split(interval_rows, list(interval_rows$model, interval_rows$horizon,
                                         interval_rows$method), drop = TRUE)
  interval_summary <- do.call(rbind, lapply(intervals, function(g) {
    data.frame(model = g$model[1], horizon = g$horizon[1], method = g$method[1],
               n = nrow(g), covered = sum(g$covered), coverage = mean(g$covered),
               mean_width = mean(g$width))
  }))
  interval_summary <- interval_summary[order(match(interval_summary$model, models),
                                             interval_summary$horizon,
                                             match(interval_summary$method, c("model_based", "empirical"))), ]
  rownames(interval_summary) <- NULL

  # Costs are planner-hour equivalents. We issue exactly one decision per
  # lead one target. Equality with the 102% cutoff meets the target.
  lead <- x[x$horizon == 1L, ]
  baseline <- lead[lead$model == "seasonal_naive", ]
  alternative <- lead[lead$model == challenger, ]
  model_label <- if (challenger == "sarima") "Seasonal ARIMA" else "Calendar regression"
  policy_rows_for <- function(id, label, g, flag, signal = NA_real_) {
    miss <- !flag & g$event
    false_alarm <- flag & !g$event
    data.frame(policy_id = id, policy = label, origin = g$origin,
               horizon = g$horizon, target = g$target, reference = g$reference,
               threshold = g$threshold, signal = signal, actual = g$actual,
               event = g$event, flag = flag, miss = miss, false_alarm = false_alarm,
               cost_r2 = 2L * miss + false_alarm, cost_r4 = 4L * miss + false_alarm,
               cost_r8 = 8L * miss + false_alarm)
  }
  policy_rows <- rbind(
    policy_rows_for("seasonal_naive_point", "Seasonal naive / point", baseline,
                    baseline$point < baseline$threshold, baseline$point),
    policy_rows_for("seasonal_naive_bound", "Seasonal naive / lower", baseline,
                    baseline$lower90 < baseline$threshold, baseline$lower90),
    policy_rows_for("challenger_point", paste(model_label, "/ point"), alternative,
                    alternative$point < alternative$threshold, alternative$point),
    policy_rows_for("challenger_bound", paste(model_label, "/ lower"), alternative,
                    alternative$lower90 < alternative$threshold, alternative$lower90),
    policy_rows_for("always", "Always flag", baseline, TRUE),
    policy_rows_for("never", "Never flag", baseline, FALSE)
  )
  rownames(policy_rows) <- NULL
  policy_summary <- do.call(rbind, lapply(unique(policy_rows$policy_id), function(id) {
    g <- policy_rows[policy_rows$policy_id == id, ]
    data.frame(policy_id = id, policy = g$policy[1], decisions = nrow(g),
               events = sum(g$event), flags = sum(g$flag), misses = sum(g$miss),
               false_alarms = sum(g$false_alarm), cost_r2 = sum(g$cost_r2),
               cost_r4 = sum(g$cost_r4), cost_r8 = sum(g$cost_r8))
  }))
  # Primary loss at r = 4, then fewer misses, then the registered simplicity order.
  priority <- c("always", "never", "seasonal_naive_point", "challenger_point",
                "seasonal_naive_bound", "challenger_bound")
  ranking <- order(policy_summary$cost_r4, policy_summary$misses,
                   match(policy_summary$policy_id, priority))
  choice <- policy_summary[ranking[1], , drop = FALSE]
  rownames(choice) <- NULL
  list(interval_rows = interval_rows, interval_summary = interval_summary,
       radii = radii, policy_rows = policy_rows, policy_summary = policy_summary,
       choice = choice)
}

write_calibration_tables <- function(tables, directory) {
  if (!dir.exists(directory)) dir.create(directory, recursive = TRUE)
  for (name in names(tables)) {
    path <- file.path(directory, paste0("calibration_", name, ".csv"))
    write.csv(tables[[name]], path, row.names = FALSE, na = "")
  }
  invisible(directory)
}
