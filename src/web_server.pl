:- module(web_server, [start_server/0, start_server/1, stop_server/0, stop_server/1]).

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_json)).
:- use_module(library(http/http_files)).
:- use_module(knowledge_base).
:- use_module(graph_engine).
:- use_module(route_optimizer).
:- use_module(dijkstra).

:- http_handler(root(.), serve_index, []).
:- http_handler(root('api/graph'), handle_graph_api, []).
:- http_handler(root('api/query'), handle_query_api, []).

:- initialization(start_server, main).

start_server :-
    start_server(8080),
    wait_for_shutdown.

start_server(Port) :-
    http_server(http_dispatch, [port(Port)]),
    format('Khorasan Smart Router Web GUI running at http://localhost:~w~n', [Port]),
    flush_output.

stop_server :-
    stop_server(8080).

stop_server(Port) :-
    http_stop_server(Port, []).

wait_for_shutdown :-
    catch(thread_get_message(_), _, true).

serve_index(Request) :-
    resolve_web_index(IndexPath),
    http_reply_file(IndexPath, [unsafe(true)], Request).

resolve_web_index(IndexPath) :-
    module_property(web_server, file(ServerFile)),
    file_directory_name(ServerFile, SrcDir),
    file_directory_name(SrcDir, RootDir),
    atomic_list_concat([RootDir, '/web/index.html'], IndexPath).

handle_graph_api(_Request) :-
    findall(
        _{id: City, name: Name, province: Province, province_label: ProvinceLabel, lat: Lat, lon: Lon},
        (   city_name(City, Name),
            city_province(City, Province),
            province_label(Province, ProvinceLabel),
            city_coords(City, Lat, Lon)
        ),
        Cities
    ),
    findall(
        _{from: From, to: To, distance: Distance},
        road(From, To, Distance),
        Roads
    ),
    reply_json_dict(_{cities: Cities, roads: Roads}).

province_label(razavi_khorasan, 'Razavi Khorasan').
province_label(north_khorasan, 'North Khorasan').

handle_query_api(Request) :-
    (   read_query_params(Request, Params)
    ->  execute_query(Params, StatusCode, ResponseDict),
        reply_json_dict(ResponseDict, [status(StatusCode)])
    ;   reply_json_dict(
            _{
                status: "error",
                error_code: "invalid_request",
                message: "Request body must be valid JSON or query parameters."
            },
            [status(400)]
        )
    ).

read_query_params(Request, Params) :-
    memberchk(method(post), Request),
    catch(http_read_json_dict(Request, Payload), _, fail),
    is_dict(Payload),
    extract_dict_params(Payload, Params).
read_query_params(Request, Params) :-
    memberchk(method(get), Request),
    memberchk(search(QueryList), Request),
    extract_search_params(QueryList, Params).

extract_dict_params(Payload, params(Operation, Origin, Destination, Blocked, Limit)) :-
    get_dict_string(operation, Payload, "", Operation),
    get_dict_value(origin, Payload, "", Origin),
    get_dict_value(destination, Payload, "", Destination),
    get_dict_value(blocked, Payload, "", Blocked),
    get_dict_value(limit, Payload, "", Limit).

get_dict_string(Key, Dict, Default, Value) :-
    (   get_dict(Key, Dict, Raw),
        (atom(Raw) ; string(Raw))
    ->  normalize_space(string(Trimmed), Raw),
        string_lower(Trimmed, Value)
    ;   Value = Default
    ).

get_dict_value(Key, Dict, Default, Value) :-
    (   get_dict(Key, Dict, Raw),
        Raw \== null
    ->  Value = Raw
    ;   Value = Default
    ).

extract_search_params(QueryList, params(Operation, Origin, Destination, Blocked, Limit)) :-
    get_search_string(operation, QueryList, "", Operation),
    get_search_raw(origin, QueryList, "", Origin),
    get_search_raw(destination, QueryList, "", Destination),
    get_search_raw(blocked, QueryList, "", Blocked),
    get_search_raw(limit, QueryList, "", Limit).

get_search_string(Key, QueryList, Default, Value) :-
    (   memberchk(Key=Raw, QueryList)
    ->  normalize_space(string(Trimmed), Raw),
        string_lower(Trimmed, Value)
    ;   Value = Default
    ).

get_search_raw(Key, QueryList, Default, Value) :-
    (   memberchk(Key=Raw, QueryList)
    ->  Value = Raw
    ;   Value = Default
    ).

execute_query(params(Operation, RawOrigin, RawDestination, RawBlocked, RawLimit), StatusCode, ResponseDict) :-
    resolve_city_input(RawOrigin, Origin),
    resolve_city_input(RawDestination, Destination),
    resolve_city_input(RawBlocked, Blocked),
    parse_limit_input(RawLimit, Limit),
    run_operation(Operation, Origin, Destination, Blocked, Limit, Result),
    format_api_response(Operation, Origin, Destination, Blocked, Limit, Result, StatusCode, ResponseDict).

resolve_city_input(RawInput, CityValue) :-
    (   (atom(RawInput) ; string(RawInput)),
        normalize_space(string(Trimmed), RawInput),
        string_lower(Trimmed, LowerString),
        LowerString \== ""
    ->  (   match_city_string(LowerString, CityAtom)
        ->  CityValue = CityAtom
        ;   CityValue = Trimmed
        )
    ;   CityValue = ""
    ).

match_city_string(LowerString, CityAtom) :-
    once((
        city_exists(CityAtom),
        (   atom_string(CityAtom, LowerString)
        ;   city_name(CityAtom, DisplayName),
            string_lower(DisplayName, LowerString)
        )
    )).

parse_limit_input(RawLimit, Limit) :-
    (   number(RawLimit)
    ->  Limit = RawLimit
    ;   (atom(RawLimit) ; string(RawLimit)),
        normalize_space(string(Trimmed), RawLimit),
        Trimmed \== "",
        catch(number_string(ParsedNumber, Trimmed), _, fail)
    ->  Limit = ParsedNumber
    ;   Limit = invalid
    ).

run_operation("all_routes", Origin, Destination, _, _, Result) :-
    find_all_routes_result(Origin, Destination, Result).
run_operation("shortest_findall", Origin, Destination, _, _, Result) :-
    find_shortest_route(Origin, Destination, Result).
run_operation("shortest_dijkstra", Origin, Destination, _, _, Result) :-
    dijkstra_shortest_route(Origin, Destination, Result).
run_operation("avoid_city", Origin, Destination, Blocked, _, Result) :-
    find_routes_avoiding(Origin, Destination, Blocked, Result).
run_operation("within_limit", Origin, Destination, _, Limit, Result) :-
    find_routes_within_limit(Origin, Destination, Limit, Result).
run_operation(_, _, _, _, _, error(invalid_operation)).

find_all_routes_result(Origin, Destination, Result) :-
    (   \+ valid_city_atom(Origin)
    ->  Result = error(city_not_found(Origin))
    ;   \+ valid_city_atom(Destination)
    ->  Result = error(city_not_found(Destination))
    ;   Origin == Destination
    ->  Result = ok(same_city(Origin))
    ;   findall(Distance-Path, find_route(Origin, Destination, Path, Distance), Pairs),
        (   Pairs == []
        ->  Result = error(no_route_found)
        ;   keysort(Pairs, SortedPairs),
            pairs_to_route_terms(SortedPairs, Routes),
            Result = ok(routes(Routes))
        )
    ).

valid_city_atom(City) :-
    atom(City),
    city_exists(City).

pairs_to_route_terms([], []).
pairs_to_route_terms([Distance-Path | RestPairs], [route(Path, Distance) | RestRoutes]) :-
    pairs_to_route_terms(RestPairs, RestRoutes).

format_api_response(Operation, _, _, _, _, ok(same_city(City)), 200, Dict) :-
    city_name(City, CityName),
    format(string(Message), 'Origin and destination are the same city: ~w (0 km).', [CityName]),
    Dict = _{
        status: "ok",
        result_type: "same_city",
        error_code: "same_city",
        operation: Operation,
        city: City,
        city_name: CityName,
        distance: 0,
        routes: [_{path: [City], path_names: [CityName], distance: 0, segments: []}],
        message: Message
    }.
format_api_response(Operation, Origin, Destination, _, _, ok(route(Path, Distance)), 200, Dict) :-
    route_to_dict(route(Path, Distance), RouteDict),
    city_name(Origin, OriginName),
    city_name(Destination, DestinationName),
    format(string(Message), 'Shortest route from ~w to ~w: ~w km.', [OriginName, DestinationName, Distance]),
    Dict = _{
        status: "ok",
        result_type: "route",
        operation: Operation,
        count: 1,
        route: RouteDict,
        routes: [RouteDict],
        message: Message
    }.
format_api_response(Operation, Origin, Destination, _, _, ok(routes(Routes)), 200, Dict) :-
    map_routes_to_dicts(Routes, RouteDicts),
    length(RouteDicts, Count),
    city_name(Origin, OriginName),
    city_name(Destination, DestinationName),
    format(string(Message), 'Found ~w route(s) from ~w to ~w.', [Count, OriginName, DestinationName]),
    Dict = _{
        status: "ok",
        result_type: "routes",
        operation: Operation,
        count: Count,
        routes: RouteDicts,
        message: Message
    }.
format_api_response(_, _, _, _, _, error(city_not_found(City)), 200, Dict) :-
    format(string(Message), 'City "~w" was not found in the knowledge base.', [City]),
    Dict = _{
        status: "error",
        error_code: "city_not_found",
        city: City,
        message: Message
    }.
format_api_response(Operation, Origin, Destination, Blocked, Limit, error(no_route_found), 200, Dict) :-
    city_name(Origin, OriginName),
    city_name(Destination, DestinationName),
    no_route_message(Operation, OriginName, DestinationName, Blocked, Limit, Message),
    Dict = _{
        status: "error",
        error_code: "no_route_found",
        message: Message
    }.
format_api_response(_, _, _, _, _, error(invalid_limit), 200, Dict) :-
    Dict = _{
        status: "error",
        error_code: "invalid_limit",
        message: "Distance limit must be a non-negative number."
    }.
format_api_response(_, _, _, _, _, error(invalid_operation), 400, Dict) :-
    Dict = _{
        status: "error",
        error_code: "invalid_operation",
        message: "Unsupported operation. Use all_routes, shortest_findall, shortest_dijkstra, avoid_city, or within_limit."
    }.

no_route_message("avoid_city", OriginName, DestinationName, Blocked, _, Message) :-
    valid_city_atom(Blocked),
    city_name(Blocked, BlockedName),
    format(string(Message), 'No route found between ~w and ~w when avoiding ~w.', [OriginName, DestinationName, BlockedName]).
no_route_message("within_limit", OriginName, DestinationName, _, Limit, Message) :-
    number(Limit),
    format(string(Message), 'No route found between ~w and ~w within ~w km.', [OriginName, DestinationName, Limit]).
no_route_message(_, OriginName, DestinationName, _, _, Message) :-
    format(string(Message), 'No route found between ~w and ~w.', [OriginName, DestinationName]).

map_routes_to_dicts([], []).
map_routes_to_dicts([Route | RestRoutes], [Dict | RestDicts]) :-
    route_to_dict(Route, Dict),
    map_routes_to_dicts(RestRoutes, RestDicts).

route_to_dict(route(Path, Distance), _{path: Path, path_names: PathNames, distance: Distance, segments: Segments}) :-
    map_city_names(Path, PathNames),
    build_route_segments(Path, Segments).

map_city_names([], []).
map_city_names([City | RestCities], [Name | RestNames]) :-
    city_name(City, Name),
    map_city_names(RestCities, RestNames).

build_route_segments([], []).
build_route_segments([_], []).
build_route_segments([CityA, CityB | Rest], [_{from: CityA, to: CityB, from_name: NameA, to_name: NameB, distance: StepDist} | RestSegments]) :-
    connected(CityA, CityB, StepDist),
    city_name(CityA, NameA),
    city_name(CityB, NameB),
    build_route_segments([CityB | Rest], RestSegments).
