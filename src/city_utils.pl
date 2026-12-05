% Shared city matching, display-name mapping, province labeling, and route-pair formatting utilities.
:- module(city_utils, [
    match_city_string/2,
    province_label/2,
    map_city_names/2,
    pairs_to_routes/2
]).

:- use_module(knowledge_base).

% match_city_string(+LowerString, -CityAtom) resolves a lowercase city ID or display name to its registered atom.
match_city_string(LowerString, CityAtom) :-
    % Convert existing city_name/2 atoms/names to strings rather than passing LowerString into atom_string/2,
    % so unknown user strings never intern new Prolog atoms.
    once((
        city_name(CityAtom, DisplayName),
        (   atom_string(CityAtom, CityIdString),
            CityIdString == LowerString
        ;   string_lower(DisplayName, DisplayLower),
            DisplayLower == LowerString
        )
    )).

% province_label(+ProvinceAtom, -DisplayLabel) maps internal province atoms to readable English labels.
province_label(razavi_khorasan, 'Razavi Khorasan').
province_label(north_khorasan, 'North Khorasan').

% map_city_names(+CityAtoms, -DisplayNames) converts a list of city atoms to display names.
map_city_names([], []).
map_city_names([City | RestCities], [Name | RestNames]) :-
    city_name(City, Name),
    map_city_names(RestCities, RestNames).

% pairs_to_routes(+DistancePathPairs, -Routes) converts Distance-Path pairs into route(Path, Distance) terms.
pairs_to_routes([], []).
pairs_to_routes([Distance-Path | RestPairs], [route(Path, Distance) | RestRoutes]) :-
    pairs_to_routes(RestPairs, RestRoutes).
