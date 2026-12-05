% Layer 3.5: Dijkstra / Uniform-Cost Search shortest-path solver over graph_engine.
:- module(dijkstra, [dijkstra_shortest_route/3]).

:- use_module(graph_engine).

% dijkstra_shortest_route(+StartCity, +EndCity, -Result) computes the shortest route using Uniform-Cost Search.
dijkstra_shortest_route(StartCity, EndCity, Result) :-
    check_cities([StartCity, EndCity], CityStatus),
    resolve_dijkstra(CityStatus, StartCity, EndCity, Result).

resolve_dijkstra(error(Reason), _, _, error(Reason)).
resolve_dijkstra(ok, StartCity, EndCity, Result) :-
    (   StartCity == EndCity
    ->  Result = ok(same_city(StartCity))
    ;   % Wrap City and ReversedPath in state/2 because '-' is left-associative; Distance-state(...) ensures keysort/2 compares only Distance.
        dijkstra_search([0-state(StartCity, [StartCity])], [], EndCity, Result)
    ).

dijkstra_search([], _, _, error(no_route_found)).
dijkstra_search([Distance-state(CurrentCity, ReversedPath) | RestQueue], VisitedCities, EndCity, Result) :-
    (   CurrentCity == EndCity
    ->  reverse(ReversedPath, Path),
        Result = ok(route(Path, Distance))
    ;   % Lazy deletion: skip already-settled cities instead of implementing decrease-key or mutable state.
        memberchk(CurrentCity, VisitedCities)
    ->  dijkstra_search(RestQueue, VisitedCities, EndCity, Result)
    ;   expand_node(CurrentCity, Distance, ReversedPath, RestQueue, VisitedCities, NextQueue),
        dijkstra_search(NextQueue, [CurrentCity | VisitedCities], EndCity, Result)
    ).

expand_node(CurrentCity, Distance, ReversedPath, RestQueue, VisitedCities, NextQueue) :-
    findall(
        NewDistance-state(NextCity, [NextCity | ReversedPath]),
        (   connected(CurrentCity, NextCity, StepDistance),
            \+ memberchk(NextCity, VisitedCities),
            NewDistance is Distance + StepDistance
        ),
        NeighborStates
    ),
    append(RestQueue, NeighborStates, UnsortedQueue),
    keysort(UnsortedQueue, NextQueue).
