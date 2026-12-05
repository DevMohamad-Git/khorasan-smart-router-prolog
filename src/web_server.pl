% Layer 4: SWI-Prolog HTTP server and JSON API serving the web GUI and routing queries.
:- module(web_server, [start_server/0, start_server/1, stop_server/0, stop_server/1, execute_query/3]).

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_json)).
:- use_module(library(http/http_files)).
:- use_module(knowledge_base).
:- use_module(graph_engine).
:- use_module(city_utils).
:- use_module(route_optimizer).
:- use_module(dijkstra).
:- use_module(astar).

:- http_handler(root(.), serve_index, []).
:- http_handler(root('api/graph'), handle_graph_api, []).
:- http_handler(root('api/query'), handle_query_api, []).

% Start the HTTP server only when web_server.pl is launched directly, not when imported by test suites.
:- initialization(start_server_if_main, main).

start_server_if_main :-
    current_prolog_flag(os_argv, Argv),
    (   member(Arg, Argv),
        (   sub_string(Arg, _, _, 0, "web_server.pl")
        ;   sub_string(Arg, _, _, 0, "web_server")
        )
    ->  start_server
    ;   true
    ).

% start_server/0 starts the HTTP server on default port 8080 and blocks until shutdown.
start_server :-
    start_server(8080),
    wait_for_shutdown.

% start_server(+Port) starts the HTTP server on Port and prints the local URL.
start_server(Port) :-
    http_server(http_dispatch, [port(Port)]),
    format('Khorasan Smart Router Web GUI running at http://localhost:~w~n', [Port]),
    flush_output.

% stop_server/0 stops the HTTP server running on default port 8080.
stop_server :-
    stop_server(8080).

% stop_server(+Port) stops the HTTP server running on Port.
stop_server(Port) :-
    http_stop_server(Port, []).

% Keep main thread alive under initialization(start_server, main) without busy polling.
wait_for_shutdown :-
    catch(thread_get_message(_), _, true).

serve_index(Request) :-
    resolve_web_index(IndexPath),
    http_reply_file(IndexPath, [unsafe(true)], Request).

% Resolve web/index.html relative to this module file so launch directory does not matter and no global state is needed.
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
    (   memberchk(method(post), Request)
    ->  catch(http_read_json_dict(Request, Payload), _, fail),
        is_dict(Payload),
        extract_dict_params(Payload, Params)
    ;   memberchk(method(get), Request),
        memberchk(search(QueryList), Request),
        extract_search_params(QueryList, Params)
    ).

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

% execute_query(+Params, -StatusCode, -ResponseDict) executes a routing query without HTTP transport.
execute_query(params(RawOperation, RawOrigin, RawDestination, RawBlocked, RawLimit), StatusCode, ResponseDict) :-
    normalize_operation(RawOperation, Operation),
    resolve_city_input(RawOrigin, Origin),
    resolve_city_input(RawDestination, Destination),
    resolve_city_input(RawBlocked, Blocked),
    parse_limit_input(RawLimit, Limit),
    run_operation(Operation, Origin, Destination, Blocked, Limit, Result),
    format_api_response(Operation, Origin, Destination, Blocked, Limit, Result, StatusCode, ResponseDict).

normalize_operation(RawOperation, Operation) :-
    (   (atom(RawOperation) ; string(RawOperation))
    ->  normalize_space(string(Trimmed), RawOperation),
        string_lower(Trimmed, Operation)
    ;   Operation = ""
    ).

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

run_operation(Operation, Origin, Destination, Blocked, Limit, Result) :-
    (   execute_supported_operation(Operation, Origin, Destination, Blocked, Limit, OpResult)
    ->  Result = OpResult
    ;   Result = error(invalid_operation)
    ).

execute_supported_operation("all_routes", Origin, Destination, _, _, Result) :-
    find_all_routes_result(Origin, Destination, Result).
execute_supported_operation("shortest_findall", Origin, Destination, _, _, Result) :-
    find_shortest_route(Origin, Destination, Result).
execute_supported_operation("shortest_dijkstra", Origin, Destination, _, _, Result) :-
    dijkstra_shortest_route(Origin, Destination, Result).
execute_supported_operation("shortest_astar", Origin, Destination, _, _, Result) :-
    astar_shortest_route(Origin, Destination, Result).
execute_supported_operation("avoid_city", Origin, Destination, Blocked, _, Result) :-
    find_routes_avoiding(Origin, Destination, Blocked, Result).
execute_supported_operation("within_limit", Origin, Destination, _, Limit, Result) :-
    find_routes_within_limit(Origin, Destination, Limit, Result).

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
            pairs_to_routes(SortedPairs, Routes),
            Result = ok(routes(Routes))
        )
    ).

valid_city_atom(City) :-
    atom(City),
    city_exists(City).

format_api_response(Operation, Origin, Destination, _, _, ok(Payload), 200, Dict) :-
    format_ok_response(Payload, Operation, Origin, Destination, Dict).
format_api_response(Operation, Origin, Destination, Blocked, Limit, error(Reason), StatusCode, Dict) :-
    format_error_response(Reason, Operation, Origin, Destination, Blocked, Limit, StatusCode, Dict).

format_ok_response(same_city(City), Operation, _, _, Dict) :-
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
format_ok_response(route(Path, Distance), Operation, Origin, Destination, Dict) :-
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
format_ok_response(routes(Routes), Operation, Origin, Destination, Dict) :-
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

format_error_response(city_not_found(City), _, _, _, _, _, 200, Dict) :-
    format(string(Message), 'City "~w" was not found in the knowledge base.', [City]),
    Dict = _{
        status: "error",
        error_code: "city_not_found",
        city: City,
        message: Message
    }.
format_error_response(no_route_found, Operation, Origin, Destination, Blocked, Limit, 200, Dict) :-
    city_name(Origin, OriginName),
    city_name(Destination, DestinationName),
    no_route_message(Operation, OriginName, DestinationName, Blocked, Limit, Message),
    Dict = _{
        status: "error",
        error_code: "no_route_found",
        message: Message
    }.
format_error_response(invalid_limit, _, _, _, _, _, 200, Dict) :-
    Dict = _{
        status: "error",
        error_code: "invalid_limit",
        message: "Distance limit must be a non-negative number."
    }.
format_error_response(invalid_operation, _, _, _, _, _, 400, Dict) :-
    Dict = _{
        status: "error",
        error_code: "invalid_operation",
        message: "Unsupported operation. Use all_routes, shortest_findall, shortest_dijkstra, shortest_astar, avoid_city, or within_limit."
    }.

no_route_message(Operation, OriginName, DestinationName, Blocked, Limit, Message) :-
    (   Operation == "avoid_city",
        valid_city_atom(Blocked)
    ->  city_name(Blocked, BlockedName),
        format(string(Message), 'No route found between ~w and ~w when avoiding ~w.', [OriginName, DestinationName, BlockedName])
    ;   Operation == "within_limit",
        number(Limit)
    ->  format(string(Message), 'No route found between ~w and ~w within ~w km.', [OriginName, DestinationName, Limit])
    ;   format(string(Message), 'No route found between ~w and ~w.', [OriginName, DestinationName])
    ).

map_routes_to_dicts([], []).
map_routes_to_dicts([Route | RestRoutes], [Dict | RestDicts]) :-
    route_to_dict(Route, Dict),
    map_routes_to_dicts(RestRoutes, RestDicts).

route_to_dict(route(Path, Distance), _{path: Path, path_names: PathNames, distance: Distance, segments: Segments}) :-
    map_city_names(Path, PathNames),
    build_route_segments(Path, Segments).

build_route_segments([], []).
build_route_segments([_], []).
build_route_segments([CityA, CityB | Rest], [_{from: CityA, to: CityB, from_name: NameA, to_name: NameB, distance: StepDist} | RestSegments]) :-
    once(connected(CityA, CityB, StepDist)),
    city_name(CityA, NameA),
    city_name(CityB, NameB),
    build_route_segments([CityB | Rest], RestSegments).
