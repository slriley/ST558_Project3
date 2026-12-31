# Project Description
# This project will select a predictive model and make that model available as
# an API. The API will then be set up to run in a docker image.\
# 
# Author Information
# Author: Shannon Riley\
# Organization: NCSU ST 558\
# Date: Fall 2026 (Completed 12/__/2026)\

library(plumber)
library(tidymodels)
library(readxl)
library(tidyr)
library(dplyr)



# Read in and pre-process data --------------------------------------------

# Read in data:
cephs <- read_excel('../data/SEAMAP_Cephalopod.xls', sheet = 'MOCNESS')

# Remove the variables with the most NAs:
cephs <- cephs |> select(!c(NET_NO, VESSEL_SPD, VOL_DISP, TEMP_BOT))

# Remove variables with one unique value each
cephs <- cephs |> select(!c(GEAR_ICD, MESH_ICD))

# Convert categorical variables to factors
cephs <- cephs |> mutate(VESSEL = as.factor(VESSEL),
                         CRUISE_NO = factor(CRUISE_NO, 
                                            levels = c("072", "091", "094", 
                                                       "104", "111", "113", 
                                                       "298", "121", "123", 
                                                       "303", "135", "166")),
                         GEAR_LOC = as.factor(GEAR_LOC),
                         SEASON = factor(SEASON, 
                                         levels = c('WINTER', 'SPRING', 
                                                    'EARLY FALL'),
                                         labels = c('Winter', 'Spring', 
                                                    'Late Summer/Early Fall')),
                         fYEAR = factor(YEAR),
                         fMONTH = factor(MONTH)
)

# Check if it looks right
cephs

# Retain only selected columns from the dataset:
cephSel <- cephs |>
  select(SAMPLE_NO, CEPH_COUNT, VOL_FILT, fYEAR, SEASON, S_LAT, S_LON, 
         DEPTH_IMAX, DEPTH_SSTA, TEMP_SSURF)

# Remove any remaining observations that have NA values:
cephSel <- cephSel |> drop_na()

# Create new response variable, number of cephalopods per 1000 cubic meters 
# sampled:
cephSel <- cephSel |>
  mutate(ABUN = CEPH_COUNT/VOL_FILT*1000)

# Drop variables that won't be used in the recipe to make plumber section easier
cephSel <- cephSel |>
  select(!(c(SAMPLE_NO, CEPH_COUNT, VOL_FILT)))


# Fit best model to entire data set ---------------------------------------

# Create the recipe for the model:
cephRecipe <- 
  recipe(ABUN ~ ., data = cephSel)|>
  # update_role(SAMPLE_NO, new_role = "ID") |>
  # update_role(CEPH_COUNT, VOL_FILT, new_role = "initial") |>
  step_normalize(all_numeric_predictors()) |>
  step_dummy(fYEAR, SEASON)

# Define best model from testing in quarto document:
ranFor_bestModel <- 
  rand_forest(mtry = 9) |>
  set_engine("ranger", importance = "permutation") |>
  set_mode("regression")

# Create workflow:
ranFor_wkf <- 
  workflow() |>
  add_recipe(cephRecipe) |>
  add_model(ranFor_bestModel)

# Fit the best model:
ranFor_best <- 
  ranFor_wkf |>
  fit(cephSel)

# Check object:
ranFor_best

# Extract the finalized, fitted workflow that can be used for predicting on new 
# data from the ranFor_best object:
# final_ranFor <- extract_workflow(ranFor_best)
# final_ranFor


# API ---------------------------------------------------------------------

#* @apiTitle Random Forest Model API
#* @apiDescription The API allows the user to utilize a random forest model to 
#* predict cephalopod abundance.

#* Take in any predictors used in the random forest model. 
#* @param season A season: Winter, Spring, or Late Summer/Early Fall
#* @param year A year: 2007, 2009-2013, or 2016
#* @param latitude A latitude (decimal degrees) between 15.98433 and 29.98933
#* @param longitude A longitude (decimal degrees) between -96.50833 and -77.84467
#* @param maxDepth A maximum depth (meters) reached while the sample was being collected between 0 and 398.6
#* @param seafloorDepth A seafloor depth (meters) between 23 and 2862
#* @param seaSurfaceTemp A sea surface temperature (degrees C) between 18.95 and 30.65
#* @get /pred
function(season = "Late Summer/Early Fall",
         year = "2012",
         latitude = 26.18918,
         longitude = -87.61488,
         maxDepth = 56.41979,
         seafloorDepth = 524.1359,
         seaSurfaceTemp = 26.05291) {
  userInput <- expand.grid(SEASON = season, fYEAR = year, 
                           S_LAT = as.numeric(latitude),
                           S_LON = as.numeric(longitude), 
                           DEPTH_IMAX = as.numeric(maxDepth), 
                           DEPTH_SSTA = as.numeric(seafloorDepth), 
                           TEMP_SSURF = as.numeric(seaSurfaceTemp))
  cephAbun <- predict(ranFor_best, new_data = userInput)
}

# Three example function calls:
# 1) http://127.0.0.1:44748/pred?season=Winter&year=2009&latitude=20&longitude=-80&maxDepth=398&seafloorDepth=2862&seaSurfaceTemp=20
# 2) http://127.0.0.1:44748/pred?season=Spring&year=2016&latitude=23&longitude=-85&maxDepth=10&seafloorDepth=25&seaSurfaceTemp=30
# 3) http://127.0.0.1:44748/pred?season=Late%20Summer%2FEarly%20Fall&year=2007&latitude=28&longitude=-93&maxDepth=250&seafloorDepth=1000&seaSurfaceTemp=21


#* Output a message with name and URL for rendered github pages site
#* @serializer text
#* @get /info
function() {
  paste("Shannon Riley", "http://127.0.0.1:44748/pred?season=Late%20Summer%2FEarly%20Fall&year=2007&latitude=28&longitude=-93&maxDepth=250&seafloorDepth=1000&seaSurfaceTemp=21",
        sep = "\n")
}

