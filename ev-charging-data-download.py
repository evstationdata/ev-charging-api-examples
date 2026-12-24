"""Run once a day with a Pro or Business key in EVSTATIONDATA_KEY."""

import gzip
import json
import os
import sqlite3
import sys
from contextlib import closing
from urllib.error import HTTPError
from urllib.request import Request, urlopen

api = "https://evstationdata.com/v1/"
headers = {"Authorization": "Bearer " + os.environ["EVSTATIONDATA_KEY"]}


def sync(db):
    db.execute("CREATE TABLE IF NOT EXISTS station "
               "(id TEXT PRIMARY KEY, closed INTEGER, record TEXT)")
    db.execute("CREATE TABLE IF NOT EXISTS checkpoint (day TEXT)")
    last = db.execute("SELECT day FROM checkpoint").fetchone()
    full = not last or "--full" in sys.argv
    path = "export" if full else "changes?since=" + last[0]

    # Take the build date before the download. Overlapping days are safe to replay.
    with urlopen(api + "status", timeout=20) as status:
        day = json.load(status)["built_at"][:10]

    request = Request(api + path, headers=headers)
    with urlopen(request, timeout=120) as response, db:
        if full:
            db.execute("DELETE FROM station")
        with gzip.GzipFile(fileobj=response) as stream:
            for line in stream:
                row = json.loads(line)
                db.execute(
                    "INSERT OR REPLACE INTO station VALUES (?, ?, ?)",
                    (row["id"], row.get("closed", False), line.decode("utf-8")),
                )
        db.execute("DELETE FROM checkpoint")
        db.execute("INSERT INTO checkpoint VALUES (?)", (day,))

    active = db.execute("SELECT count(*) FROM station WHERE closed = 0")
    print(day, active.fetchone()[0], "active stations")


try:
    with closing(sqlite3.connect("stations.sqlite")) as connection:
        sync(connection)
except HTTPError as error:
    if error.code == 400 and json.load(error).get("code") == "since_too_old":
        sys.exit("The saved day is too old. Run again with --full.")
    raise
