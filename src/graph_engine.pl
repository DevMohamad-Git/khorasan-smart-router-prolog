:- module(graph_engine, [city_exists/1, connected/3, find_route/4]).

:- use_module(knowledge_base).

city_exists(City) :-
    city_name(City, _).

connected(CityA, CityB, Distance) :-
    road(CityA, CityB, Distance).
connected(CityA, CityB, Distance) :-
    road(CityB, CityA, Distance).

find_route(StartCity, EndCity, Path, TotalDistance) :-
    city_exists(StartCity),
    city_exists(EndCity),
    traverse_route(StartCity, EndCity, [StartCity], Path, TotalDistance).

traverse_route(EndCity, EndCity, _, [EndCity], 0).
traverse_route(CurrentCity, EndCity, VisitedCities, [CurrentCity | RestPath], TotalDistance) :-
    dif(CurrentCity, EndCity),
    connected(CurrentCity, NextCity, StepDistance),
    \+ memberchk(NextCity, VisitedCities),
    traverse_route(NextCity, EndCity, [NextCity | VisitedCities], RestPath, RemainingDistance),
    TotalDistance is StepDistance + RemainingDistance.
