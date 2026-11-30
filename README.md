<div align="center">

# Khorasan Smart Router — SWI-Prolog

**A clean, layered, declarative intercity route-planning engine for Razavi Khorasan and North Khorasan in SWI-Prolog.**

[![SWI-Prolog](https://img.shields.io/badge/SWI--Prolog-11.0.1-orange?logo=prolog&logoColor=white)](https://www.swi-prolog.org/)
[![Architecture](https://img.shields.io/badge/Architecture-Clean%20Layered-2ea44f)](#clean-layered-architecture)
[![State](https://img.shields.io/badge/Global%20State-Zero%20(Pure%20Logic)-1f6feb)](#design-invariants)
[![Tests](https://img.shields.io/badge/plunit%20Tests-28%2F28%20Passing-brightgreen)](#automated-testing-plunit)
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
- **Shortest-path computation** via two independent strategies:
  - Backtracking + `findall/3` + `keysort/2` (`find_shortest_route/3`)
  - Uniform-Cost Search / **Dijkstra's algorithm** (`dijkstra_shortest_route/3`) with lazy deletion
- **Constrained routing** with **in-traversal blocked-city avoidance** (`dif/2`) and **early branch pruning** under a maximum distance budget (`find_routes_within_limit/4`).
- **Dual user interfaces**: an input-safe interactive **CLI** (`src/cli.pl`) and a **JSON HTTP API server** (`src/web_server.pl`).
- **28 automated `plunit` tests** validating graph symmetry, loop freedom, 81-pair algorithmic parity, detours, pruning, and separated error states.

---

## Repository Structure

```text
khorasan-smart-router-prolog/
├── .gitignore                   # Ignores local docs/, report/, editor, and log artifacts
├── README.md                    # Project architecture, usage, and API documentation
├── src/
│   ├── knowledge_base.pl        # Layer 1   — Pure facts: city_name/2, city_province/2, road/3
│   ├── graph_engine.pl          # Layer 2   — City lookup, bidirectional roads, cycle-safe DFS
│   ├── route_optimizer.pl       # Layer 3   — Shortest path, blocked-city detour, pruned limit search
│   ├── dijkstra.pl              # Layer 3.5 — Uniform-Cost Search with lazy deletion
│   ├── cli.pl                   # Layer 4   — Interactive text menu & safe line-based input
│   ├── web_server.pl            # Layer 4   — SWI-Prolog HTTP server & JSON API (/api/graph, /api/query)
│   └── main.pl                  # Bootstrap — Loads core modules and starts the CLI via initialization/2
├── tests/
│   └── router_tests.pl          # Verification — 28 plunit unit, parity, and boundary tests
└── web/
    └── index.html               # Web GUI  — Interactive browser frontend served at / by web_server.pl
```

---

## Clean Layered Architecture

Every module in `src/` obeys a **strict downward dependency hierarchy**—higher layers only import lower layers, with **zero circular dependencies** and **zero mutable global state**.

```mermaid
flowchart TB
    subgraph Entry["Entrypoints & Verification"]
        MAIN["src/main.pl<br/><i>main/0 (CLI Bootstrap)</i>"]
        TESTS["tests/router_tests.pl<br/><i>plunit Suite (28 Tests)</i>"]
    end

    subgraph L4["Layer 4 — Presentation & Transport"]
        CLI["src/cli.pl<br/><i>Interactive Terminal Menu</i>"]
        WEB["src/web_server.pl<br/><i>HTTP Server & JSON API (:8080)</i>"]
        UI["web/index.html<br/><i>Interactive Browser Web GUI</i>"]
    end

    subgraph L3["Layer 3 & 3.5 — Optimization & Search Strategies"]
        OPT["src/route_optimizer.pl<br/><i>findall+keysort, Avoiding, Early Pruning</i>"]
        DIJ["src/dijkstra.pl<br/><i>Uniform-Cost Search + Lazy Deletion</i>"]
    end

    subgraph L2["Layer 2 — Graph Traversal Engine"]
        GRAPH["src/graph_engine.pl<br/><i>city_exists/1, connected/3, find_route/4</i>"]
    end

    subgraph L1["Layer 1 — Domain Knowledge Base"]
        KB["src/knowledge_base.pl<br/><i>city_name/2, city_province/2, road/3</i>"]
    end

    MAIN --> CLI
    MAIN --> OPT
    MAIN --> DIJ
    MAIN --> GRAPH
    MAIN --> KB

    CLI --> OPT
    CLI --> DIJ
    CLI --> GRAPH
    CLI --> KB

    WEB --> OPT
    WEB --> DIJ
    WEB --> GRAPH
    WEB --> KB
    UI -.->|HTTP / & /api/*| WEB

    TESTS --> OPT
    TESTS --> DIJ
    TESTS --> GRAPH
    TESTS --> KB

    OPT --> GRAPH
    DIJ --> GRAPH
    GRAPH --> KB

    classDef l1 fill:#1f2937,stroke:#60a5fa,color:#f9fafb,stroke-width:2px;
    classDef l2 fill:#1f2937,stroke:#34d399,color:#f9fafb,stroke-width:2px;
    classDef l3 fill:#1f2937,stroke:#fbbf24,color:#f9fafb,stroke-width:2px;
    classDef l4 fill:#1f2937,stroke:#c084fc,color:#f9fafb,stroke-width:2px;
    classDef entry fill:#111827,stroke:#f472b6,color:#f9fafb,stroke-width:2px;

    class KB l1;
    class GRAPH l2;
    class OPT,DIJ l3;
    class CLI,WEB,UI l4;
    class MAIN,TESTS entry;
```

### Module & Export Matrix

| Layer | Module (`:- module/2`) | File | Exported Predicates | Direct Dependencies |
| :--- | :--- | :--- | :--- | :--- |
| **1. Knowledge Base** | `knowledge_base` | [`src/knowledge_base.pl`](src/knowledge_base.pl) | `road/3`, `city_name/2`, `city_province/2` | *None* |
| **2. Graph Engine** | `graph_engine` | [`src/graph_engine.pl`](src/graph_engine.pl) | `city_exists/1`, `connected/3`, `find_route/4` | `knowledge_base` |
| **3. Route Optimizer** | `route_optimizer` | [`src/route_optimizer.pl`](src/route_optimizer.pl) | `find_shortest_route/3`, `find_routes_avoiding/4`, `find_shortest_route_avoiding/4`, `find_routes_within_limit/4` | `graph_engine` |
| **3.5. Dijkstra** | `dijkstra` | [`src/dijkstra.pl`](src/dijkstra.pl) | `dijkstra_shortest_route/3` | `graph_engine` |
| **4. Interactive CLI** | `cli` | [`src/cli.pl`](src/cli.pl) | `start_cli/0` | `route_optimizer`, `dijkstra`, `graph_engine`, `knowledge_base` |
| **4. HTTP Web Server** | `web_server` | [`src/web_server.pl`](src/web_server.pl) | `start_server/0`, `start_server/1`, `stop_server/0`, `stop_server/1` | `route_optimizer`, `dijkstra`, `graph_engine`, `knowledge_base`, `library(http/*)` |
| **4. Web GUI** | *Frontend* | [`web/index.html`](web/index.html) | Browser UI (`/` + `/api/graph` + `/api/query`) | `web_server` |
| **Bootstrap** | `main` | [`src/main.pl`](src/main.pl) | `main/0` | All core `src/` CLI modules |
| **Test Suite** | `khorasan_router` | [`tests/router_tests.pl`](tests/router_tests.pl) | `plunit` test runner (`run_tests/0`) | `knowledge_base`, `graph_engine`, `route_optimizer`, `dijkstra` |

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
| **Blocked-City Avoidance** | `find_routes_avoiding/4`<br/>`find_shortest_route_avoiding/4` | Enforces `dif(NextCity, BlockedCity)` inside `traverse_avoiding/6` during recursion (and immediately rejects origin/destination equal to `BlockedCity`) rather than post-filtering complete paths. |
| **Distance-Budget Search** | `find_routes_within_limit/4` | Validates `number(MaxDistance), MaxDistance >= 0` and performs **early branch pruning** in `traverse_within_limit/7` (`NewAccumulatedDistance =< MaxDistance`) so over-budget subtrees are never expanded. |

### Structured Return Contract

All optimization predicates (`route_optimizer` and `dijkstra`) validate city atoms up front via `check_cities/2` and separate success, boundary, and failure states into explicit compound terms:

| Term Shape | Condition |
| :--- | :--- |
| `ok(route(Path, Distance))` | Single optimal route found (`find_shortest_route/3`, `dijkstra_shortest_route/3`, `find_shortest_route_avoiding/4`) |
| `ok(routes(SortedRoutes))` | One or more `route(Path, Distance)` terms sorted ascending by distance (`find_routes_avoiding/4`, `find_routes_within_limit/4`) |
| `ok(same_city(City))` | Valid origin and destination refer to the same city (`0 km` boundary case, provided it is not blocked) |
| `error(city_not_found(City))` | Unknown or non-atom city identifier |
| `error(no_route_found)` | All input cities exist, but no valid route satisfies the constraint (e.g. origin/destination blocked, or budget below shortest path) |
| `error(invalid_limit)` | Non-numeric or negative `MaxDistance` passed to `find_routes_within_limit/4` |

### Performance Comparison: `findall` vs. Dijkstra

Measured in SWI-Prolog (`time/1` after warm-up) on the 9-city, 13-road network:

| Route Query | Optimal Distance | `find_shortest_route/3` (`findall`) | `dijkstra_shortest_route/3` (`Dijkstra`) | Efficiency Gain |
| :--- | :---: | :---: | :---: | :--- |
| `mashhad -> bojnurd` | `263 km` | `772` inferences | `263` inferences | **~2.9x fewer inferences** |
| `torbat_heydarieh -> bojnurd` | `423 km` | `991` inferences | `298` inferences | **~3.3x fewer inferences** |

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

Then open `http://localhost:8080` in your browser to use the offline interactive SVG road-network map (with route highlighting, step-by-step segment distances, and separated error states).

> **Web GUI Screenshot Placeholder:** Capture a screenshot of `http://localhost:8080` showing the interactive SVG map and highlighted route (e.g., `Mashhad -> Bojnurd` via Dijkstra or detour avoiding `Quchan`) and attach it here or in `report/`.

| Endpoint | Methods | Purpose |
| :--- | :--- | :--- |
| `/` | `GET` | Serves the interactive Web GUI ([`web/index.html`](web/index.html)) |
| `/api/graph` | `GET` | Returns the full node/edge dataset (`cities` with `id`, `name`, `province`, `province_label`, and `roads` with `from`, `to`, `distance`) |
| `/api/query` | `GET`, `POST` | Executes routing queries using JSON payload or query parameters |

**Supported `operation` values for `/api/query`:**
`all_routes` · `shortest_findall` · `shortest_dijkstra` · `avoid_city` · `within_limit`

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

### Run the Test Suite

```bash
swipl -q -g run_tests -t halt tests/router_tests.pl
```

Or run with verbose `plunit` summary output:

```bash
swipl -s tests/router_tests.pl -g run_tests -t halt
```

All **28 tests** in [`tests/router_tests.pl`](tests/router_tests.pl) verify:
- City validation (`city_exists/1`) and bidirectional highway symmetry (`connected/3`).
- Cycle-free enumeration of all **14** simple routes from `mashhad` to `bojnurd`.
- Full shortest-path parity between `find_shortest_route/3` and `dijkstra_shortest_route/3` across **all 81 `(Start, End)` city pairs**.
- Blocked-city detour routing (e.g., avoiding `quchan` yields `[mashhad, neyshabur, sabzevar, esfarayen, bojnurd]` at `429 km`).
- Distance-limit pruning across tight (`50 km`), medium (`300 km` → 2 routes), high (`1000 km` → 14 routes), negative (`-10`), and non-numeric limits.
- Explicit separation of `ok(same_city/1)`, `error(city_not_found/1)`, `error(no_route_found)`, and `error(invalid_limit)`.

### Direct Prolog REPL Examples

```prolog
?- use_module(src/route_optimizer).
?- use_module(src/dijkstra).

?- find_shortest_route(mashhad, bojnurd, Result).
Result = ok(route([mashhad, chenaran, quchan, shirvan, bojnurd], 263)).

?- dijkstra_shortest_route(mashhad, bojnurd, Result).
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

- **Combinatorial Scaling of Exhaustive Search:** `findall/3` over `find_route/4` exhibits exponential worst-case complexity ($O(b^d)$) on large or dense graphs, making it unsuitable for country-wide or intracity street networks.
- **Heap-Based Priority Queue:** `src/dijkstra.pl` currently merges and sorts the frontier with `append/3` and `keysort/2` for clarity; replacing the list frontier with `library(heaps)` improves asymptotic priority-queue performance to $O((V + E)\log V)$.
- **A\* Heuristic Search:** Adding geographic coordinates (`city_coords/3`) would enable an admissible straight-line heuristic for **A\*** search, as well as supporting multi-modal or dynamic edge weights.
