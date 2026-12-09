# Plotting-helper tests. Skipped on CRAN (fit a small model).

test_that("plotting helpers return ggplot objects", {
  skip_on_cran()
  skip_if_no_map_data()
  mesh <- sdmTMB::make_mesh(sdmTMB::pcod, c("X", "Y"), cutoff = 25)
  m <- sdmTMB::sdmTMB(
    data = sdmTMB::pcod, formula = density ~ 0 + as.factor(year),
    time = "year", mesh = mesh, family = sdmTMB::tweedie(link = "log")
  )
  nd <- sdmTMB::replicate_df(sdmTMB::qcs_grid, "year", unique(sdmTMB::pcod$year))
  pred <- predict(m, newdata = nd, type = "response")

  expect_s3_class(plot_prediction_map(pred, crs = 32609), "ggplot")
  anom <- plot_prediction_map(pred, crs = 32609, type = "anomaly", transform = "sqrt")
  expect_s3_class(anom, "ggplot")
  expect_lt(abs(mean(anom$layers[[length(anom$layers)]]$data$value)), 1e-8)
  expect_s3_class(plot_random_field(pred, crs = 32609, field = "omega"), "ggplot")
  expect_s3_class(plot_random_field(pred, crs = 32609, field = "epsilon"), "ggplot")
  expect_s3_class(plot_fixed_effects(m), "ggplot")
  expect_s3_class(plot_variance_partitioning(m), "ggplot")
  expect_s3_class(plot_residual_qq(m), "ggplot")

  if (requireNamespace("inlabru", quietly = TRUE)) {
    expect_s3_class(
      plot_mesh(mesh, crs = 32609, data = sdmTMB::pcod, value = "density"),
      "ggplot"
    )
  }
})

test_that("plot_index handles a single index and a list", {
  idx <- data.frame(year = 2000:2010, est = seq(5, 9, length.out = 11))
  idx$lwr <- idx$est * 0.8
  idx$upr <- idx$est * 1.2
  expect_s3_class(plot_index(idx), "ggplot")
  expect_s3_class(plot_index(list(A = idx, B = idx)), "ggplot")
})

test_that("plot_random_field errors when the field is absent", {
  pred <- data.frame(X = 1:3, Y = 1:3, est = 1:3)
  expect_error(plot_random_field(pred, crs = 32609, field = "omega"))
})

test_that("bubble_map merges the size/colour legend without warnings", {
  # Regression test: mismatched guide types (binned fill/colour vs continuous
  # size) produced two separate, mismatched legends instead of one, and a
  # redundant mapped-but-guide-suppressed `shape` aesthetic broke the merge
  # even after fixing the guide types, plus triggered an "Ignoring unknown
  # labels: colour" warning.
  skip_on_cran()
  skip_if_not_installed("ggspatial")
  skip_if_no_map_data()
  data(sebastes)
  d <- subset(sebastes, year == max(sebastes$year))
  expect_no_warning(p <- bubble_map(d, response = "density", by_year = FALSE))
  expect_s3_class(p, "ggplot")
  expect_no_warning(
    p2 <- bubble_map(d, response = "density", by_year = FALSE, filled_circles = FALSE)
  )
  expect_s3_class(p2, "ggplot")
})

test_that("bubble_map legend ends at the last populated bin", {
  skip_on_cran()
  skip_if_not_installed("ggspatial")
  skip_if_no_map_data()
  x <- data.frame(lon = 4 + seq_len(7) / 10, lat = 60 + seq_len(7) / 10,
                  value = c(0, 1, 2, 4, 8, 12, 17))

  for (filled in c(TRUE, FALSE)) {
    for (max_value in c(17, 17.4)) {
      x$value[7L] <- max_value
      p <- bubble_map(x, filled_circles = filled)
      built <- ggplot2::ggplot_build(p)
      size <- built$plot$scales$get_scales("size")
      colour <- built$plot$scales$get_scales(if (filled) "fill" else "colour")
      expect_equal(size$get_limits(), c(0, ceiling(max_value)))
      expect_equal(colour$get_limits(), size$get_limits())
      expect_equal(max(size$get_breaks()), max(size$get_limits()))
      expect_equal(colour$get_breaks(), size$get_breaks())
      expect_true(all(is.finite(tail(built$data, 1L)[[1L]]$size)))
    }
  }

  zero <- ggplot2::ggplot_build(bubble_map(transform(x, value = 0)))
  expect_equal(zero$plot$scales$get_scales("size")$get_limits(), c(0, 1))
})
