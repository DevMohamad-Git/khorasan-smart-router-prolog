:- use_module(library(plunit)).
:- use_module('../src/knowledge_base').
:- use_module('../src/graph_engine').
:- use_module('../src/route_optimizer').
:- use_module('../src/dijkstra').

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
    findall(R, find_shortest_route(mashhad, bojnurd, R), [Result]),
    Result == ok(route([mashhad, chenaran, quchan, shirvan, bojnurd], 263)).

test(shortest_route_dijkstra_mashhad_bojnurd) :-
    findall(R, dijkstra_shortest_route(mashhad, bojnurd, R), [Result]),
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
        (   findall(RF, find_shortest_route(Start, End, RF), [ok(route(_, DistF))]),
            findall(RD, dijkstra_shortest_route(Start, End, RD), [ok(route(_, DistD))]),
            DistF == ExpectedDist,
            DistD == ExpectedDist
        )
    ).

test(shortest_route_algorithms_match_all_81_pairs) :-
    findall(
        Start-End,
        (   city_exists(Start),
            city_exists(End),
            once(find_shortest_route(Start, End, RF)),
            once(dijkstra_shortest_route(Start, End, RD)),
            (   RF = ok(route(_, DF)),
                RD = ok(route(_, DD))
            ->  DF =\= DD
            ;   RF \= RD
            )
        ),
        Mismatches
    ),
    Mismatches == [].

test(avoid_blocked_city_quchan_shortest) :-
    findall(R, find_shortest_route_avoiding(mashhad, bojnurd, quchan, R), [Result]),
    Result == ok(route([mashhad, neyshabur, sabzevar, esfarayen, bojnurd], 429)).

test(avoid_blocked_city_quchan_all) :-
    findall(R, find_routes_avoiding(mashhad, bojnurd, quchan, R), [Result]),
    Result == ok(routes([
        route([mashhad, neyshabur, sabzevar, esfarayen, bojnurd], 429),
        route([mashhad, torbat_heydarieh, neyshabur, sabzevar, esfarayen, bojnurd], 621)
    ])).

test(within_limit_too_low) :-
    findall(R, find_routes_within_limit(mashhad, bojnurd, 50, R), [Result]),
    Result == error(no_route_found).

test(within_limit_medium) :-
    findall(R, find_routes_within_limit(mashhad, bojnurd, 300, R), [Result]),
    Result == ok(routes([
        route([mashhad, chenaran, quchan, shirvan, bojnurd], 263),
        route([mashhad, quchan, shirvan, bojnurd], 265)
    ])).

test(within_limit_high) :-
    findall(R, find_routes_within_limit(mashhad, bojnurd, 1000, R), [Result]),
    Result = ok(routes(Routes)),
    length(Routes, 14).

test(within_limit_negative) :-
    findall(R, find_routes_within_limit(mashhad, bojnurd, -10, R), [Result]),
    Result == error(invalid_limit).

test(within_limit_non_numeric) :-
    findall(R, find_routes_within_limit(mashhad, bojnurd, invalid_value, R), [Result]),
    Result == error(invalid_limit).

test(rule8_same_city_findall) :-
    findall(R, find_shortest_route(mashhad, mashhad, R), [Result]),
    Result == ok(same_city(mashhad)).

test(rule8_same_city_dijkstra) :-
    findall(R, dijkstra_shortest_route(mashhad, mashhad, R), [Result]),
    Result == ok(same_city(mashhad)).

test(rule8_same_city_avoiding) :-
    findall(R, find_routes_avoiding(mashhad, mashhad, quchan, R), [Result]),
    Result == ok(same_city(mashhad)).

test(rule8_same_city_within_limit) :-
    findall(R, find_routes_within_limit(mashhad, mashhad, 100, R), [Result]),
    Result == ok(same_city(mashhad)).

test(rule8_city_not_found_findall) :-
    findall(R, find_shortest_route(mashhad, tehran, R), [Result]),
    Result == error(city_not_found(tehran)).

test(rule8_city_not_found_dijkstra) :-
    findall(R, dijkstra_shortest_route(tehran, bojnurd, R), [Result]),
    Result == error(city_not_found(tehran)).

test(rule8_city_not_found_avoiding) :-
    findall(R, find_shortest_route_avoiding(mashhad, bojnurd, tehran, R), [Result]),
    Result == error(city_not_found(tehran)).

test(rule8_city_not_found_within_limit) :-
    findall(R, find_routes_within_limit(tehran, mashhad, 500, R), [Result]),
    Result == error(city_not_found(tehran)).

test(rule8_no_route_blocked_destination) :-
    findall(R, find_shortest_route_avoiding(mashhad, bojnurd, bojnurd, R), [Result]),
    Result == error(no_route_found).

test(rule8_no_route_blocked_origin) :-
    findall(R, find_shortest_route_avoiding(mashhad, bojnurd, mashhad, R), [Result]),
    Result == error(no_route_found).

test(rule8_no_route_blocked_same_city) :-
    findall(R, find_routes_avoiding(mashhad, mashhad, mashhad, R), [Result]),
    Result == error(no_route_found).

test(rule8_no_route_below_minimum_distance) :-
    findall(R, find_routes_within_limit(mashhad, bojnurd, 50, R), [Result]),
    Result == error(no_route_found).

:- end_tests(khorasan_router).
