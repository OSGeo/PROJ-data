#!/bin/bash -e 

# Usage:
# PROJ_DATA_DIR=/path/to/PROJ-data ./build_lv14_2020.sh

PROJ_DATA_DIR="${PROJ_DATA_DIR:=`realpath ..`}"
echo PROJ_DATA_DIR=$PROJ_DATA_DIR

# Setup build directory
mkdir -p build

orig=CY_Geoid.xyz
# this file was provided by DLS. The content is the same as the XLS from the webpage
# but coverting a complete rectangle in EPSG:6312.

temp=CY_Geoid.tif
output=cy_dls_CY_Geoid.tif

# about 500 m, the grid separation in the projected grid.
RES_LAT=0.0045
RES_LONG=0.0055
NO_DATA_VALUE="-32768"

gdalwarp -r bilinear -dstnodata ${NO_DATA_VALUE} -tr ${RES_LONG} ${RES_LAT} -s_srs EPSG:6312 -t_srs EPSG:6311 $orig build/$temp

docker run --user $(id -u):$(id -g) --workdir $PWD \
            --rm -v /home:/home ghcr.io/osgeo/gdal:alpine-normal-latest \
            sh -c " \
            # Call vertoffset_grid_to_gtiff-script 
            python3 ${PROJ_DATA_DIR}/grid_tools/vertoffset_grid_to_gtiff.py \
            --type GEOGRAPHIC_TO_VERTICAL \
            --parameter-name geoid_undulation \
            --source-crs \"EPSG:6311\" \
            --target-crs \"EPSG:7700\" \
            --description \"CGRS93 (EPSG:6311) to Famagusta 1960 height (EPSG:7446). Converted from $orig\" \
            --area-of-use \"Cyprus - onshore\" \
            --copyright \"Derived from work by Department of Lands and Surveys, Cyprus. CC-BY-4.0 https://creativecommons.org/licenses/by/4.0/\" \
            ./build/$temp ./$output && \
            # Run check_gtiff_grid-script
            python3 ${PROJ_DATA_DIR}/grid_tools/check_gtiff_grid.py ./$output \ 
            # Show info
            gdalinfo ./$output "

# Remove build directory
rm -rf build
