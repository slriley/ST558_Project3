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

# Read in data and fit best model to entire data set

#* @apiTitle Random Forest Model API
#* @apiDescription The API allows the user to utilize a random forest model to predict cephalopod abundance.

#* Echo back the input
#* @param msg The message to echo
#* @get /echo
function(msg = "") {
    list(msg = paste0("The message is: '", msg, "'"))
}

#* Take in any predictors used in the random forest model. 
#* You should have default values for each that are the mean of that variable’s 
#* values (if numeric) or the most prevalent class (if categorical)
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
  userInput <- expand.grid(SEASON = season, fYEAR = year, S_LAT = latitude,
                           S_LON = longitude, DEPTH_IMAX = maxDepth, 
                           DEPTH_SSTA = seafloorDepth, TEMP_SSURF = seaSurfaceTemp)
  cephAbun <- predict(cephRanFor, new_data = userInput)
}

#* Plot a histogram
#* @serializer png
#* @get /plot
function() {
    rand <- rnorm(100)
    hist(rand)
}

#* Return the sum of two numbers
#* @param a The first number to add
#* @param b The second number to add
#* @post /sum
function(a, b) {
    as.numeric(a) + as.numeric(b)
}

# Programmatically alter your API
#* @plumber
function(pr) {
    pr %>%
        # Overwrite the default serializer to return unboxed JSON
        pr_set_serializer(serializer_unboxed_json())
}
