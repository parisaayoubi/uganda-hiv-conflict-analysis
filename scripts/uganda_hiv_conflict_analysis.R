# ==========================================================
# Uganda HIV Burden and Conflict Exposure Analysis
# UCDP GED + Uganda AIDS Commission HIV Estimates (2023)
#
# Author: Parisa Ayoubi, MPH
#
# Purpose:
# To examine the relationship between HIV burden
# and conflict exposure across Ugandan districts
# by integrating district-level HIV estimates with
# conflict event and fatality data from the UCDP
# Georeferenced Event Dataset.
#
# Research Questions:
# - Is HIV prevalence associated with conflict
#   fatalities?
# - Is HIV prevalence associated with conflict
#   event frequency?
# - Does ART coverage vary across districts with
#   differing levels of conflict exposure?
#
# Data Sources:
# Uganda AIDS Commission
# 2024 Uganda HIV and AIDS Factsheet
#
# Uppsala Conflict Data Program (UCDP)
# Georeferenced Event Dataset (GED) Version 26.1
#
# UNHCR
# Uganda Districts Shapefiles 2020
#
# Outputs:
# - Conflict fatality and HIV prevalence maps
# - HIV prevalence vs conflict fatalities
# - ART coverage vs conflict fatalities
# - Merged district-level analysis dataset
#
# Run from the main project folder.
# ==========================================================

# load packages
library(dplyr)
library(ggplot2)
library(sf)
library(ggrepel)
library(patchwork)

# district polygons are simplified, so treat coordinates as flat
sf_use_s2(FALSE)

# plot colors
region_colors <- c(
  "Acholi" = "#9d3d2d",
  "Karamoja" = "#2f5d73",
  "Rest of Uganda" = "grey65"
)

# regions
acholi <- c(
  "Agago", "Amuru", "Gulu", "Kitgum",
  "Lamwo", "Nwoya", "Omoro", "Pader"
)

karamoja <- c(
  "Abim", "Amudat", "Kaabong", "Karenga", "Kotido",
  "Moroto", "Nabilatuk", "Nakapiripirit", "Napak"
)

# ----------------------------------------------------------
# HIV data
# ----------------------------------------------------------

hiv <- read.csv("data/uganda_hiv_estimates_2023.csv")

# the estimates list ten cities separately from their districts,
# but the boundary file does not, so combine each city with its
# district. prevalence is weighted by adult population, which is
# approximated as people living with HIV divided by prevalence
hiv_district <- hiv %>%
  mutate(
    district = gsub(" City", "", district),
    district = ifelse(district == "Fort Portal", "Kabarole", district),
    adults = plhiv / (hiv_prev / 100),
    on_art = plhiv * art_coverage / 100
  ) %>%
  group_by(district) %>%
  summarize(
    total_plhiv = sum(plhiv),
    total_adults = sum(adults),
    total_on_art = sum(on_art)
  ) %>%
  # round so that districts with equal prevalence stay tied
  mutate(
    hiv_prev = round(100 * total_plhiv / total_adults, 4),
    art_coverage = round(100 * total_on_art / total_plhiv, 4)
  )

# ----------------------------------------------------------
# conflict data
# ----------------------------------------------------------

districts <- st_read(
  "data/uganda_districts_2020.geojson",
  quiet = TRUE
)

conflict <- read.csv("data/uganda_conflict_events.csv") %>%
  filter(year <= 2023) %>%
  st_as_sf(
    coords = c("longitude", "latitude"),
    crs = st_crs(districts)
  ) %>%
  st_join(districts["district"])

# add up events and fatalities by district.
# where_prec 4 and above means the location is only known to the
# (often older, larger) district or vaguer, so those events cannot
# be placed in a current district and are left out by default
count_conflict <- function(events, max_prec = 3, first_year = 1989) {
  events %>%
    st_drop_geometry() %>%
    filter(
      where_prec <= max_prec,
      year >= first_year
    ) %>%
    group_by(district) %>%
    summarize(
      conflict_events = n(),
      fatalities = sum(best)
    )
}

# ----------------------------------------------------------
# merge
# ----------------------------------------------------------

# districts with no recorded events are true zeros, not missing
merge_district <- function(conflict_counts) {
  districts %>%
    left_join(hiv_district, by = "district") %>%
    left_join(conflict_counts, by = "district") %>%
    mutate(
      conflict_events = coalesce(conflict_events, 0L),
      fatalities = coalesce(as.numeric(fatalities), 0),
      fatality_rate = 100000 * fatalities / population_2020,
      event_rate = 100000 * conflict_events / population_2020,
      region = case_when(
        district %in% acholi ~ "Acholi",
        district %in% karamoja ~ "Karamoja",
        TRUE ~ "Rest of Uganda"
      )
    )
}

uganda_analysis <- merge_district(count_conflict(conflict))

# merge diagnostics
stopifnot(
  nrow(uganda_analysis) == 136,
  !anyNA(uganda_analysis$hiv_prev)
)

cat("Districts:", nrow(uganda_analysis), "\n")
cat("Events:", sum(uganda_analysis$conflict_events), "\n")
cat("Fatalities:", sum(uganda_analysis$fatalities), "\n")
cat("Districts with no fatalities:", sum(uganda_analysis$fatalities == 0), "\n")

# ----------------------------------------------------------
# correlations
# ----------------------------------------------------------

# spearman, because a few districts have very high fatality rates
spearman <- function(data, x, y) {
  test <- cor.test(
    data[[x]],
    data[[y]],
    method = "spearman",
    exact = FALSE
  )
  cat(
    x, "and", y,
    ": rho =", round(test$estimate, 2),
    ", p =", round(test$p.value, 2),
    ", n =", nrow(data), "\n"
  )
}

spearman(uganda_analysis, "fatality_rate", "hiv_prev")
spearman(uganda_analysis, "event_rate", "hiv_prev")
spearman(uganda_analysis, "fatality_rate", "art_coverage")

# does the HIV result depend on my choices?
cat("\nWithout Karamoja\n")
spearman(
  filter(uganda_analysis, region != "Karamoja"),
  "fatality_rate", "hiv_prev"
)

cat("\nOnly events located within 25 km\n")
spearman(
  merge_district(count_conflict(conflict, max_prec = 2)),
  "fatality_rate", "hiv_prev"
)

cat("\nIncluding events known only to the district\n")
spearman(
  merge_district(count_conflict(conflict, max_prec = 4)),
  "fatality_rate", "hiv_prev"
)

cat("\nOnly events since 1997\n")
spearman(
  merge_district(count_conflict(conflict, first_year = 1997)),
  "fatality_rate", "hiv_prev"
)

# ----------------------------------------------------------
# regional comparison
# ----------------------------------------------------------

uganda_analysis %>%
  st_drop_geometry() %>%
  group_by(region) %>%
  summarize(
    districts = n(),
    deaths = sum(fatalities),
    deaths_per_100k = 100000 * sum(fatalities) / sum(population_2020),
    prevalence = 100 * sum(total_plhiv) / sum(total_adults),
    art = 100 * sum(total_on_art) / sum(total_plhiv)
  ) %>%
  as.data.frame() %>%
  print(digits = 3)

# timing and type of violence in the two regions
# (1 = state, 2 = between non-state groups, 3 = against civilians)
conflict %>%
  st_drop_geometry() %>%
  filter(
    where_prec <= 3,
    district %in% c(acholi, karamoja)
  ) %>%
  mutate(region = ifelse(district %in% acholi, "Acholi", "Karamoja")) %>%
  group_by(region) %>%
  summarize(
    deaths = sum(best),
    share_by_2006 = sum(best[year <= 2006]) / sum(best),
    share_non_state = sum(best[type_of_violence == 2]) / sum(best)
  ) %>%
  as.data.frame() %>%
  print(digits = 3)

# high HIV + high conflict districts (top quarter of both)
uganda_analysis %>%
  st_drop_geometry() %>%
  filter(
    hiv_prev >= quantile(hiv_prev, 0.75),
    fatality_rate >= quantile(fatality_rate, 0.75)
  ) %>%
  arrange(desc(fatality_rate)) %>%
  select(district, fatality_rate, hiv_prev, art_coverage) %>%
  print(digits = 3)

# ----------------------------------------------------------
# FIGURE 1: maps
# ----------------------------------------------------------

uganda_analysis <- uganda_analysis %>%
  mutate(
    fatality_group = cut(
      fatality_rate,
      breaks = c(-Inf, 0, 10, 50, 100, 250, Inf),
      labels = c("None", "Under 10", "10 to 50", "50 to 100", "100 to 250", "Over 250")
    ),
    hiv_group = cut(
      hiv_prev,
      breaks = c(-Inf, 2, 4, 6, 8, 10, Inf),
      labels = c("Under 2%", "2 to 4%", "4 to 6%", "6 to 8%", "8 to 10%", "Over 10%")
    )
  )

# outlines and labels for the two regions
region_outline <- uganda_analysis %>%
  filter(region != "Rest of Uganda") %>%
  group_by(region) %>%
  summarize()

region_labels <- data.frame(
  region = c("Acholi", "Karamoja"),
  longitude = c(32.35, 34.55),
  latitude = c(4.02, 4.42)
)

map_theme <- theme_void() +
  theme(
    legend.position = "bottom",
    legend.title.position = "top",
    plot.title = element_text(face = "bold", size = 13, hjust = 0.5)
  )

draw_map <- function(group, title, legend, colors) {
  ggplot(uganda_analysis) +
    geom_sf(
      aes(fill = .data[[group]]),
      color = "white",
      linewidth = 0.15
    ) +
    geom_sf(
      data = region_outline,
      fill = NA,
      color = "black",
      linewidth = 0.6
    ) +
    geom_text(
      data = region_labels,
      aes(x = longitude, y = latitude, label = region),
      fontface = "bold",
      size = 3.5
    ) +
    scale_fill_manual(
      values = colors,
      name = legend,
      drop = FALSE,
      guide = guide_legend(nrow = 2)
    ) +
    labs(title = title) +
    map_theme
}

map_conflict <- draw_map(
  "fatality_group",
  "Conflict Fatalities, 1989–2023",
  "Deaths per 100,000 people",
  c("grey93", "#f3dccb", "#e5b195", "#d08465", "#b55a43", "#7d2a1e")
)

map_hiv <- draw_map(
  "hiv_group",
  "HIV Prevalence, 2023",
  "Adults ages 15 to 49",
  c("#eaf0f2", "#c9dae1", "#9fbecb", "#6f9cae", "#43748a", "#1f4557")
)

conflict_hiv_maps <- map_conflict + map_hiv +
  plot_annotation(
    title = "Conflict and HIV Across Uganda’s Districts",
    caption = "Sources: UCDP GED Version 26.1; Uganda AIDS Commission; UNHCR",
    theme = theme(
      plot.title = element_text(face = "bold", size = 16, hjust = 0.5),
      plot.background = element_rect(fill = "white", color = NA)
    )
  )

conflict_hiv_maps

# ----------------------------------------------------------
# FIGURES 2 and 3: scatterplots
# ----------------------------------------------------------

draw_scatter <- function(outcome, labels, title, subtitle, y_title) {
  ggplot(
    uganda_analysis,
    aes(
      x = fatality_rate,
      y = .data[[outcome]],
      color = region
    )
  ) +
    geom_point(
      size = 3,
      alpha = 0.75
    ) +
    geom_text_repel(
      data = filter(uganda_analysis, district %in% labels),
      aes(label = district),
      size = 3.3,
      color = "black",
      min.segment.length = 0.2,
      max.overlaps = Inf,
      seed = 1
    ) +
    scale_x_continuous(
      transform = "pseudo_log",
      breaks = c(0, 1, 10, 100, 700)
    ) +
    scale_color_manual(
      values = region_colors,
      name = NULL
    ) +
    labs(
      title = title,
      subtitle = subtitle,
      x = "Conflict fatalities per 100,000 people, 1989–2023 (log scale)",
      y = y_title,
      caption = "Sources: UCDP GED Version 26.1; Uganda AIDS Commission; UNHCR"
    ) +
    theme_minimal() +
    theme(
      legend.position = "top",
      plot.title = element_text(face = "bold", size = 16),
      plot.subtitle = element_text(size = 11),
      plot.background = element_rect(fill = "white", color = NA),
      panel.grid.minor = element_blank()
    )
}

plot_hiv_fatalities <- draw_scatter(
  "hiv_prev",
  c("Gulu", "Lamwo", "Amuru", "Pader", "Lira", "Kabarole", "Kalangala",
    "Kyotera", "Kaabong", "Napak", "Kasese", "Bundibugyo"),
  "HIV Prevalence vs Conflict Fatalities",
  "Each point is one of Uganda’s 136 districts",
  "HIV prevalence, ages 15 to 49 (%)"
)

plot_hiv_fatalities

plot_art_fatalities <- draw_scatter(
  "art_coverage",
  c("Gulu", "Lamwo", "Amuru", "Kitgum", "Kaabong", "Napak",
    "Amudat", "Bulambuli", "Kween"),
  "ART Coverage vs Conflict Fatalities",
  "Each point is one of Uganda’s 136 districts",
  "ART coverage (%)"
)

plot_art_fatalities

# ----------------------------------------------------------
# save everything
# ----------------------------------------------------------

uganda_analysis %>%
  st_drop_geometry() %>%
  select(
    district, region, population_2020, conflict_events, fatalities,
    fatality_rate, event_rate, hiv_prev, art_coverage
  ) %>%
  write.csv(
    "data/uganda_district_analysis.csv",
    row.names = FALSE
  )

ggsave(
  "figures/conflict_and_hiv_maps.png",
  plot = conflict_hiv_maps,
  width = 11,
  height = 7.5,
  dpi = 300
)

ggsave(
  "figures/hiv_prevalence_vs_conflict_fatalities.png",
  plot = plot_hiv_fatalities,
  width = 10,
  height = 7,
  dpi = 300
)

ggsave(
  "figures/art_coverage_vs_conflict_fatalities.png",
  plot = plot_art_fatalities,
  width = 10,
  height = 7,
  dpi = 300
)
