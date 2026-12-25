"""Practice client of the Mobile Apps with Flutter + AI internship, Level 8 Deployer (CareerByteCode). You write Dart
and Flutter; this small Python helper (plain Python 3, nothing to install) writes your set's data files, runs your Dart with
the Dart SDK and checks the output against the right answers. For the Dart scripts use GitHub Codespaces or install the free
Dart SDK (https://dart.dev/get-dart). Every set (1-20) is its own client: a week of bookings with 3 staff.
Level 8 = your slot check as v2.2 delivered the way teams do: lint, CI on every push, one build with a SHA-256 manifest,
dev/staging/prod settings, migrations, a deploy with a health gate, a one-step rollback, CD on a tag and a secret scan."""
import json, os, random, re, shutil, subprocess, sys

SHOPS = ["Glow Salon", "Fit Zone Gym", "Smile Dental", "Paws Pet Care", "Zen Yoga", "Quick Fix Mobiles", "Bright Tutors",
         "Spark Car Wash", "Happy Feet Physio", "Green Leaf Spa", "Style Studio", "Clear Eye Clinic", "Rhythm Dance",
         "Shine Laundry", "Book Nook Cafe", "Tech Fix", "Little Stars Daycare", "Ink Tattoo", "Flower Bay", "Cycle World"]
CITIES = ["Chennai", "Madurai", "Bengaluru", "Coimbatore", "Pune", "Hyderabad", "Kochi", "Mumbai", "Delhi", "Jaipur",
          "Lucknow", "Kolkata", "Ahmedabad", "Mysuru", "Trichy", "Chandigarh", "Indore", "Goa", "Vizag", "Puducherry"]
NAMES = ["Asha", "Ravi", "Meena", "Arun", "Divya", "Karthik", "Priya", "Vikram", "Lakshmi", "Suresh", "Nisha", "Gopi"]
STAFF = ["Anu", "Bala", "Chitra"]
DAYS = ["2027-02-01", "2027-02-02", "2027-02-03", "2027-02-04", "2027-02-05", "2027-02-06", "2027-02-07"]
TIMES = [f"{h:02d}:{m:02d}" for h in range(10, 18) for m in (0, 30)]          # 16 slots a day, 10:00 to 17:30
STATES = ["REQUESTED", "CONFIRMED", "CHECKED_IN", "DONE", "CANCELLED", "NO_SHOW"]


def shop(s):
    s = max(1, min(20, int(s)))
    return {"set": s, "biz": SHOPS[s - 1], "city": CITIES[s - 1], "kind": "business that needs a booking app"}


def services(s):
    r = random.Random(7100 + int(s)); base = ["Basic", "Standard", "Premium", "Quick check", "Full session", "Kids"]
    return [{"id": i + 1, "name": n, "mins": r.choice([30, 30, 60]), "price": r.randint(3, 40) * 50} for i, n in enumerate(base)]


def bookings(s):
    """120 bookings over 7 days with 3 staff: id, customer, phone (or null), service, staff, day, time, state, updated
    (seconds). One staff member never has two bookings at the same time."""
    r = random.Random(7300 + int(s)); used = set(); out = []
    while len(out) < 120:
        d, t, st = r.choice(DAYS), r.choice(TIMES), r.choice(STAFF)
        if (d, t, st) in used:
            continue
        used.add((d, t, st))
        out.append({"id": len(out) + 1, "customer": r.choice(NAMES), "phone": None if r.random() < 0.15 else "9" + "".join(str(r.randint(0, 9)) for _ in range(9)),
                    "service": r.randint(1, 6), "staff": st, "day": d, "time": t,
                    "state": r.choices(STATES, [10, 40, 5, 30, 10, 5])[0], "updated": 1000 + len(out) * 10})
    return out


def events(s):
    """The live feed: 40 changes as they arrive (new, cancel, move). Some arrive twice (same id)."""
    r = random.Random(7400 + int(s)); B = bookings(s); out = []
    for i in range(36):
        b = r.choice(B); kind = r.choice(["new", "new", "cancel", "move"])
        out.append({"eid": f"ev{i + 1}", "kind": kind, "booking": b["id"], "amount": price_of(s, b) if kind == "new" else 0})
    out += [dict(out[i]) for i in r.sample(range(36), 4)]
    return out


def local_copy(s):
    """What the phone holds offline: 20 bookings, some changed on the phone (state or time) while offline."""
    r = random.Random(7500 + int(s)); B = [dict(b) for b in bookings(s)[:20]]
    for b in r.sample(B, 6):
        b["time"] = r.choice(TIMES); b["updated"] += 500; b["dirty"] = True
    return B


def server_copy(s):
    """What the server holds now: the same first 20, some changed by staff, plus 5 new bookings."""
    r = random.Random(7600 + int(s)); B = [dict(b) for b in bookings(s)[:25]]
    for b in r.sample(B[:20], 6):
        b["state"] = "CANCELLED" if r.random() < 0.5 else "CONFIRMED"; b["updated"] += r.choice([300, 800])
    return B


def write_data(s):
    os.makedirs("data", exist_ok=True)
    json.dump({"shop": shop(s), "services": services(s), "staff": STAFF, "bookings": bookings(s)}, open("data/app.json", "w", encoding="utf-8"), indent=1)
    json.dump(events(s), open("data/events.json", "w", encoding="utf-8"), indent=1)
    json.dump(local_copy(s), open("data/local.json", "w", encoding="utf-8"), indent=1)
    json.dump(server_copy(s), open("data/server.json", "w", encoding="utf-8"), indent=1)
    return "data/app.json"


def price_of(s, b):
    return 0 if b["state"] in ("CANCELLED", "NO_SHOW") else next(x["price"] for x in services(s) if x["id"] == b["service"])


def dart(file, args=(), timeout=180):
    """Run a Dart file with the Dart SDK and return its output lines. Stops with Dart's own message on an error."""
    exe = shutil.which("dart")
    if not exe:
        sys.exit("No Dart SDK found: open the repo in GitHub Codespaces or install Dart (https://dart.dev/get-dart), then run again.")
    p = subprocess.run([exe, "--disable-analytics", "run", file] + [str(a) for a in args], capture_output=True, text=True, timeout=timeout)
    if p.returncode != 0:
        print(p.stdout.strip()); print(p.stderr.strip())
        sys.exit(f"Dart stopped with an error (exit {p.returncode}). Fix the line it names, then run again.")
    return p.stdout.splitlines()


def flutter_check(path, need):
    """Check a Flutter screen file has what the day asks for (you run it in DartPad). need = {label: regex}."""
    code = open(path, encoding="utf-8").read() if os.path.exists(path) else ""
    got = 0
    for label, rx in need.items():
        ok = re.search(rx, code) is not None; got += ok
        print(f"  {'OK  ' if ok else 'FIX '} {label}")
    return got, len(need)


def kv(lines):
    """key=value lines from your program, as a dict (other lines are printed as they are)."""
    out = {}
    for l in lines:
        if "=" in l and not l.startswith(" "):
            k, v = l.split("=", 1); out[k.strip()] = v.strip()
        else:
            print(l)
    return out


def check(got, want):
    ok = 0
    for k, w in want.items():
        g = got.get(k); good = str(g) == str(w); ok += good
        print(f"  {'OK  ' if good else 'FIX '} {k} = {g}" + ("" if good else f"   (expected {w})"))
    return ok


def ai_replies(s):
    """What a chat AI answered to 6 "move my booking" requests: a suggested staff, day and time each, plus a reason.
    Some suggestions are wrong (taken, outside hours, a staff member who does not exist): your code must check them."""
    r = random.Random(7700 + int(s)); B = bookings(s); taken = {(b["staff"], b["day"], b["time"]) for b in B if b["state"] != "CANCELLED"}
    out = []
    for i in range(6):
        b = B[i * 7]
        d = r.choice(DAYS[2:])
        free = [t for t in TIMES if (b["staff"], d, t) not in taken]
        kind = ["ok", "ok", "taken", "hours", "staff", "ok"][(i + int(s)) % 6]
        if kind == "ok" and free:
            sug = {"staff": b["staff"], "day": d, "time": r.choice(free)}
        elif kind == "taken":
            t = next((t for t in TIMES if (b["staff"], d, t) in taken), None)
            sug = {"staff": b["staff"], "day": d, "time": t or "19:00"}
        elif kind == "hours":
            sug = {"staff": b["staff"], "day": d, "time": "19:30"}
        else:
            sug = {"staff": "Zara", "day": d, "time": "11:00"}
        out.append({"booking": b["id"], "ask": f"{b['customer']} wants to move booking {b['id']} later in the week", "suggest": sug,
                    "reason": "Customer asked for a later day"})
    return out


# ----- Level 3 Maker helpers: lib/*.dart is your app; every day runs one Dart file that uses it -----
def app(file, args=(), timeout=180):
    """Write the data, then run one Dart file of the day (it imports your lib/ files). Returns its output lines."""
    write_data(int(args[0]) if args else 1)
    return dart(file, args, timeout=timeout)


def start_app(s, key, port="0"):
    """Start the real server (bin/serve.dart) with PORT and APP_KEY set, like a free host does. Returns (process, base_url)."""
    write_data(s); exe = shutil.which("dart")
    if not exe:
        sys.exit("No Dart SDK found: open the repo in GitHub Codespaces or install Dart (https://dart.dev/get-dart), then run again.")
    env = dict(os.environ); env.update(PORT=str(port), APP_KEY=key)
    p = subprocess.Popen([exe, "--disable-analytics", "run", "bin/serve.dart"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, env=env)
    line = p.stdout.readline().strip()
    while line and "port" not in line and p.poll() is None:
        line = p.stdout.readline().strip()
    if "port" not in line:
        p.terminate(); sys.exit("The app did not start: " + line)
    return p, "http://127.0.0.1:" + line.split()[-1]


def app_key(s):
    """Your practice API key. On a real host it lives only in the APP_KEY environment variable."""
    r = random.Random(9200 + int(s)); return "key-" + "".join(r.choice("abcdefghjkmnpqrstuvwxyz23456789") for _ in range(20))


def raw_http(method, url, data=b"", headers=None):
    """One HTTP call with a raw body (bytes). Returns (status, text). Never raises on 4xx/5xx."""
    import urllib.request, urllib.error
    req = urllib.request.Request(url, data=data if method != "GET" else None, method=method, headers=dict(headers or {}))
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            return r.status, r.read().decode()
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode()


def taken(s):
    """(staff, day, time) of every booking that still holds its slot (not cancelled), the same rule as Level 2."""
    return {(b["staff"], b["day"], b["time"]) for b in bookings(s) if b["state"] != "CANCELLED"}


def http(method, url, body=None, headers=None):
    """One HTTP call with a JSON body. Returns (status, text, headers) and never raises on 4xx/5xx."""
    import urllib.request, urllib.error
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method, headers=dict(headers or {}, **({"Content-Type": "application/json"} if data else {})))
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            return r.status, r.read().decode(), dict(r.headers)
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode(), dict(e.headers)
