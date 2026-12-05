% plunit suite testing web_server:execute_query/3 directly without starting an HTTP server.
:- use_module(library(plunit)).
:- use_module('../src/web_server').

:- begin_tests(web_api).

test(op_all_routes) :-
    execute_query(params("all_routes", "mashhad", "bojnurd", "", ""), StatusCode, Dict),
    StatusCode == 200,
    Dict.status == "ok",
    Dict.result_type == "routes",
    Dict.operation == "all_routes",
    Dict.count == 14,
    Dict.routes = [FirstRoute | _],
    FirstRoute.distance == 263.

test(op_shortest_findall) :-
    execute_query(params("shortest_findall", "mashhad", "bojnurd", "", ""), StatusCode, Dict),
    StatusCode == 200,
    Dict.status == "ok",
    Dict.result_type == "route",
    Dict.operation == "shortest_findall",
    Dict.route.distance == 263,
    Dict.route.path == [mashhad, chenaran, quchan, shirvan, bojnurd].

test(op_shortest_dijkstra) :-
    execute_query(params("shortest_dijkstra", "mashhad", "bojnurd", "", ""), StatusCode, Dict),
    StatusCode == 200,
    Dict.status == "ok",
    Dict.result_type == "route",
    Dict.operation == "shortest_dijkstra",
    Dict.route.distance == 263,
    Dict.route.path == [mashhad, chenaran, quchan, shirvan, bojnurd].

test(op_shortest_astar) :-
    execute_query(params("shortest_astar", "mashhad", "bojnurd", "", ""), StatusCode, Dict),
    StatusCode == 200,
    Dict.status == "ok",
    Dict.result_type == "route",
    Dict.operation == "shortest_astar",
    Dict.route.distance == 263,
    Dict.route.path == [mashhad, chenaran, quchan, shirvan, bojnurd].

test(op_avoid_city) :-
    execute_query(params("avoid_city", "mashhad", "bojnurd", "quchan", ""), StatusCode, Dict),
    StatusCode == 200,
    Dict.status == "ok",
    Dict.result_type == "routes",
    Dict.operation == "avoid_city",
    Dict.count == 2,
    Dict.routes = [BestRoute | _],
    BestRoute.distance == 429,
    BestRoute.path == [mashhad, neyshabur, sabzevar, esfarayen, bojnurd].

test(op_within_limit) :-
    execute_query(params("within_limit", "mashhad", "bojnurd", "", 300), StatusCode, Dict),
    StatusCode == 200,
    Dict.status == "ok",
    Dict.result_type == "routes",
    Dict.operation == "within_limit",
    Dict.count == 2.

test(error_city_not_found) :-
    execute_query(params("shortest_astar", "tehran", "bojnurd", "", ""), StatusCode, Dict),
    StatusCode == 200,
    Dict.status == "error",
    Dict.error_code == "city_not_found",
    Dict.city == "tehran".

test(error_no_route_found_blocked) :-
    execute_query(params("avoid_city", "mashhad", "bojnurd", "bojnurd", ""), StatusCode, Dict),
    StatusCode == 200,
    Dict.status == "error",
    Dict.error_code == "no_route_found".

test(error_no_route_found_within_limit) :-
    execute_query(params("within_limit", "mashhad", "bojnurd", "", 50), StatusCode, Dict),
    StatusCode == 200,
    Dict.status == "error",
    Dict.error_code == "no_route_found".

test(same_city_boundary) :-
    execute_query(params("shortest_astar", "mashhad", "mashhad", "", ""), StatusCode, Dict),
    StatusCode == 200,
    Dict.status == "ok",
    Dict.result_type == "same_city",
    Dict.error_code == "same_city",
    Dict.city == mashhad,
    Dict.distance == 0.

test(error_invalid_limit_negative_and_non_numeric) :-
    execute_query(params("within_limit", "mashhad", "bojnurd", "", -10), S1, D1),
    S1 == 200,
    D1.status == "error",
    D1.error_code == "invalid_limit",
    execute_query(params("within_limit", "mashhad", "bojnurd", "", "abc"), S2, D2),
    S2 == 200,
    D2.status == "error",
    D2.error_code == "invalid_limit".

test(error_invalid_operation) :-
    execute_query(params("unknown_op", "mashhad", "bojnurd", "", ""), StatusCode, Dict),
    StatusCode == 400,
    Dict.status == "error",
    Dict.error_code == "invalid_operation".

test(input_whitespace_and_case_normalization) :-
    execute_query(params("  SHORTEST_ASTAR  ", "  Torbat-e Heydarieh  ", "  BOJNURD  ", "", ""), StatusCode, Dict),
    StatusCode == 200,
    Dict.status == "ok",
    Dict.operation == "shortest_astar",
    Dict.route.distance == 423,
    Dict.route.path_names == ['Torbat-e Heydarieh', 'Mashhad', 'Chenaran', 'Quchan', 'Shirvan', 'Bojnurd'].

test(nonexistent_city_does_not_intern_atom) :-
    % Compare via string literals so the probe string is never interned as a Prolog atom by reading this test file.
    ProbeRaw = "  Nonexistent_City_Probe_9999  ",
    ProbeTrimmed = "Nonexistent_City_Probe_9999",
    ProbeLower = "nonexistent_city_probe_9999",
    forall(
        current_atom(A),
        (   atom_string(A, S),
            S \== ProbeTrimmed,
            S \== ProbeLower
        )
    ),
    execute_query(params("shortest_dijkstra", ProbeRaw, "bojnurd", "", ""), StatusCode, Dict),
    StatusCode == 200,
    Dict.status == "error",
    Dict.error_code == "city_not_found",
    Dict.city == ProbeTrimmed,
    forall(
        current_atom(A),
        (   atom_string(A, S),
            S \== ProbeTrimmed,
            S \== ProbeLower
        )
    ).

:- end_tests(web_api).
