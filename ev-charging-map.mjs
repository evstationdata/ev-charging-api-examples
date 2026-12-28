// Set EVSTATIONDATA_KEY and run node ev-charging-map.mjs.
import { createServer } from "node:http";

const key = process.env.EVSTATIONDATA_KEY;
if (!key) throw new Error("Set EVSTATIONDATA_KEY before starting the server.");

async function stations(bbox) {
	const url = new URL("https://evstationdata.com/v1/stations");
	url.search = new URLSearchParams({ bbox, plug: "ccs2", min_kw: "150", limit: "10" });
	return fetch(url, { headers: { Authorization: `Bearer ${key}` } });
}

const page = String.raw`<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>CCS2 charging stations · 150 kW and up</title>
<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/leaflet@1.9.4/dist/leaflet.css">
<style>
  body { margin: 0; font: 16px system-ui; color: #141d2a; }
  header { display: flex; flex-wrap: wrap; align-items: center; gap: 12px; padding: 14px; }
  button { font: inherit; background: #0054a6; color: white; border: 0; padding: 9px 14px; cursor: pointer; }
  button:disabled { opacity: 0.6; }
  #map { height: 75vh; }
  .leaflet-popup-content { white-space: pre-line; }
</style>
<header>
  <strong>CCS2 · 150 kW and up</strong>
  <button id="search">Search this area</button>
  <output id="status"></output>
</header>
<div id="map"></div>
<script src="https://cdn.jsdelivr.net/npm/leaflet@1.9.4/dist/leaflet.js"></script>
<script>
const london = L.latLngBounds([51.40, -0.30], [51.60, 0.02]);
const map = L.map("map").fitBounds(london);
L.tileLayer("https://tile.openstreetmap.org/{z}/{x}/{y}.png", {
  maxZoom: 19,
  attribution: '<a href="https://www.openstreetmap.org/copyright">© OpenStreetMap contributors</a>'
}).addTo(map);
const markers = L.layerGroup().addTo(map);
const button = document.querySelector("#search");
const message = document.querySelector("#status");

function show(station) {
  const label = station.name || station.address || station.id;
  const lines = [label];
  for (const plug of station.plugs) {
    if (plug.type !== "ccs2" || plug.kw < 150) continue;
    const status = plug.available === null ? "status unknown" : plug.available + " available";
    lines.push(plug.kw + " kW · " + status);
  }
  if (station.source !== "other") lines.push("Source: " + station.source);
  const popup = document.createElement("div");
  popup.textContent = lines.join("\n");
  L.marker([station.lat, station.lon], { alt: label }).bindPopup(popup).addTo(markers);
}

async function search(bounds) {
  button.disabled = true;
  message.textContent = "Looking for stations…";
  markers.clearLayers();
  try {
    const response = await fetch("/stations?bbox=" + bounds.toBBoxString());
    const data = await response.json();
    if (!response.ok) throw new Error(data.error);
    data.stations.forEach(show);
    message.textContent = data.more
      ? "Showing the fastest 10. Zoom in and search again."
      : "Stations found: " + data.stations.length;
  } catch (error) {
    message.textContent = error.message;
  } finally {
    button.disabled = false;
  }
}
button.onclick = () => search(map.getBounds());
search(london);
</script>
</html>`;

const origin = "http://127.0.0.1:3000";
const hosts = ["127.0.0.1:3000", "localhost:3000"];
createServer(async (req, res) => {
	const url = URL.parse(req.url, origin);
	if (!url) return res.writeHead(400).end();
	if (url.pathname === "/") {
		res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
		return res.end(page);
	}
	if (url.pathname !== "/stations") return res.writeHead(404).end();
	const headers = { "Content-Type": "application/json" };
	// Each search costs one of your requests: another site that you visit must not ask. Browsers name
	// it in this header, apps don't send it. The host too, since a site can give its name to your computer.
	const from = req.headers["sec-fetch-site"] ?? "same-origin";
	if (from !== "same-origin" || !hosts.includes(req.headers.host)) {
		return res.writeHead(403, headers).end(JSON.stringify({ error: "Open " + origin }));
	}
	try {
		const response = await stations(url.searchParams.get("bbox") || "");
		const data = await response.json();
		res.writeHead(response.status, headers).end(JSON.stringify(data));
	} catch {
		res.writeHead(502, headers).end(JSON.stringify({ error: "Could not load stations." }));
	}
}).listen(3000, "127.0.0.1", () => console.log("Open " + origin));
