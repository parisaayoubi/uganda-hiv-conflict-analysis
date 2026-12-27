# Uganda HIV Burden and Conflict Exposure: A District-Level Analysis

## Overview

This project examines the relationship between conflict exposure and HIV burden across districts in Uganda by integrating district-level HIV estimates from the Uganda AIDS Commission with conflict event data from the Uppsala Conflict Data Program (UCDP) Georeferenced Event Dataset. Interest in this project emerged from a broader interest in how conflict, displacement, and institutional fragility shape population health. Discussions of HIV often focus on healthcare access, poverty, education, stigma, and behavioral risk factors, yet conflict receives less attention despite its potential to disrupt treatment systems, displace communities, alter patterns of mobility, and weaken public institutions that support health.

At the same time, the relationship between conflict and HIV is unlikely to be straightforward. Areas experiencing prolonged insecurity may exhibit elevated HIV burden, but they may also benefit from targeted humanitarian interventions, international assistance, or resilient local health systems. Understanding how these forces interact requires moving beyond national averages and examining variation at a more local level.

## Research Question

How is conflict exposure associated with HIV outcomes across districts in Uganda?

More specifically:

* Do districts experiencing greater conflict-related mortality exhibit higher HIV prevalence?
* Is HIV prevalence associated with the frequency of conflict events?
* Does antiretroviral therapy (ART) coverage vary across districts with differing levels of conflict exposure?
* Which districts experience both high HIV burden and high conflict burden?

## Main Findings

* Across all 136 districts, conflict fatalities and HIV prevalence were not clearly associated (Spearman’s rho = -0.15, p = 0.09).
* The national result hides two very different regions. Acholi and Karamoja, in the north, had the highest conflict fatality rates in the country, but HIV prevalence was 6.6% in Acholi and 1.4% in Karamoja.
* ART coverage was not clearly associated with conflict fatalities either (rho = 0.09, p = 0.29).

![Maps of conflict fatalities and HIV prevalence by district in Uganda](figures/conflict_and_hiv_maps.png)

## Data Sources

### HIV Data

District-level HIV estimates were manually transcribed from the Uganda AIDS Commission’s *2024 Uganda HIV and AIDS Factsheet*, which reports data ending December 2023. Variables include:

* HIV prevalence among adults ages 15 to 49
* People living with HIV (PLHIV)
* Annual new HIV infections
* ART coverage

### Conflict Data

Conflict data were obtained from the [UCDP Georeferenced Event Dataset (GED) Version 26.1](https://ucdp.uu.se/downloads/). This analysis covers events in Uganda from 1989 through 2023, the year of the HIV estimates.

### District Boundaries and Population

District boundaries and 2020 population figures were obtained from [UNHCR’s 2020 Uganda district shapefiles](https://data.unhcr.org/en/documents/details/83043). The boundaries were simplified to reduce file size. Some lakeside districts include parts of Lake Victoria.

## Methods

Uganda has divided many of its districts since the 1990s, so older conflict events are often recorded under districts that have since been split. Omoro, for example, was once part of Gulu. Rather than matching districts by name, I used the coordinates of each event to place it within current district boundaries.

This only works when the location is known precisely enough. Some events are recorded only as having occurred somewhere in a district, and UCDP assigns all of them to a single representative point. For the older Gulu District, that point falls in what is now Nwoya. I therefore excluded events known only to the district level or less precisely. This left 1,155 of 1,700 events and 10,732 of 17,150 fatalities.

The HIV estimates list ten cities separately from the districts around them. I combined each city with its district, weighting prevalence by an approximate adult population. Fatalities were calculated per 100,000 people using 2020 population figures, and associations were measured with Spearman correlations because a small number of districts had very high fatality rates. All data processing, analysis, and visualization were conducted in R.

## Findings

### Conflict and HIV Were Not Clearly Associated Nationally

Districts with higher conflict fatality rates did not have higher HIV prevalence, and the result was similar for conflict events (rho = -0.11, p = 0.19). Prior to conducting the analysis, one might reasonably expect conflict exposure to emerge as a major explanatory factor. Instead, 15 of the 20 districts with the highest HIV prevalence had no conflict fatalities in this analysis, including Kalangala and Kyotera near Lake Victoria.

![HIV prevalence and conflict fatality rate by district](figures/hiv_prevalence_vs_conflict_fatalities.png)

I repeated the analysis in several ways to see whether the result depended on my choices:

| Analysis | Spearman’s rho | p |
|---|---:|---:|
| Main analysis | -0.15 | 0.09 |
| Without Karamoja | -0.03 | 0.71 |
| Only events located within 25 km | -0.07 | 0.42 |
| Including events known only to the district | -0.15 | 0.07 |
| Only events since 1997 | -0.01 | 0.87 |

None of these showed a clear association.

### Two Conflict-Affected Regions, Two Different HIV Epidemics

| Region | Districts | Conflict deaths per 100,000 | HIV prevalence | ART coverage |
|---|---:|---:|---:|---:|
| Acholi | 8 | 312 | 6.6% | 86.4% |
| Karamoja | 9 | 95 | 1.4% | 77.5% |
| Rest of Uganda | 119 | 10 | 5.1% | 83.2% |

Acholi experienced prolonged violence associated with the Lord’s Resistance Army insurgency. It is home to about 4% of Uganda’s population but accounts for 52% of the conflict fatalities in this analysis, nearly all of them before 2007. Its HIV prevalence is above that of the rest of the country.

Karamoja borders Acholi to the east. Almost all of its conflict fatalities came from fighting between non-state groups, yet its HIV prevalence is the lowest of the three. Although both regions were heavily affected by violence, the nature of that violence and the conditions surrounding it were not the same. A single national correlation cannot capture this.

These data cannot show why HIV prevalence is higher in Acholi. [A study conducted in Gulu, Nwoya, and Amuru in 2011 and 2012](https://pmc.ncbi.nlm.nih.gov/articles/PMC5117608) found an HIV prevalence of 12.2% among participants, with infection associated with war trauma. However, [a systematic review of seven conflict-affected African countries](https://pubmed.ncbi.nlm.nih.gov/17604801/), including Uganda, found insufficient evidence that conflict increases HIV prevalence.

### ART Coverage Remained Relatively High

If conflict had left lasting damage to HIV treatment systems, one might expect districts with higher conflict burden to exhibit substantially poorer treatment coverage. Instead, Acholi had higher ART coverage than the rest of the country. This may reflect decades of investment in HIV treatment by governmental, community-based, and international partners, although these data cannot confirm it. The lowest coverage was in Amudat (48%), Bulambuli (55%), and Kween (56%), three neighboring districts in the east.

![ART coverage and conflict fatality rate by district](figures/art_coverage_vs_conflict_fatalities.png)

### Districts With Both High HIV and High Conflict Burden

Seven districts were in the top quarter for both HIV prevalence and conflict fatality rate: Pader, Gulu, Agago, and Omoro in Acholi; neighboring Lira; and Kabarole and Bunyangabu in the west.

### Conflict Hotspots

Conflict activity was concentrated in northern Uganda, particularly around Gulu and Kitgum, with a smaller concentration in the west near the border with the Democratic Republic of the Congo.

![Conflict hotspots in Uganda](figures/uganda_conflict_hotspots.png)

## What Changed From the First Version

The first version of this project reported weak positive relationships between HIV prevalence and conflict (r = 0.20 for fatalities and 0.23 for events). Those results do not hold up. I had matched districts by name, so only 53 of the 146 districts and cities in the HIV data were included. Omoro, Agago, and Lamwo, some of the areas most affected by the war, were missing. Several cities were also assigned the same fatalities as their surrounding districts, which counted those deaths twice. After correcting these problems, the positive relationship disappeared.

## Limitations

* This analysis is descriptive and cannot establish causal relationships. District-level patterns should not be used to draw conclusions about individuals.
* HIV prevalence was measured in 2023, while most of the violence occurred before 2007. People have moved, been displaced, and returned home in the years between.
* Prevalence also reflects survival. Where more people receive treatment and live longer, prevalence can be higher.
* Fatalities do not capture displacement, sexual violence, or the loss of health services, all of which may matter more for HIV than the number of deaths.
* More than a third of recorded fatalities could not be placed in a current district and were excluded.
* Fatality rates use 2020 population figures, although most deaths occurred years earlier.
* The HIV estimates are modeled and carry uncertainty that is not reflected here.
* Neighboring districts resemble one another, so the p-values likely overstate how much independent information the data contain.

## Conclusion

Nationally, districts with more conflict did not have more HIV. What I found instead were two neighboring regions with long histories of violence and very different HIV epidemics. Conflict may still matter for HIV, but how it matters likely depends on displacement, mobility, access to care, and what each region was like before the violence began. Future work could incorporate displacement data, refugee settlement locations, socioeconomic indicators, and spatial modeling approaches to better understand how conflict shapes HIV vulnerability at the local level.

## Reproducing the Analysis

Download this repository, set the main project folder as the working directory in R, and run both scripts. They require dplyr, ggplot2, sf, ggrepel, and patchwork.

## Repository Contents

### Scripts

* `uganda_hiv_conflict_analysis.R`
* `uganda_conflict_hiv_project.R`

### Figures

* `conflict_and_hiv_maps.png`
* `hiv_prevalence_vs_conflict_fatalities.png`
* `art_coverage_vs_conflict_fatalities.png`
* `uganda_conflict_hotspots.png`

### Data

* `uganda_hiv_estimates_2023.csv`
* `uganda_conflict_events.csv`
* `uganda_districts_2020.geojson`
* `uganda_district_analysis.csv`

## References

Malamba SS, Muyinda H, Spittal PM, et al. The Cango Lyec Project - Healing the Elephant: HIV related vulnerabilities of post-conflict affected populations aged 13–49 years living in three mid-Northern Uganda districts. *BMC Infectious Diseases*. 2016;16:690.

Spiegel PB, Bennedsen AR, Claass J, et al. Prevalence of HIV infection in conflict-affected and displaced people in seven sub-Saharan African countries: a systematic review. *The Lancet*. 2007;369(9580):2187–2195.

Sundberg R, Melander E. Introducing the UCDP Georeferenced Event Dataset. *Journal of Peace Research*. 2013;50(4):523–532.

## Author

**Parisa Ayoubi, MPH**

Research interests include HIV/AIDS, conflict and displacement, health inequities, global health, MENA populations, and spatial epidemiology.
