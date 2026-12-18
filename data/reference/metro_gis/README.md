# Metro Water Recovery sewer infrastructure (study area)

Source: Metro Water Recovery public GIS, web app "Metro Members"
(https://gis.metrowaterrecovery.com/portal/apps/webappviewer/index.html?id=e4e412ef62294f34b63680e4b2b49eda),
web map item 7852c972536a4d6581236613030333b4, map service
https://gis.metrowaterrecovery.com/hosting/rest/services/MetroMemebers/MapServer (spelling as published).
Accessed 18 Dec 2026 (public, no login) at the owner's request, for steps 117, 118 and 120.

Query: layers 0 "Sewer Device" (points) and 1 "Sewer Line" (polylines), features intersecting the envelope
lon -105.0193 to -104.8779, lat 39.76636 to 39.84693 (WGS84; every CCND site, Birch St and every modelled source, plus
~2 km), outFields=*, outSR=4326, f=geojson. Layer 2 "Metro Members" (service-area polygons) was not fetched.

    curl -G ".../MapServer/<0|1>/query" --data-urlencode 'geometry={"xmin":-105.0193,"ymin":39.76636,"xmax":-104.8779,"ymax":39.84693,"spatialReference":{"wkid":4326}}' \
      --data-urlencode geometryType=esriGeometryEnvelope --data-urlencode inSR=4326 --data-urlencode spatialRel=esriSpatialRelIntersects \
      --data-urlencode 'outFields=*' --data-urlencode outSR=4326 --data-urlencode f=geojson

Files (coded values decoded from the layers' subtype/field domains into *_name properties; codes kept):
- metro_sewer_devices.geojson: 871 points: 586 manholes, 79 stop logs, 54 siphon points of inflection, 34 metering
  facilities, 23 force-main points of inflection, 34 diversion structures, 19 weir structures, 1 lift station, others.
  No vent or odour-control layer is published.
- metro_sewer_lines.geojson: 946 segments (attributes only: the service returns no geometry for this layer, as
  GeoJSON or Esri JSON, with or without maxAllowableOffset/quantization, rechecked 18 Dec 2026; step 122 traces the
  Platte River interceptor through its devices instead): 718 interceptor gravity mains, 109 siphon mains, 100 weirs, 19 force mains.
These are Metro's interceptors only; local collector sewers owned by Denver, Commerce City etc. are not in this service.
