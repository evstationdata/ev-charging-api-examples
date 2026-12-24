"""Set EVSTATIONDATA_KEY and run python3 nearby-ev-chargers.py."""

import json
import os
from urllib.parse import urlencode
from urllib.request import Request, urlopen

connectors = ("nacs", "ccs1")
minimum_kw = 150
query = urlencode({
    "near": "37.7749,-122.4194",
    "radius": 10,
    "plug": ",".join(connectors),
    "min_kw": minimum_kw,
    "limit": 5,
})
request = Request(
    "https://evstationdata.com/v1/stations?" + query,
    headers={"Authorization": "Bearer " + os.environ["EVSTATIONDATA_KEY"]},
)
with urlopen(request, timeout=20) as response:
    result = json.load(response)

for station in result["stations"]:
    label = station["name"] or station["address"] or station["id"]
    print(f'{station["distance_km"]} km · {label}')
    for plug in station["plugs"]:
        if plug["type"] not in connectors or (plug["kw"] or 0) < minimum_kw:
            continue
        count = plug["available"]
        status = "status unknown" if count is None else f"{count} available"
        print(f'  {plug["type"].upper()} · {plug["kw"]} kW · {status}')
    if station["source"] != "other":
        print("  Source:", station["source"])

if not result["stations"]:
    print("No matching stations. Try a wider radius or a lower power.")
if result["more"]:
    print("More stations match. Add page=2 to the same query for the next five.")
