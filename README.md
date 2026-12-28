<a href="https://evstationdata.com/"><img src="docs/logo.png" width="72" alt="EVStationData"></a>

# EV charging station API examples

Working code to find public EV charging stations in Europe, North America and beyond, near a point or inside a map, with their plugs, power, prices and live availability where operators publish them. A web map, an iOS app, a Python search and a local database, all on the [EVStationData API](https://evstationdata.com/).

![Web map of rapid CCS2 charging stations in London](docs/web-map.jpg)

**Free plan** · 500 requests a month, 1 per second, 10 stations per request. Commercial use included, no card. [Get a key](https://evstationdata.com/account) with an email address. [Paid plans](https://evstationdata.com/#pricing) raise the limits.

We make the API and these examples.

## Try it

This call needs no key. It tells when the stations and their live status were last updated:

```sh
curl https://evstationdata.com/v1/status
```

With a key, ask for the rapid CCS2 chargers of a part of London:

```sh
export EVSTATIONDATA_KEY=your_key
curl "https://evstationdata.com/v1/stations?bbox=-0.30,51.40,0.02,51.60&plug=ccs2&min_kw=150&limit=1" \
  -H "Authorization: Bearer $EVSTATIONDATA_KEY"
```

```json
{
  "stations": [
    {
      "id": "gb_MFL_16",
      "name": "MFG London Stratford",
      "operator": "MFG EV Power",
      "address": "The Grove, E15 1HP London",
      "country": "GB",
      "lat": 51.543921,
      "lon": 0.006422,
      "distance_km": null,
      "hours": "24/7",
      "currency": "GBP",
      "tax_included": true,
      "extra_fees": false,
      "plugs": [{ "type": "ccs2", "kw": 400, "price": 0.79, "available": 2, "total": 8 }],
      "status_at": "2026-12-23T18:18:00Z",
      "source": "other"
    }
  ],
  "more": true
}
```

No key yet? [openapi.json](openapi.json) holds this answer and one for San Francisco, to build your screens against.

## Examples

```sh
git clone https://github.com/evstationdata/ev-charging-api-examples.git
cd ev-charging-api-examples
```

| Example                                                      | What it does                                                         | Run it                                                                                                       |
| ------------------------------------------------------------ | -------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------ |
| [ev-charging-map.mjs](ev-charging-map.mjs)                   | Leaflet map in the browser, with a small Node.js server for the key  | `node ev-charging-map.mjs` with Node.js 22 or later, then open http://127.0.0.1:3000                         |
| [ios/](ios/)                                                 | SwiftUI and MapKit app that searches the area on screen              | Start the map server above, then run `ios/ChargerMap.xcodeproj` in the iOS Simulator, with Xcode 16 or later |
| [nearby-ev-chargers.py](nearby-ev-chargers.py)               | The five nearest stations with a NACS or CCS1 plug of 150 kW or more | `python3 nearby-ev-chargers.py`                                                                              |
| [ev-charging-data-download.py](ev-charging-data-download.py) | Every station in SQLite, then only the changes of each day           | `python3 ev-charging-data-download.py`, Pro or Business key                                                  |

They have no dependency to install. All of them read the key from `EVSTATIONDATA_KEY`, except the iOS app: it asks the map server, because anyone can read a key shipped inside an app. The server only answers your own computer. For a real iPhone, put it online first: replace that check with a limit on the searches of each visitor, and change the address in `Stations.swift`.

<img src="docs/ios-app.jpg" width="300" alt="iOS app with charging stations on a map of London and the plugs of the selected one">

The web map, the Python search and the download each have a [step-by-step guide](https://evstationdata.com/guides).

## Before you ship

- **`null` means unknown.** An `available` of `0` means that no plug is reported free. A `null` means that nobody says. The filter `available=true` keeps only the stations with a plug reported free, so it hides those without a live status too.
- **Live status depends on the country.** It is common in parts of Europe and still rare in the United States. Compare [coverage by country](https://evstationdata.com/coverage) before you promise it.
- **Coordinates come in two orders.** `near` takes latitude first. `bbox` takes west, south, east, north, as Leaflet, MapLibre and Mapbox give them.
- **Show the `source`** of the stations you display, unless it is `other`. Their licence asks for it. See [credits](https://evstationdata.com/docs#credits).
- **Look at `more`.** When it is true, ask for `page=2` or let people zoom in.

The [documentation](https://evstationdata.com/docs) lists every filter, limit and error.

## With a coding agent

Install the [skill](skills/ev-charging-stations/SKILL.md), which teaches Claude Code, Codex, Cursor and others to call the API and read its answers:

```sh
npx skills add evstationdata/ev-charging-api-examples
```

## License

The code is under the [MIT license](LICENSE). The station data isn't: each station names the credit that its own licence asks for.
