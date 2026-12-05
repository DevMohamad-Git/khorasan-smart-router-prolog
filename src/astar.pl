% Layer 3.5: A* heuristic shortest-path solver using Haversine straight-line distance over city_coords/3.
:- module(astar, [astar_shortest_route/3, haversine_km/3]).

:- use_module(graph_engine).
:- use_module(knowledge_base).

% astar_shortest_route(+StartCity, +EndCity, -Result) computes the shortest route using A* search.
astar_shortest_route(StartCity, EndCity, Result) :-
    check_cities([StartCity, EndCity], CityStatus),
    resolve_astar(CityStatus, StartCity, EndCity, Result).

% haversine_km(+CityA, +CityB, -DistanceKm) computes the great-circle straight-line distance in km.
haversine_km(CityA, CityB, DistanceKm) :-
    (   CityA == CityB
    ->  DistanceKm = 0.0
    ;   city_coords(CityA, Lat1, Lon1),
        city_coords(CityB, Lat2, Lon2),
        Rad is pi / 180,
        DLat is (Lat2 - Lat1) * Rad,
        DLon is (Lon2 - Lon1) * Rad,
        RLat1 is Lat1 * Rad,
        RLat2 is Lat2 * Rad,
        SinHalfLat is sin(DLat / 2),
        SinHalfLon is sin(DLon / 2),
        Hav is SinHalfLat * SinHalfLat + cos(RLat1) * cos(RLat2) * SinHalfLon * SinHalfLon,
        ClampedHav is min(1.0, max(0.0, Hav)),
        CentralAngle is 2 * atan2(sqrt(ClampedHav), sqrt(1.0 - ClampedHav)),
        DistanceKm is 6371.0 * CentralAngle
    ).

resolve_astar(error(Reason), _, _, error(Reason)).
resolve_astar(ok, StartCity, EndCity, Result) :-
    (   StartCity == EndCity
    ->  Result = ok(same_city(StartCity))
    ;   haversine_km(StartCity, EndCity, H0),
        % Wrap GScore, City, and ReversedPath in state/3 because '-' is left-associative;
        % FScore-state(...) ensures keysort/2 orders strictly by f(n) = g(n) + h(n).
        astar_search([H0-state(0, StartCity, [StartCity])], [], EndCity, Result)
    ).

astar_search([], _, _, error(no_route_found)).
astar_search([_-state(GScore, CurrentCity, ReversedPath) | RestQueue], VisitedCities, EndCity, Result) :-
    (   CurrentCity == EndCity
    ->  reverse(ReversedPath, Path),
        Result = ok(route(Path, GScore))
    ;   % Lazy deletion: skip already-settled cities because the Haversine heuristic is consistent (monotonic).
        memberchk(CurrentCity, VisitedCities)
    ->  astar_search(RestQueue, VisitedCities, EndCity, Result)
    ;   expand_node(CurrentCity, GScore, ReversedPath, RestQueue, VisitedCities, EndCity, NextQueue),
        astar_search(NextQueue, [CurrentCity | VisitedCities], EndCity, Result)
    ).

expand_node(CurrentCity, GScore, ReversedPath, RestQueue, VisitedCities, EndCity, NextQueue) :-
    findall(
        NewF-state(NewG, NextCity, [NextCity | ReversedPath]),
        (   connected(CurrentCity, NextCity, StepDistance),
            \+ memberchk(NextCity, VisitedCities),
            NewG is GScore + StepDistance,
            haversine_km(NextCity, EndCity, H),
            NewF is NewG + H
        ),
        NeighborStates
    ),
    append(RestQueue, NeighborStates, UnsortedQueue),
    keysort(UnsortedQueue, NextQueue).
