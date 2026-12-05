% Layer 2: Bidirectional road lookup, city list validation, and cycle-safe recursive graph traversal.
:- module(graph_engine, [city_exists/1, check_cities/2, connected/3, find_route/4]).

:- use_module(knowledge_base).

% city_exists(?City) succeeds if City is a registered city atom in the knowledge base.
city_exists(City) :-
    city_name(City, _).

% check_cities(+Cities, -Status) validates a list of city atoms and returns ok or error(city_not_found(City)).
check_cities([], ok).
check_cities([City | RestCities], Status) :-
    (   atom(City),
        city_exists(City)
    ->  check_cities(RestCities, Status)
    ;   Status = error(city_not_found(City))
    ).

% connected(?CityA, ?CityB, ?Distance) exposes road/3 facts symmetrically in both directions.
connected(CityA, CityB, Distance) :-
    road(CityA, CityB, Distance).
connected(CityA, CityB, Distance) :-
    road(CityB, CityA, Distance).

% find_route(+StartCity, +EndCity, -Path, -TotalDistance) enumerates simple acyclic paths and distances.
find_route(StartCity, EndCity, Path, TotalDistance) :-
    city_exists(StartCity),
    city_exists(EndCity),
    traverse_route(StartCity, EndCity, [StartCity], Path, TotalDistance).

traverse_route(EndCity, EndCity, _, [EndCity], 0).
traverse_route(CurrentCity, EndCity, VisitedCities, [CurrentCity | RestPath], TotalDistance) :-
    % Use dif/2 instead of \= or ! so inequality remains declarative for unbound terms and stops past-target expansion without cutting backtracking.
    dif(CurrentCity, EndCity),
    connected(CurrentCity, NextCity, StepDistance),
    % Use \+ memberchk/2 for a deterministic cycle check on the stack-local VisitedCities list without extra choice points.
    \+ memberchk(NextCity, VisitedCities),
    traverse_route(NextCity, EndCity, [NextCity | VisitedCities], RestPath, RemainingDistance),
    TotalDistance is StepDistance + RemainingDistance.
