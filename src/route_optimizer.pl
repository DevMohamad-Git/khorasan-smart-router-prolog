% Layer 3: Route optimization, blocked-city detouring, and early-pruned distance-limit search.
:- module(route_optimizer, [
    find_shortest_route/3,
    find_routes_avoiding/4,
    find_shortest_route_avoiding/4,
    find_routes_within_limit/4
]).

:- use_module(graph_engine).
:- use_module(city_utils).

% find_shortest_route(+StartCity, +EndCity, -Result) returns ok(route(Path, Distance)), ok(same_city(C)), or error(...).
find_shortest_route(StartCity, EndCity, Result) :-
    check_cities([StartCity, EndCity], CityStatus),
    resolve_shortest_route(CityStatus, StartCity, EndCity, Result).

% find_routes_avoiding(+StartCity, +EndCity, +BlockedCity, -Result) returns all sorted routes bypassing BlockedCity.
find_routes_avoiding(StartCity, EndCity, BlockedCity, Result) :-
    check_cities([StartCity, EndCity, BlockedCity], CityStatus),
    resolve_avoiding_routes(CityStatus, StartCity, EndCity, BlockedCity, Result).

% find_shortest_route_avoiding(+StartCity, +EndCity, +BlockedCity, -Result) returns the shortest route bypassing BlockedCity.
find_shortest_route_avoiding(StartCity, EndCity, BlockedCity, Result) :-
    find_routes_avoiding(StartCity, EndCity, BlockedCity, AllResult),
    extract_first_route(AllResult, Result).

% find_routes_within_limit(+StartCity, +EndCity, +MaxDistance, -Result) returns sorted routes with total distance =< MaxDistance.
find_routes_within_limit(StartCity, EndCity, MaxDistance, Result) :-
    (   number(MaxDistance),
        MaxDistance >= 0
    ->  check_cities([StartCity, EndCity], CityStatus),
        resolve_routes_within_limit(CityStatus, StartCity, EndCity, MaxDistance, Result)
    ;   Result = error(invalid_limit)
    ).

resolve_shortest_route(error(Reason), _, _, error(Reason)).
resolve_shortest_route(ok, StartCity, EndCity, Result) :-
    (   StartCity == EndCity
    ->  Result = ok(same_city(StartCity))
    ;   findall(Distance-Path, find_route(StartCity, EndCity, Path, Distance), Pairs),
        format_sorted_routes(Pairs, AllResult),
        extract_first_route(AllResult, Result)
    ).

resolve_avoiding_routes(error(Reason), _, _, _, error(Reason)).
resolve_avoiding_routes(ok, StartCity, EndCity, BlockedCity, Result) :-
    (   (StartCity == BlockedCity ; EndCity == BlockedCity)
    ->  Result = error(no_route_found)
    ;   StartCity == EndCity
    ->  Result = ok(same_city(StartCity))
    ;   findall(
            Distance-Path,
            traverse_avoiding(StartCity, EndCity, BlockedCity, [StartCity], Path, Distance),
            Pairs
        ),
        format_sorted_routes(Pairs, Result)
    ).

resolve_routes_within_limit(error(Reason), _, _, _, error(Reason)).
resolve_routes_within_limit(ok, StartCity, EndCity, MaxDistance, Result) :-
    (   StartCity == EndCity
    ->  Result = ok(same_city(StartCity))
    ;   findall(
            Distance-Path,
            traverse_within_limit(StartCity, EndCity, MaxDistance, [StartCity], 0, Path, Distance),
            Pairs
        ),
        format_sorted_routes(Pairs, Result)
    ).

traverse_avoiding(EndCity, EndCity, _, _, [EndCity], 0).
traverse_avoiding(CurrentCity, EndCity, BlockedCity, VisitedCities, [CurrentCity | RestPath], TotalDistance) :-
    dif(CurrentCity, EndCity),
    connected(CurrentCity, NextCity, StepDistance),
    % Prune BlockedCity during traversal via dif/2 rather than post-filtering complete paths.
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
    % Prune inside traversal as soon as budget is exceeded instead of generating all routes and filtering afterward.
    NewAccumulatedDistance =< MaxDistance,
    traverse_within_limit(NextCity, EndCity, MaxDistance, [NextCity | VisitedCities], NewAccumulatedDistance, RestPath, TotalDistance).

format_sorted_routes([], error(no_route_found)).
format_sorted_routes([First | Rest], ok(routes(SortedRoutes))) :-
    % keysort/2 orders only by the numeric Distance key and preserves equal-distance routes (unlike sort/2).
    keysort([First | Rest], SortedPairs),
    pairs_to_routes(SortedPairs, SortedRoutes).

extract_first_route(ok(routes([BestRoute | _])), ok(BestRoute)).
extract_first_route(ok(same_city(City)), ok(same_city(City))).
extract_first_route(error(Reason), error(Reason)).
