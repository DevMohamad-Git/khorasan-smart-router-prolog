:- module(dijkstra, [dijkstra_shortest_route/3]).

:- use_module(graph_engine).

dijkstra_shortest_route(StartCity, EndCity, Result) :-
    check_cities([StartCity, EndCity], CityStatus),
    resolve_dijkstra(CityStatus, StartCity, EndCity, Result).

check_cities([], ok).
check_cities([City | RestCities], Status) :-
    (   atom(City),
        city_exists(City)
    ->  check_cities(RestCities, Status)
    ;   Status = error(city_not_found(City))
    ).

resolve_dijkstra(error(Reason), _, _, error(Reason)).
resolve_dijkstra(ok, SameCity, SameCity, ok(same_city(SameCity))).
resolve_dijkstra(ok, StartCity, EndCity, Result) :-
    dif(StartCity, EndCity),
    dijkstra_search([0-state(StartCity, [StartCity])], [], EndCity, Result).

dijkstra_search([], _, _, error(no_route_found)).
dijkstra_search([Distance-state(EndCity, ReversedPath) | _], _, EndCity, ok(route(Path, Distance))) :-
    reverse(ReversedPath, Path).
dijkstra_search([Distance-state(CurrentCity, ReversedPath) | RestQueue], VisitedCities, EndCity, Result) :-
    dif(CurrentCity, EndCity),
    (   memberchk(CurrentCity, VisitedCities)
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
