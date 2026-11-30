:- module(route_optimizer, [
    find_shortest_route/3,
    find_routes_avoiding/4,
    find_shortest_route_avoiding/4,
    find_routes_within_limit/4
]).

:- use_module(graph_engine).

find_shortest_route(StartCity, EndCity, Result) :-
    check_cities([StartCity, EndCity], CityStatus),
    resolve_shortest_route(CityStatus, StartCity, EndCity, Result).

find_routes_avoiding(StartCity, EndCity, BlockedCity, Result) :-
    check_cities([StartCity, EndCity, BlockedCity], CityStatus),
    resolve_avoiding_routes(CityStatus, StartCity, EndCity, BlockedCity, Result).

find_shortest_route_avoiding(StartCity, EndCity, BlockedCity, Result) :-
    find_routes_avoiding(StartCity, EndCity, BlockedCity, AllResult),
    extract_first_route(AllResult, Result).

find_routes_within_limit(StartCity, EndCity, MaxDistance, Result) :-
    (   number(MaxDistance),
        MaxDistance >= 0
    ->  check_cities([StartCity, EndCity], CityStatus),
        resolve_routes_within_limit(CityStatus, StartCity, EndCity, MaxDistance, Result)
    ;   Result = error(invalid_limit)
    ).

check_cities([], ok).
check_cities([City | RestCities], Status) :-
    (   atom(City),
        city_exists(City)
    ->  check_cities(RestCities, Status)
    ;   Status = error(city_not_found(City))
    ).

resolve_shortest_route(error(Reason), _, _, error(Reason)).
resolve_shortest_route(ok, SameCity, SameCity, ok(same_city(SameCity))).
resolve_shortest_route(ok, StartCity, EndCity, Result) :-
    dif(StartCity, EndCity),
    findall(Distance-Path, find_route(StartCity, EndCity, Path, Distance), Pairs),
    format_sorted_routes(Pairs, AllResult),
    extract_first_route(AllResult, Result).

resolve_avoiding_routes(error(Reason), _, _, _, error(Reason)).
resolve_avoiding_routes(ok, StartCity, _, StartCity, error(no_route_found)).
resolve_avoiding_routes(ok, StartCity, EndCity, EndCity, error(no_route_found)) :-
    dif(StartCity, EndCity).
resolve_avoiding_routes(ok, SameCity, SameCity, BlockedCity, ok(same_city(SameCity))) :-
    dif(SameCity, BlockedCity).
resolve_avoiding_routes(ok, StartCity, EndCity, BlockedCity, Result) :-
    dif(StartCity, EndCity),
    dif(StartCity, BlockedCity),
    dif(EndCity, BlockedCity),
    findall(
        Distance-Path,
        traverse_avoiding(StartCity, EndCity, BlockedCity, [StartCity], Path, Distance),
        Pairs
    ),
    format_sorted_routes(Pairs, Result).

resolve_routes_within_limit(error(Reason), _, _, _, error(Reason)).
resolve_routes_within_limit(ok, SameCity, SameCity, _, ok(same_city(SameCity))).
resolve_routes_within_limit(ok, StartCity, EndCity, MaxDistance, Result) :-
    dif(StartCity, EndCity),
    findall(
        Distance-Path,
        traverse_within_limit(StartCity, EndCity, MaxDistance, [StartCity], 0, Path, Distance),
        Pairs
    ),
    format_sorted_routes(Pairs, Result).

traverse_avoiding(EndCity, EndCity, _, _, [EndCity], 0).
traverse_avoiding(CurrentCity, EndCity, BlockedCity, VisitedCities, [CurrentCity | RestPath], TotalDistance) :-
    dif(CurrentCity, EndCity),
    connected(CurrentCity, NextCity, StepDistance),
    dif(NextCity, BlockedCity),
    \+ memberchk(NextCity, VisitedCities),
    traverse_avoiding(NextCity, EndCity, BlockedCity, [NextCity | VisitedCities], RestPath, RemainingDistance),
    TotalDistance is StepDistance + RemainingDistance.

traverse_within_limit(EndCity, EndCity, _, _, AccumulatedDistance, [EndCity], AccumulatedDistance).
traverse_within_limit(CurrentCity, EndCity, MaxDistance, VisitedCities, AccumulatedDistance, [CurrentCity | RestPath], TotalDistance) :-
    dif(CurrentCity, EndCity),
    connected(CurrentCity, NextCity, StepDistance),
    \+ memberchk(NextCity, VisitedCities),
    NewAccumulatedDistance is AccumulatedDistance + StepDistance,
    NewAccumulatedDistance =< MaxDistance,
    traverse_within_limit(NextCity, EndCity, MaxDistance, [NextCity | VisitedCities], NewAccumulatedDistance, RestPath, TotalDistance).

format_sorted_routes([], error(no_route_found)).
format_sorted_routes(Pairs, ok(routes(SortedRoutes))) :-
    Pairs = [_ | _],
    keysort(Pairs, SortedPairs),
    pairs_to_routes(SortedPairs, SortedRoutes).

pairs_to_routes([], []).
pairs_to_routes([Distance-Path | RestPairs], [route(Path, Distance) | RestRoutes]) :-
    pairs_to_routes(RestPairs, RestRoutes).

extract_first_route(ok(routes([BestRoute | _])), ok(BestRoute)).
extract_first_route(ok(same_city(City)), ok(same_city(City))).
extract_first_route(error(Reason), error(Reason)).
