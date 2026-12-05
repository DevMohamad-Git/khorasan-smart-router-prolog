% plunit suite verifying graph lookup, traversal, optimization parity, and error contracts.
:- use_module(library(plunit)).
:- use_module('../src/knowledge_base').
:- use_module('../src/graph_engine').
:- use_module('../src/route_optimizer').
:- use_module('../src/dijkstra').
:- use_module('../src/astar').

:- begin_tests(khorasan_router).

test(city_exists_valid) :-
    city_exists(mashhad),
    city_exists(bojnurd),
    city_exists(torbat_heydarieh).

test(city_exists_invalid) :-
    \+ city_exists(tehran),
    \+ city_exists(shiraz).

test(connected_bidirectional, [nondet]) :-
    connected(mashhad, chenaran, D1),
    D1 == 61,
    connected(chenaran, mashhad, D2),
    D2 == 61,
    connected(mashhad, quchan, D3),
    D3 == 139.

test(find_route_all_without_loops) :-
    findall(Distance-Path, find_route(mashhad, bojnurd, Path, Distance), Pairs),
    length(Pairs, 14),
    forall(
        member(_-Path, Pairs),
        (   Path = [mashhad | _],
            last(Path, bojnurd),
            is_set(Path)
        )
    ).

test(find_route_same_city_single_result) :-
    findall(Path-Distance, find_route(mashhad, mashhad, Path, Distance), Pairs),
    Pairs == [[mashhad]-0].

test(shortest_route_findall_mashhad_bojnurd) :-
    find_shortest_route(mashhad, bojnurd, Result),
    Result == ok(route([mashhad, chenaran, quchan, shirvan, bojnurd], 263)).

test(shortest_route_dijkstra_mashhad_bojnurd) :-
    dijkstra_shortest_route(mashhad, bojnurd, Result),
    Result == ok(route([mashhad, chenaran, quchan, shirvan, bojnurd], 263)).

test(shortest_route_astar_mashhad_bojnurd) :-
    astar_shortest_route(mashhad, bojnurd, Result),
    Result == ok(route([mashhad, chenaran, quchan, shirvan, bojnurd], 263)).

test(shortest_route_algorithms_match_pairs) :-
    forall(
        member(
            Start-End-ExpectedDist,
            [   mashhad-bojnurd-263,
                torbat_heydarieh-bojnurd-423,
                sabzevar-shirvan-242,
                neyshabur-chenaran-196,
                esfarayen-mashhad-330
            ]
        ),
        (   find_shortest_route(Start, End, ok(route(_, DistF))),
            dijkstra_shortest_route(Start, End, ok(route(_, DistD))),
            astar_shortest_route(Start, End, ok(route(_, DistA))),
            DistF == ExpectedDist,
            DistD == ExpectedDist,
            DistA == ExpectedDist
        )
    ).

test(shortest_route_algorithms_match_all_81_pairs) :-
    findall(
        Start-End,
        (   city_exists(Start),
            city_exists(End),
            find_shortest_route(Start, End, RF),
            dijkstra_shortest_route(Start, End, RD),
            astar_shortest_route(Start, End, RA),
            (   RF = ok(route(_, DF)),
                RD = ok(route(_, DD)),
                RA = ok(route(_, DA))
            ->  (DF =\= DD ; DF =\= DA)
            ;   (RF \= RD ; RF \= RA)
            )
        ),
        Mismatches
    ),
    Mismatches == [].

test(astar_heuristic_admissible_all_13_roads) :-
    findall(A-B-RoadDist, road(A, B, RoadDist), Roads),
    length(Roads, 13),
    forall(
        road(CityA, CityB, RoadDistance),
        (   haversine_km(CityA, CityB, StraightLineKm),
            StraightLineKm =< RoadDistance
        )
    ).

test(avoid_blocked_city_quchan_shortest) :-
    find_shortest_route_avoiding(mashhad, bojnurd, quchan, Result),
    Result == ok(route([mashhad, neyshabur, sabzevar, esfarayen, bojnurd], 429)).

test(avoid_blocked_city_quchan_all) :-
    find_routes_avoiding(mashhad, bojnurd, quchan, Result),
    Result == ok(routes([
        route([mashhad, neyshabur, sabzevar, esfarayen, bojnurd], 429),
        route([mashhad, torbat_heydarieh, neyshabur, sabzevar, esfarayen, bojnurd], 621)
    ])).

test(within_limit_too_low) :-
    find_routes_within_limit(mashhad, bojnurd, 50, Result),
    Result == error(no_route_found).

test(within_limit_medium) :-
    find_routes_within_limit(mashhad, bojnurd, 300, Result),
    Result == ok(routes([
        route([mashhad, chenaran, quchan, shirvan, bojnurd], 263),
        route([mashhad, quchan, shirvan, bojnurd], 265)
    ])).

test(within_limit_high) :-
    find_routes_within_limit(mashhad, bojnurd, 1000, Result),
    Result = ok(routes(Routes)),
    length(Routes, 14).

test(within_limit_negative) :-
    find_routes_within_limit(mashhad, bojnurd, -10, Result),
    Result == error(invalid_limit).

test(within_limit_non_numeric) :-
    find_routes_within_limit(mashhad, bojnurd, invalid_value, Result),
    Result == error(invalid_limit).

test(rule8_same_city_findall) :-
    find_shortest_route(mashhad, mashhad, Result),
    Result == ok(same_city(mashhad)).

test(rule8_same_city_dijkstra) :-
    dijkstra_shortest_route(mashhad, mashhad, Result),
    Result == ok(same_city(mashhad)).

test(rule8_same_city_astar) :-
    astar_shortest_route(mashhad, mashhad, Result),
    Result == ok(same_city(mashhad)).

test(rule8_same_city_avoiding) :-
    find_routes_avoiding(mashhad, mashhad, quchan, Result),
    Result == ok(same_city(mashhad)).

test(rule8_same_city_within_limit) :-
    find_routes_within_limit(mashhad, mashhad, 100, Result),
    Result == ok(same_city(mashhad)).

test(rule8_city_not_found_findall) :-
    find_shortest_route(mashhad, tehran, Result),
    Result == error(city_not_found(tehran)).

test(rule8_city_not_found_dijkstra) :-
    dijkstra_shortest_route(tehran, bojnurd, Result),
    Result == error(city_not_found(tehran)).

test(rule8_city_not_found_astar) :-
    astar_shortest_route(tehran, bojnurd, Result1),
    Result1 == error(city_not_found(tehran)),
    astar_shortest_route(mashhad, shiraz, Result2),
    Result2 == error(city_not_found(shiraz)).

test(rule8_city_not_found_avoiding) :-
    find_shortest_route_avoiding(mashhad, bojnurd, tehran, Result),
    Result == error(city_not_found(tehran)).

test(rule8_city_not_found_within_limit) :-
    find_routes_within_limit(tehran, mashhad, 500, Result),
    Result == error(city_not_found(tehran)).

test(rule8_no_route_blocked_destination) :-
    find_shortest_route_avoiding(mashhad, bojnurd, bojnurd, Result),
    Result == error(no_route_found).

test(rule8_no_route_blocked_origin) :-
    find_shortest_route_avoiding(mashhad, bojnurd, mashhad, Result),
    Result == error(no_route_found).

test(rule8_no_route_blocked_same_city) :-
    find_routes_avoiding(mashhad, mashhad, mashhad, Result),
    Result == error(no_route_found).

test(rule8_no_route_below_minimum_distance) :-
    find_routes_within_limit(mashhad, bojnurd, 50, Result),
    Result == error(no_route_found).

test(rule8_no_route_astar_empty_frontier) :-
    astar:astar_search([], [], bojnurd, Result),
    Result == error(no_route_found).

:- end_tests(khorasan_router).
