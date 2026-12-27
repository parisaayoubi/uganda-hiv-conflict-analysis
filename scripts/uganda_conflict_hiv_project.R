# ==========================================================
# Uganda Conflict Hotspots Analysis
# UCDP Georeferenced Event Dataset (GED)
#
# Author: Parisa Ayoubi, MPH
#
# Purpose:
# To identify and visualize geographic patterns
# of conflict activity across Uganda using
# georeferenced conflict events from the UCDP GED.
#
# Data Sources:
# Uppsala Conflict Data Program (UCDP)
# Georeferenced Event Dataset (GED) Version 26.1
#
# UNHCR
# Uganda Districts Shapefiles 2020
#
# Output:
# - Uganda conflict hotspot map
#
# Run from the main project folder.
# ==========================================================

# load packages
library(dplyr)
library(ggplot2)
library(sf)
library(ggrepel)

# district polygons are simplified, so treat coordinates as flat
sf_use_s2(FALSE)

# import data
uganda <- read.csv("data/uganda_conflict_events.csv")

districts <- st_read(
  "data/uganda_districts_2020.geojson",
  quiet = TRUE
)

# basic checks
cat("Number of Uganda events:", nrow(uganda), "\n")
range(uganda$year)

# events and fatalities by year
uganda %>%
  group_by(year) %>%
  summarize(
    events = n(),
    fatalities = sum(best)
  ) %>%
  print(n = Inf)

# how precise are the locations?
# 1 = exact, 2 = within 25 km, 3 = county or similar,
# 4 = district only, 5 and 6 = vaguer than a district
uganda %>%
  group_by(where_prec) %>%
  summarize(
    events = n(),
    fatalities = sum(best)
  ) %>%
  print()

# keep events placed more precisely than the district.
# the rest are recorded at a single stand-in point, which
# creates false hotspots
uganda_clean <- uganda %>%
  filter(
    year <= 2023,
    where_prec <= 3
  )

cat("Events mapped:", nrow(uganda_clean), "\n")

# country outline
uganda_boundary <- districts %>%
  st_union() %>%
  st_sf()

# major cities
cities <- data.frame(
  city = c(
    "Arua", "Gulu", "Kitgum", "Lira", "Soroti", "Moroto",
    "Mbale", "Kampala", "Masaka", "Fort Portal", "Kasese", "Mbarara"
  ),
  longitude = c(
    30.91, 32.30, 32.89, 32.90, 33.61, 34.67,
    34.18, 32.58, 31.72, 30.27, 30.10, 30.65
  ),
  latitude = c(
    3.02, 2.77, 3.28, 2.25, 1.71, 2.53,
    1.08, 0.35, -0.33, 0.66, 0.18, -0.61
  )
)

# conflict hotspots map
uganda_hotspots <- ggplot() +
  
  geom_sf(
    data = uganda_boundary,
    fill = "white",
    color = "black",
    linewidth = 0.4
  ) +
  
  stat_density_2d(
    data = uganda_clean,
    aes(
      x = longitude,
      y = latitude,
      fill = after_stat(level)
    ),
    geom = "polygon",
    contour_var = "ndensity",
    alpha = 0.75
  ) +
  
  scale_fill_gradient(
    low = "#f8ede3",
    high = "#9d3d2d",
    name = "Conflict Density",
    breaks = c(0.2, 0.8),
    labels = c("Lower", "Higher")
  ) +
  
  geom_point(
    data = cities,
    aes(
      x = longitude,
      y = latitude
    ),
    color = "black",
    size = 2
  ) +
  
  geom_text_repel(
    data = cities,
    aes(
      x = longitude,
      y = latitude,
      label = city
    ),
    size = 3,
    box.padding = 0.5,
    point.padding = 0.5,
    max.overlaps = Inf,
    segment.color = "grey50",
    seed = 1
  ) +
  
  labs(
    title = "Conflict Hotspots in Uganda",
    subtitle = "Spatial distribution of conflict events, 1989–2023",
    caption = "Source: UCDP Georeferenced Event Dataset (GED) Version 26.1"
  ) +
  
  theme_void() +
  
  theme(
    legend.position = "right",
    plot.title = element_text(face = "bold", size = 16),
    plot.subtitle = element_text(size = 11),
    plot.background = element_rect(fill = "white", color = NA),
    plot.margin = margin(12, 12, 12, 12)
  )

uganda_hotspots

# save it!
ggsave(
  "figures/uganda_conflict_hotspots.png",
  plot = uganda_hotspots,
  width = 10,
  height = 8,
  dpi = 300
)
