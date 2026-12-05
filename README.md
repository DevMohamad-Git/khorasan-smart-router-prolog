<div align="center">

# Khorasan Smart Router — SWI-Prolog

**A clean, layered, declarative intercity route-planning engine for Razavi Khorasan and North Khorasan in SWI-Prolog.**

[![SWI-Prolog](https://img.shields.io/badge/SWI--Prolog-11.0.1-orange?logo=prolog&logoColor=white)](https://www.swi-prolog.org/)
[![Architecture](https://img.shields.io/badge/Architecture-Clean%20Layered-2ea44f)](#clean-layered-architecture)
[![State](https://img.shields.io/badge/Global%20State-Zero%20(Pure%20Logic)-1f6feb)](#design-invariants)
[![Tests](https://img.shields.io/badge/plunit%20Tests-47%2F47%20Passing-brightgreen)](#automated-testing-plunit)
[![Network](https://img.shields.io/badge/Network-9%20Cities%20%C2%B7%2013%20Roads-6f42c1)](#road-network-topology)

[Architecture](#clean-layered-architecture) •
[Repository Layout](#repository-structure) •
[Road Network](#road-network-topology) •
[Algorithms & Contracts](#algorithms--data-contracts) •
[CLI & HTTP API](#interfaces-cli--http-json-api) •
[Tests](#automated-testing-plunit)

</div>

---

## Overview

**Khorasan Smart Router** models an undirected weighted highway network of **9 major cities** and **13 intercity roads** across **Razavi Khorasan** and **North Khorasan**. Built strictly around pure, modular logic programming in **SWI-Prolog**, it separates raw domain facts from graph traversal, search optimization, and user-facing interfaces—supporting:

- **Cycle-safe exhaustive route enumeration** (`find_route/4`) using recursive DFS and a stack-local `VisitedCities` accumulator.
- **Shortest-path computation** via three independent strategies:
  - Backtracking + `findall/3` + `keysort/2` (`find_shortest_route/3`)
  - Uniform-Cost Search / **Dijkstra's algorithm** (`dijkstra_shortest_route/3`) with lazy deletion
  - **A\* Heuristic Search** (`astar_shortest_route/3`) guided by admissible **Haversine** straight-line distance over `city_coords/3`
- **Constrained routing** with **in-traversal blocked-city avoidance** (`dif/2`) and **early branch pruning** under a maximum distance budget (`find_routes_within_limit/4`).
- **Dual user interfaces**: an input-safe interactive **CLI** (`src/cli.pl`) and a **JSON HTTP API server** (`src/web_server.pl`) paired with a dual-mode **Real Map (Leaflet + OpenStreetMap) / Offline Geo-SVG** browser UI (`web/index.html`).
- **47 automated `plunit` tests** (`33` core routing/heuristic tests in `tests/router_tests.pl` + `14` Web API tests in `tests/web_api_tests.pl`) validating graph symmetry, loop freedom, 81-pair algorithmic parity, Haversine admissibility, detours, pruning, atom-table safety, and separated error states.

---

## Repository Structure

```text
khorasan-smart-router-prolog/
├── .gitignore                   # Ignores local docs/, report/, editor, and log artifacts
├── README.md                    # Project architecture, usage, and API documentation
├── src/
│   ├── knowledge_base.pl        # Layer 1   — Pure facts: city_name/2, city_province/2, city_coords/3, road/3
│   ├── city_utils.pl            # Utility   — Shared city matching, province labels, name & pair formatting
│   ├── graph_engine.pl          # Layer 2   — City validation, bidirectional roads, cycle-safe DFS
│   ├── route_optimizer.pl       # Layer 3   — Shortest path, blocked-city detour, pruned limit search
│   ├── dijkstra.pl              # Layer 3.5 — Uniform-Cost Search with lazy deletion
│   ├── astar.pl                 # Layer 3.5 — A* heuristic search (Haversine distance on city_coords/3)
│   ├── cli.pl                   # Layer 4   — Interactive text menu & safe line-based input
│   ├── web_server.pl            # Layer 4   — SWI-Prolog HTTP server & JSON API (/api/graph, /api/query)
│   └── main.pl                  # Bootstrap — Loads core modules and starts the CLI via initialization/2
├── tests/
│   ├── router_tests.pl          # Verification — 33 plunit core routing, A* admissibility, & parity tests
│   └── web_api_tests.pl         # Verification — 14 plunit Web API execute_query/3 & atom-safety tests
└── web/
    └── index.html               # Web GUI  — Dual-mode OSM + Offline Geo-SVG UI served at / by web_server.pl
```

---

## Clean Layered Architecture

Every module in `src/` obeys a **strict downward dependency hierarchy**—higher layers only import lower layers, with **zero circular dependencies** and **zero mutable global state**.

```mermaid
flowchart TB
    subgraph Entry["Entrypoints & Verification"]
        MAIN["src/main.pl<br/><i>main/0 (CLI Bootstrap)</i>"]
        TESTS["tests/router_tests.pl<br/><i>Core Suite (33 Tests)</i>"]
        WTESTS["tests/web_api_tests.pl<br/><i>Web API Suite (14 Tests)</i>"]
    end

    subgraph L4["Layer 4 — Presentation & Transport"]
        CLI["src/cli.pl<br/><i>Interactive Terminal Menu</i>"]
        WEB["src/web_server.pl<br/><i>HTTP Server & JSON API (:8080)</i>"]
        UI["web/index.html<br/><i>OSM + Offline Geo-SVG Web GUI</i>"]
    end

    subgraph L3["Layer 3 & 3.5 — Optimization & Search Strategies"]
        OPT["src/route_optimizer.pl<br/><i>findall+keysort, Avoiding, Early Pruning</i>"]
        DIJ["src/dijkstra.pl<br/><i>Uniform-Cost Search + Lazy Deletion</i>"]
        ASTAR["src/astar.pl<br/><i>A* Search + Haversine Heuristic</i>"]
    end

    subgraph L2["Layer 2 & Utilities — Graph Engine & Shared Helpers"]
        GRAPH["src/graph_engine.pl<br/><i>city_exists/1, check_cities/2, connected/3, find_route/4</i>"]
        UTILS["src/city_utils.pl<br/><i>match_city_string/2, province_label/2, map_city_names/2, pairs_to_routes/2</i>"]
    end

    subgraph L1["Layer 1 — Domain Knowledge Base"]
        KB["src/knowledge_base.pl<br/><i>city_name/2, city_province/2, city_coords/3, road/3</i>"]
    end

    MAIN --> CLI
    MAIN --> OPT
    MAIN --> DIJ
    MAIN --> ASTAR
    MAIN --> GRAPH
    MAIN --> UTILS
    MAIN --> KB

    CLI --> OPT
    CLI --> DIJ
    CLI --> ASTAR
    CLI --> GRAPH
    CLI --> UTILS
    CLI --> KB

    WEB --> OPT
    WEB --> DIJ
    WEB --> ASTAR
    WEB --> GRAPH
    WEB --> UTILS
    WEB --> KB
    UI -.->|HTTP / & /api/*| WEB

    TESTS --> OPT
    TESTS --> DIJ
    TESTS --> ASTAR
    TESTS --> GRAPH
    TESTS --> KB
    WTESTS --> WEB

    OPT --> GRAPH
    OPT --> UTILS
    DIJ --> GRAPH
    ASTAR --> GRAPH
    ASTAR --> KB
    GRAPH --> KB
    UTILS --> KB

    classDef l1 fill:#1f2937,stroke:#60a5fa,color:#f9fafb,stroke-width:2px;
    classDef l2 fill:#1f2937,stroke:#34d399,color:#f9fafb,stroke-width:2px;
    classDef l3 fill:#1f2937,stroke:#fbbf24,color:#f9fafb,stroke-width:2px;
    classDef l4 fill:#1f2937,stroke:#c084fc,color:#f9fafb,stroke-width:2px;
    classDef entry fill:#111827,stroke:#f472b6,color:#f9fafb,stroke-width:2px;

    class KB l1;
    class GRAPH,UTILS l2;
    class OPT,DIJ,ASTAR l3;
    class CLI,WEB,UI l4;
    class MAIN,TESTS,WTESTS entry;
```

### Module & Export Matrix

| Layer | Module (`:- module/2`) | File | Exported Predicates | Direct Dependencies |
| :--- | :--- | :--- | :--- | :--- |
| **1. Knowledge Base** | `knowledge_base` | [`src/knowledge_base.pl`](src/knowledge_base.pl) | `road/3`, `city_name/2`, `city_province/2`, `city_coords/3` | *None* |
| **1.5. City Utilities** | `city_utils` | [`src/city_utils.pl`](src/city_utils.pl) | `match_city_string/2`, `province_label/2`, `map_city_names/2`, `pairs_to_routes/2` | `knowledge_base` |
| **2. Graph Engine** | `graph_engine` | [`src/graph_engine.pl`](src/graph_engine.pl) | `city_exists/1`, `check_cities/2`, `connected/3`, `find_route/4` | `knowledge_base` |
| **3. Route Optimizer** | `route_optimizer` | [`src/route_optimizer.pl`](src/route_optimizer.pl) | `find_shortest_route/3`, `find_routes_avoiding/4`, `find_shortest_route_avoiding/4`, `find_routes_within_limit/4` | `graph_engine`, `city_utils` |
| **3.5. Dijkstra** | `dijkstra` | [`src/dijkstra.pl`](src/dijkstra.pl) | `dijkstra_shortest_route/3` | `graph_engine` |
| **3.5. A\* Search** | `astar` | [`src/astar.pl`](src/astar.pl) | `astar_shortest_route/3`, `haversine_km/3` | `graph_engine`, `knowledge_base` |
| **4. Interactive CLI** | `cli` | [`src/cli.pl`](src/cli.pl) | `start_cli/0` | `route_optimizer`, `dijkstra`, `astar`, `graph_engine`, `city_utils`, `knowledge_base` |
| **4. HTTP Web Server** | `web_server` | [`src/web_server.pl`](src/web_server.pl) | `start_server/0`, `start_server/1`, `stop_server/0`, `stop_server/1`, `execute_query/3` | `route_optimizer`, `dijkstra`, `astar`, `graph_engine`, `city_utils`, `knowledge_base`, `library(http/*)` |
| **4. Web GUI** | *Frontend* | [`web/index.html`](web/index.html) | Browser UI (`/` + `/api/graph` + `/api/query`) | `web_server` |
| **Bootstrap** | `main` | [`src/main.pl`](src/main.pl) | `main/0` | All core `src/` CLI modules |
| **Core Tests** | `khorasan_router` | [`tests/router_tests.pl`](tests/router_tests.pl) | `plunit` test runner (`run_tests/0`) | `knowledge_base`, `graph_engine`, `route_optimizer`, `dijkstra`, `astar` |
| **Web API Tests** | `web_api` | [`tests/web_api_tests.pl`](tests/web_api_tests.pl) | `plunit` test runner (`run_tests/0`) | `web_server` |

### Design Invariants

- **Single Source of Truth:** Each highway is declared **once** as a single-direction `road/3` fact in `knowledge_base.pl`; `connected/3` in `graph_engine.pl` provides symmetric traversal without duplicating edge weights.
- **No Global Mutable State:** `assert/1` and `retract/1` are never used; search state travels purely through predicate arguments on the call stack.
- **Safe Input Handling:** Neither `cli.pl` nor `web_server.pl` uses `read/1` or interns arbitrary unknown user strings into Prolog atoms.
- **Zero-Warning Load:** All modules load cleanly in SWI-Prolog with zero singleton or discontiguous warnings.

---

## Road Network Topology

The graph connects **6 cities in Razavi Khorasan** and **3 cities in North Khorasan** via **13 bidirectional highways** (every node has degree $\ge 2$, keeping the network biconnected even if a hub like `Quchan` is blocked).

```mermaid
graph LR
    subgraph RK["Razavi Khorasan"]
        MHD["mashhad<br/><b>Mashhad</b>"]
        CHN["chenaran<br/><b>Chenaran</b>"]
        QCH["quchan<br/><b>Quchan</b>"]
        NEY["neyshabur<br/><b>Neyshabur</b>"]
        SBZ["sabzevar<br/><b>Sabzevar</b>"]
        TRB["torbat_heydarieh<br/><b>Torbat-e Heydarieh</b>"]
    end

    subgraph NK["North Khorasan"]
        SHV["shirvan<br/><b>Shirvan</b>"]
        BJN["bojnurd<br/><b>Bojnurd</b>"]
        ESF["esfarayen<br/><b>Esfarayen</b>"]
    end

    MHD ---|61 km| CHN
    CHN ---|76 km| QCH
    QCH ---|139 km| MHD
    MHD ---|135 km| NEY
    MHD ---|160 km| TRB
    NEY ---|167 km| TRB
    NEY ---|140 km| QCH
    NEY ---|115 km| SBZ
    QCH ---|63 km| SHV
    SHV ---|63 km| BJN
    SBZ ---|112 km| ESF
    ESF ---|67 km| BJN
    QCH ---|194 km| ESF
```

<details>
<summary><b>Inspect full city & road fact tables (9 cities · 13 roads)</b></summary>

#### Cities (`city_name/2` & `city_province/2`)

| Atom ID | Display Name (`city_name/2`) | Province (`city_province/2`) |
| :--- | :--- | :--- |
| `mashhad` | Mashhad | `razavi_khorasan` |
| `chenaran` | Chenaran | `razavi_khorasan` |
| `quchan` | Quchan | `razavi_khorasan` |
| `neyshabur` | Neyshabur | `razavi_khorasan` |
| `sabzevar` | Sabzevar | `razavi_khorasan` |
| `torbat_heydarieh` | Torbat-e Heydarieh | `razavi_khorasan` |
| `shirvan` | Shirvan | `north_khorasan` |
| `bojnurd` | Bojnurd | `north_khorasan` |
| `esfarayen` | Esfarayen | `north_khorasan` |

#### Highways (`road/3`, distances in km)

| # | Origin (`road/3` arg 1) | Destination (`road/3` arg 2) | Distance |
| :---: | :--- | :--- | :---: |
| 1 | `mashhad` | `chenaran` | 61 km |
| 2 | `chenaran` | `quchan` | 76 km |
| 3 | `quchan` | `shirvan` | 63 km |
| 4 | `shirvan` | `bojnurd` | 63 km |
| 5 | `mashhad` | `neyshabur` | 135 km |
| 6 | `neyshabur` | `sabzevar` | 115 km |
| 7 | `sabzevar` | `esfarayen` | 112 km |
| 8 | `esfarayen` | `bojnurd` | 67 km |
| 9 | `quchan` | `esfarayen` | 194 km |
| 10 | `neyshabur` | `quchan` | 140 km |
| 11 | `mashhad` | `torbat_heydarieh` | 160 km |
| 12 | `neyshabur` | `torbat_heydarieh` | 167 km |
| 13 | `quchan` | `mashhad` | 139 km |

</details>

---

## Algorithms & Data Contracts

### Search & Optimization Strategies

| Capability | Predicate | Mechanism |
| :--- | :--- | :--- |
| **All Simple Routes** | `find_route/4` | Recursive DFS (`traverse_route/5`) with stack-local `VisitedCities` (`\+ memberchk/2`) and declarative `dif(CurrentCity, EndCity)` goal guard so paths terminate cleanly upon reaching the target. |
| **Shortest Path (Exhaustive)** | `find_shortest_route/3` | Collects `Distance-Path` pairs via `findall/3`, sorts deterministically by numeric key with `keysort/2`, and selects the head route. |
| **Shortest Path (Dijkstra)** | `dijkstra_shortest_route/3` | Priority frontier of `Distance-state(City, ReversedPath)` pairs sorted by `keysort/2`, expanding only unvisited cities and using **lazy deletion** for stale entries. |
| **Shortest Path (A\* Heuristic)** | `astar_shortest_route/3` | Best-first frontier of `FScore-state(GScore, City, ReversedPath)` ordered by $f(n) = g(n) + h(n)$ where $h(n)$ is **Haversine** straight-line distance from `city_coords/3` to the destination (verified admissible on all 13 roads). |
| **Blocked-City Avoidance** | `find_routes_avoiding/4`<br/>`find_shortest_route_avoiding/4` | Enforces `dif(NextCity, BlockedCity)` inside `traverse_avoiding/6` during recursion (and immediately rejects origin/destination equal to `BlockedCity`) rather than post-filtering complete paths. |
| **Distance-Budget Search** | `find_routes_within_limit/4` | Validates `number(MaxDistance), MaxDistance >= 0` and performs **early branch pruning** in `traverse_within_limit/7` (`NewAccumulatedDistance =< MaxDistance`) so over-budget subtrees are never expanded. |

### Structured Return Contract

All optimization predicates (`route_optimizer`, `dijkstra`, and `astar`) validate city atoms up front via `check_cities/2` and separate success, boundary, and failure states into explicit compound terms:

| Term Shape | Condition |
| :--- | :--- |
| `ok(route(Path, Distance))` | Single optimal route found (`find_shortest_route/3`, `dijkstra_shortest_route/3`, `astar_shortest_route/3`, `find_shortest_route_avoiding/4`) |
| `ok(routes(SortedRoutes))` | One or more `route(Path, Distance)` terms sorted ascending by distance (`find_routes_avoiding/4`, `find_routes_within_limit/4`) |
| `ok(same_city(City))` | Valid origin and destination refer to the same city (`0 km` boundary case, provided it is not blocked) |
| `error(city_not_found(City))` | Unknown or non-atom city identifier |
| `error(no_route_found)` | All input cities exist, but no valid route satisfies the constraint (e.g. origin/destination blocked, or budget below shortest path) |
| `error(invalid_limit)` | Non-numeric or negative `MaxDistance` passed to `find_routes_within_limit/4` |

### Performance Comparison: `findall` vs. Dijkstra vs. A\*

Measured in SWI-Prolog (`time/1` after warm-up) on the 9-city, 13-road network:

| Route Query | Optimal Distance | `find_shortest_route/3` (`findall`) | `dijkstra_shortest_route/3` (`Dijkstra`) | `astar_shortest_route/3` (`A*`) |
| :--- | :---: | :---: | :---: | :---: |
| `mashhad -> bojnurd` | `263 km` | `770` inferences | `246` inferences | `289` inferences |
| `torbat_heydarieh -> bojnurd` | `423 km` | `989` inferences | `275` inferences | `383` inferences |

> **Note:** On this 9-city graph, Dijkstra already reduces inferences by **3.1x–3.6x** compared to `findall`, while A\* adds per-neighbor trigonometric arithmetic (`sin`, `cos`, `atan2`, `sqrt`) for the Haversine heuristic—making its raw inference count slightly higher than Dijkstra at 9 nodes, while guaranteeing admissibility (`haversine_km(u, v) =< road_distance(u, v)` on all 13 roads) and pruning far more states on larger geographic networks.

---

## Interfaces: CLI & HTTP JSON API

### 1. Interactive Terminal CLI (`src/main.pl`)

Launch from the repository root:

```bash
swipl src/main.pl
```

```text
====================================================
   Khorasan Smart Intercity Router (SWI-Prolog)
====================================================

--- Main Menu ---
1. Find all routes between two cities
2. Find shortest route (findall / backtracking)
3. Find shortest route (Dijkstra)
4. Find route avoiding a blocked city
5. Find routes within a maximum distance
6. List all available cities
7. Find shortest route (A* / Haversine heuristic)
0. Exit
```

- Reads input exclusively with `read_line_to_string/2`, trims whitespace (`normalize_space/2`), and lowercases text (`string_lower/2`).
- Accepts either internal city atoms (e.g., `torbat_heydarieh`) or display names (e.g., `Torbat-e Heydarieh`), case-insensitively.
- Handles empty lines, invalid menu options, unknown cities, non-numeric/negative distance limits, and `end_of_file` cleanly without crashing.

### 2. Interactive Web GUI & HTTP JSON API Server (`src/web_server.pl`)

Start the standalone HTTP server (defaults to port `8080`):

```bash
swipl src/web_server.pl
```

Then open `http://localhost:8080` in your browser to use the interactive Web GUI featuring two synchronized map modes:
- **Real Map (Leaflet + OpenStreetMap):** Plots cities and highways on live map tiles using `city_coords/3` coordinates when online.
- **Offline Geo-SVG (Automatic Fallback):** Renders an accurate `cos(lat)`-projected vector map with approximate Razavi & North Khorasan provincial borders completely offline if OSM tiles are unavailable or selected manually.

> **Web GUI Screenshot Placeholder:** Capture a screenshot of `http://localhost:8080` showing the interactive OSM or Geo-SVG map and highlighted route (e.g., `Mashhad -> Bojnurd` via Dijkstra/A\* or detour avoiding `Quchan`) and attach it here or in `report/`.

| Endpoint | Methods | Purpose |
| :--- | :--- | :--- |
| `/` | `GET` | Serves the interactive Web GUI ([`web/index.html`](web/index.html)) |
| `/api/graph` | `GET` | Returns the full node/edge dataset (`cities` with `id`, `name`, `province`, `province_label`, `lat`, `lon`, and `roads` with `from`, `to`, `distance`) |
| `/api/query` | `GET`, `POST` | Executes routing queries using JSON payload or query parameters |

**Supported `operation` values for `/api/query`:**
`all_routes` · `shortest_findall` · `shortest_dijkstra` · `shortest_astar` · `avoid_city` · `within_limit`

```bash
curl -X POST http://localhost:8080/api/query \
  -H "Content-Type: application/json" \
  -d '{"operation":"shortest_dijkstra","origin":"mashhad","destination":"bojnurd"}'
```

<details>
<summary><b>Sample JSON response payload</b></summary>

```json
{
  "status": "ok",
  "result_type": "route",
  "operation": "shortest_dijkstra",
  "count": 1,
  "route": {
    "path": ["mashhad", "chenaran", "quchan", "shirvan", "bojnurd"],
    "path_names": ["Mashhad", "Chenaran", "Quchan", "Shirvan", "Bojnurd"],
    "distance": 263,
    "segments": [
      {"from": "mashhad", "to": "chenaran", "from_name": "Mashhad", "to_name": "Chenaran", "distance": 61},
      {"from": "chenaran", "to": "quchan", "from_name": "Chenaran", "to_name": "Quchan", "distance": 76},
      {"from": "quchan", "to": "shirvan", "from_name": "Quchan", "to_name": "Shirvan", "distance": 63},
      {"from": "shirvan", "to": "bojnurd", "from_name": "Shirvan", "to_name": "Bojnurd", "distance": 63}
    ]
  },
  "routes": [
    {
      "path": ["mashhad", "chenaran", "quchan", "shirvan", "bojnurd"],
      "path_names": ["Mashhad", "Chenaran", "Quchan", "Shirvan", "Bojnurd"],
      "distance": 263,
      "segments": [
        {"from": "mashhad", "to": "chenaran", "from_name": "Mashhad", "to_name": "Chenaran", "distance": 61},
        {"from": "chenaran", "to": "quchan", "from_name": "Chenaran", "to_name": "Quchan", "distance": 76},
        {"from": "quchan", "to": "shirvan", "from_name": "Quchan", "to_name": "Shirvan", "distance": 63},
        {"from": "shirvan", "to": "bojnurd", "from_name": "Shirvan", "to_name": "Bojnurd", "distance": 63}
      ]
    }
  ],
  "message": "Shortest route from Mashhad to Bojnurd: 263 km."
}
```

</details>

---

## Automated Testing (`plunit`)

### Prerequisites
- **SWI-Prolog** (verified on `11.0.1 for x64-win64`).

### Run the Test Suites

```bash
swipl -q -g run_tests -t halt tests/router_tests.pl
swipl -q -g run_tests -t halt tests/web_api_tests.pl
```

Or run with verbose `plunit` summary output:

```bash
swipl -s tests/router_tests.pl -g run_tests -t halt
swipl -s tests/web_api_tests.pl -g run_tests -t halt
```

All **47 tests** across both suites verify:
- **Core & Heuristic Suite (`33` tests in [`tests/router_tests.pl`](tests/router_tests.pl)):**
  - City validation (`city_exists/1`) and bidirectional highway symmetry (`connected/3`).
  - Cycle-free enumeration of all **14** simple routes from `mashhad` to `bojnurd`.
  - Full shortest-path parity across `find_shortest_route/3`, `dijkstra_shortest_route/3`, and `astar_shortest_route/3` on **all 81 `(Start, End)` city pairs**.
  - Haversine heuristic admissibility (`haversine_km(A, B) =< road_distance(A, B)`) across **all 13 roads**.
  - Blocked-city detour routing (e.g., avoiding `quchan` yields `[mashhad, neyshabur, sabzevar, esfarayen, bojnurd]` at `429 km`).
  - Distance-limit pruning across tight (`50 km`), medium (`300 km` → 2 routes), high (`1000 km` → 14 routes), negative (`-10`), and non-numeric limits.
  - Explicit separation of `ok(same_city/1)`, `error(city_not_found/1)`, `error(no_route_found)`, and `error(invalid_limit)`.
- **Web API Suite (`14` tests in [`tests/web_api_tests.pl`](tests/web_api_tests.pl)):**
  - Direct testing of `execute_query/3` across all 6 operations (`all_routes`, `shortest_findall`, `shortest_dijkstra`, `shortest_astar`, `avoid_city`, `within_limit`) without starting an HTTP server.
  - Error contracts (`city_not_found`, `no_route_found`, `same_city`, `invalid_limit`, `invalid_operation` HTTP `400`).
  - Whitespace trimming, case-insensitive city display-name resolution, and strict verification via `current_atom/1` that unknown city strings never intern new Prolog atoms.

### Direct Prolog REPL Examples

```prolog
?- use_module(src/route_optimizer).
?- use_module(src/dijkstra).
?- use_module(src/astar).

?- find_shortest_route(mashhad, bojnurd, Result).
Result = ok(route([mashhad, chenaran, quchan, shirvan, bojnurd], 263)).

?- dijkstra_shortest_route(mashhad, bojnurd, Result).
Result = ok(route([mashhad, chenaran, quchan, shirvan, bojnurd], 263)).

?- astar_shortest_route(mashhad, bojnurd, Result).
Result = ok(route([mashhad, chenaran, quchan, shirvan, bojnurd], 263)).

?- find_shortest_route_avoiding(mashhad, bojnurd, quchan, Result).
Result = ok(route([mashhad, neyshabur, sabzevar, esfarayen, bojnurd], 429)).

?- find_routes_within_limit(mashhad, bojnurd, 300, Result).
Result = ok(routes([
    route([mashhad, chenaran, quchan, shirvan, bojnurd], 263),
    route([mashhad, quchan, shirvan, bojnurd], 265)
])).
```

---

## Limitations & Future Roadmap

- **Combinatorial Scaling of Exhaustive Search:** `findall/3` over `find_route/4` exhibits exponential worst-case complexity ($O(b^d)$) on large or dense graphs, making it unsuitable for country-wide or intracity street networks (`dijkstra.pl` and `astar.pl` address shortest-path scaling).
- **Heap-Based Priority Queue:** `src/dijkstra.pl` and `src/astar.pl` currently merge and sort the frontier with `append/3` and `keysort/2` for clarity; replacing the list frontier with `library(heaps)` improves asymptotic priority-queue performance to $O((V + E)\log V)$.
- **Dynamic Weights & Larger Multi-Province Networks:** Extending the knowledge base to national highway corridors or time-dependent travel weights (traffic/road closures) while keeping `city_coords/3` + Haversine pruning.
