# Stand-in for the Open-Meteo forecast API (https://api.open-meteo.com/v1/forecast), so the humidity feed of
# Sleigh Board (F3) comes from outside IRIS with no internet and no API key. Static files only, no code:
# GET /v1/forecast?... returns html/v1/forecast, an Open-Meteo-shaped response recorded for the CrunchCo
# warehouse around the reference date 2026-12-11 (the same readings as data/humidity_fixture.csv).
FROM nginx:1.27-alpine
COPY default.conf /etc/nginx/conf.d/default.conf
COPY html/ /usr/share/nginx/html/
