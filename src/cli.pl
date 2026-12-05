% Layer 4: Interactive text-based CLI menu and safe line-oriented I/O.
:- module(cli, [start_cli/0]).

:- use_module(knowledge_base).
:- use_module(graph_engine).
:- use_module(city_utils).
:- use_module(route_optimizer).
:- use_module(dijkstra).
:- use_module(astar).

% start_cli/0 prints the banner and enters the interactive menu loop.
start_cli :-
    nl,
    write('===================================================='), nl,
    write('   Khorasan Smart Intercity Router (SWI-Prolog)'), nl,
    write('===================================================='), nl,
    menu_loop.

menu_loop :-
    print_menu,
    read_normalized_line('Select an option (0-7): ', InputStatus),
    handle_menu_input(InputStatus).

print_menu :-
    nl,
    write('--- Main Menu ---'), nl,
    write('1. Find all routes between two cities'), nl,
    write('2. Find shortest route (findall / backtracking)'), nl,
    write('3. Find shortest route (Dijkstra)'), nl,
    write('4. Find route avoiding a blocked city'), nl,
    write('5. Find routes within a maximum distance'), nl,
    write('6. List all available cities'), nl,
    write('7. Find shortest route (A* / Haversine heuristic)'), nl,
    write('0. Exit'), nl.

handle_menu_input(eof) :-
    nl,
    write('Input stream closed. Exiting.'), nl.
handle_menu_input(empty) :-
    write('Empty input. Please enter a number from 0 to 7.'), nl,
    menu_loop.
handle_menu_input(text(Choice)) :-
    handle_menu_choice(Choice).

handle_menu_choice(Choice) :-
    (   Choice == "0"
    ->  write('Goodbye!'), nl
    ;   Choice == "1"
    ->  run_all_routes(Next),
        continue_or_stop(Next)
    ;   Choice == "2"
    ->  run_shortest_findall(Next),
        continue_or_stop(Next)
    ;   Choice == "3"
    ->  run_shortest_dijkstra(Next),
        continue_or_stop(Next)
    ;   Choice == "4"
    ->  run_avoid_city(Next),
        continue_or_stop(Next)
    ;   Choice == "5"
    ->  run_within_limit(Next),
        continue_or_stop(Next)
    ;   Choice == "6"
    ->  list_available_cities,
        menu_loop
    ;   Choice == "7"
    ->  run_shortest_astar(Next),
        continue_or_stop(Next)
    ;   format('Invalid option "~s". Please choose a number from 0 to 7.~n', [Choice]),
        menu_loop
    ).

continue_or_stop(eof).
continue_or_stop(continue) :-
    menu_loop.

run_all_routes(Next) :-
    prompt_two_cities(StartStatus, EndStatus),
    execute_all_routes(StartStatus, EndStatus, Next).

execute_all_routes(eof, _, eof).
execute_all_routes(empty, _, continue).
execute_all_routes(not_found, _, continue).
execute_all_routes(ok(_), eof, eof).
execute_all_routes(ok(_), empty, continue).
execute_all_routes(ok(_), not_found, continue).
execute_all_routes(ok(StartCity), ok(EndCity), continue) :-
    (   StartCity == EndCity
    ->  display_result(StartCity, EndCity, ok(same_city(StartCity)))
    ;   findall(Distance-Path, find_route(StartCity, EndCity, Path, Distance), Pairs),
        (   Pairs == []
        ->  display_result(StartCity, EndCity, error(no_route_found))
        ;   keysort(Pairs, SortedPairs),
            length(SortedPairs, Count),
            city_name(StartCity, StartName),
            city_name(EndCity, EndName),
            format('~nFound ~w route(s) from ~w to ~w:~n', [Count, StartName, EndName]),
            print_sorted_pairs(SortedPairs, 1)
        )
    ).

run_shortest_findall(Next) :-
    prompt_two_cities(StartStatus, EndStatus),
    execute_shortest_findall(StartStatus, EndStatus, Next).

execute_shortest_findall(eof, _, eof).
execute_shortest_findall(empty, _, continue).
execute_shortest_findall(not_found, _, continue).
execute_shortest_findall(ok(_), eof, eof).
execute_shortest_findall(ok(_), empty, continue).
execute_shortest_findall(ok(_), not_found, continue).
execute_shortest_findall(ok(StartCity), ok(EndCity), continue) :-
    find_shortest_route(StartCity, EndCity, Result),
    display_result(StartCity, EndCity, Result).

run_shortest_dijkstra(Next) :-
    prompt_two_cities(StartStatus, EndStatus),
    execute_shortest_dijkstra(StartStatus, EndStatus, Next).

execute_shortest_dijkstra(eof, _, eof).
execute_shortest_dijkstra(empty, _, continue).
execute_shortest_dijkstra(not_found, _, continue).
execute_shortest_dijkstra(ok(_), eof, eof).
execute_shortest_dijkstra(ok(_), empty, continue).
execute_shortest_dijkstra(ok(_), not_found, continue).
execute_shortest_dijkstra(ok(StartCity), ok(EndCity), continue) :-
    dijkstra_shortest_route(StartCity, EndCity, Result),
    display_result(StartCity, EndCity, Result).

run_shortest_astar(Next) :-
    prompt_two_cities(StartStatus, EndStatus),
    execute_shortest_astar(StartStatus, EndStatus, Next).

execute_shortest_astar(eof, _, eof).
execute_shortest_astar(empty, _, continue).
execute_shortest_astar(not_found, _, continue).
execute_shortest_astar(ok(_), eof, eof).
execute_shortest_astar(ok(_), empty, continue).
execute_shortest_astar(ok(_), not_found, continue).
execute_shortest_astar(ok(StartCity), ok(EndCity), continue) :-
    astar_shortest_route(StartCity, EndCity, Result),
    display_result(StartCity, EndCity, Result).

run_avoid_city(Next) :-
    prompt_city('Enter origin city: ', StartStatus),
    continue_avoid_with_start(StartStatus, Next).

continue_avoid_with_start(eof, eof).
continue_avoid_with_start(empty, continue).
continue_avoid_with_start(not_found, continue).
continue_avoid_with_start(ok(StartCity), Next) :-
    prompt_city('Enter destination city: ', EndStatus),
    continue_avoid_with_end(EndStatus, StartCity, Next).

continue_avoid_with_end(eof, _, eof).
continue_avoid_with_end(empty, _, continue).
continue_avoid_with_end(not_found, _, continue).
continue_avoid_with_end(ok(EndCity), StartCity, Next) :-
    prompt_city('Enter blocked city to avoid: ', BlockedStatus),
    execute_avoid_city(BlockedStatus, StartCity, EndCity, Next).

execute_avoid_city(eof, _, _, eof).
execute_avoid_city(empty, _, _, continue).
execute_avoid_city(not_found, _, _, continue).
execute_avoid_city(ok(BlockedCity), StartCity, EndCity, continue) :-
    find_routes_avoiding(StartCity, EndCity, BlockedCity, Result),
    display_avoid_result(StartCity, EndCity, BlockedCity, Result).

run_within_limit(Next) :-
    prompt_city('Enter origin city: ', StartStatus),
    continue_limit_with_start(StartStatus, Next).

continue_limit_with_start(eof, eof).
continue_limit_with_start(empty, continue).
continue_limit_with_start(not_found, continue).
continue_limit_with_start(ok(StartCity), Next) :-
    prompt_city('Enter destination city: ', EndStatus),
    continue_limit_with_end(EndStatus, StartCity, Next).

continue_limit_with_end(eof, _, eof).
continue_limit_with_end(empty, _, continue).
continue_limit_with_end(not_found, _, continue).
continue_limit_with_end(ok(EndCity), StartCity, Next) :-
    prompt_distance_limit(LimitStatus),
    execute_within_limit(LimitStatus, StartCity, EndCity, Next).

execute_within_limit(eof, _, _, eof).
execute_within_limit(empty, _, _, continue).
execute_within_limit(invalid, _, _, continue).
execute_within_limit(ok(MaxDistance), StartCity, EndCity, continue) :-
    find_routes_within_limit(StartCity, EndCity, MaxDistance, Result),
    display_result(StartCity, EndCity, Result).

list_available_cities :-
    findall(Province-DisplayName, (city_name(City, DisplayName), city_province(City, Province)), CityEntries),
    length(CityEntries, Count),
    format('~nAvailable cities (~w):~n', [Count]),
    print_city_entries(CityEntries).

print_city_entries([]).
print_city_entries([Province-DisplayName | Rest]) :-
    province_label(Province, ProvinceLabel),
    format('  - ~w (~w)~n', [DisplayName, ProvinceLabel]),
    print_city_entries(Rest).

prompt_two_cities(StartStatus, EndStatus) :-
    prompt_city('Enter origin city: ', StartStatus),
    continue_second_city(StartStatus, EndStatus).

continue_second_city(ok(_), EndStatus) :-
    prompt_city('Enter destination city: ', EndStatus).
continue_second_city(eof, eof).
continue_second_city(empty, empty).
continue_second_city(not_found, not_found).

prompt_city(PromptText, Status) :-
    read_normalized_line(PromptText, InputStatus),
    resolve_city_status(InputStatus, Status).

resolve_city_status(eof, eof) :-
    nl,
    write('Input stream closed.'), nl.
resolve_city_status(empty, empty) :-
    write('Error: City name cannot be empty.'), nl.
resolve_city_status(text(LowerString), Status) :-
    (   match_city_string(LowerString, CityAtom)
    ->  Status = ok(CityAtom)
    ;   format('Error: City "~s" was not found in the knowledge base.~n', [LowerString]),
        Status = not_found
    ).

prompt_distance_limit(Status) :-
    read_normalized_line('Enter maximum distance (km): ', InputStatus),
    resolve_limit_status(InputStatus, Status).

resolve_limit_status(eof, eof) :-
    nl,
    write('Input stream closed.'), nl.
resolve_limit_status(empty, empty) :-
    write('Error: Distance limit cannot be empty.'), nl.
resolve_limit_status(text(LowerString), Status) :-
    (   catch(number_string(MaxDistance, LowerString), _, fail)
    ->  Status = ok(MaxDistance)
    ;   format('Error: "~s" is not a valid number.~n', [LowerString]),
        Status = invalid
    ).

% Use read_line_to_string/2 instead of read/1 to avoid trailing-dot requirements and syntax errors on bad input.
read_normalized_line(PromptText, Status) :-
    write(PromptText),
    flush_output,
    read_line_to_string(user_input, RawLine),
    (   RawLine == end_of_file
    ->  Status = eof
    ;   normalize_space(string(Trimmed), RawLine),
        string_lower(Trimmed, LowerString),
        (   LowerString == ""
        ->  Status = empty
        ;   Status = text(LowerString)
        )
    ).

display_result(_, _, ok(same_city(City))) :-
    city_name(City, CityName),
    format('~nOrigin and destination are the same city: ~w (0 km).~n', [CityName]).
display_result(_, _, ok(route(Path, Distance))) :-
    format_route_names(Path, RouteText),
    format('~nShortest route: ~w (~w km)~n', [RouteText, Distance]).
display_result(StartCity, EndCity, ok(routes(Routes))) :-
    length(Routes, Count),
    city_name(StartCity, StartName),
    city_name(EndCity, EndName),
    format('~nFound ~w route(s) from ~w to ~w:~n', [Count, StartName, EndName]),
    print_routes_list(Routes, 1).
display_result(_, _, error(city_not_found(City))) :-
    format('~nError: City "~w" was not found in the knowledge base.~n', [City]).
display_result(StartCity, EndCity, error(no_route_found)) :-
    city_name(StartCity, StartName),
    city_name(EndCity, EndName),
    format('~nNo route found between ~w and ~w.~n', [StartName, EndName]).
display_result(_, _, error(invalid_limit)) :-
    nl,
    write('Error: Distance limit must be a non-negative number.'), nl.

display_avoid_result(_, _, BlockedCity, ok(same_city(City))) :-
    city_name(City, CityName),
    city_name(BlockedCity, BlockedName),
    format('~nOrigin and destination are the same city: ~w (0 km, avoiding ~w).~n', [CityName, BlockedName]).
display_avoid_result(StartCity, EndCity, BlockedCity, ok(routes([route(BestPath, BestDist) | RestRoutes]))) :-
    city_name(StartCity, StartName),
    city_name(EndCity, EndName),
    city_name(BlockedCity, BlockedName),
    format_route_names(BestPath, BestText),
    format('~nShortest route from ~w to ~w avoiding ~w:~n', [StartName, EndName, BlockedName]),
    format('  * ~w (~w km)~n', [BestText, BestDist]),
    (   RestRoutes == []
    ->  true
    ;   write('Alternative route(s):'), nl,
        print_routes_list(RestRoutes, 2)
    ).
display_avoid_result(StartCity, EndCity, BlockedCity, error(ErrorReason)) :-
    (   ErrorReason == no_route_found
    ->  city_name(StartCity, StartName),
        city_name(EndCity, EndName),
        city_name(BlockedCity, BlockedName),
        format('~nNo route found between ~w and ~w when avoiding ~w.~n', [StartName, EndName, BlockedName])
    ;   display_result(StartCity, EndCity, error(ErrorReason))
    ).

print_sorted_pairs([], _).
print_sorted_pairs([Distance-Path | Rest], Index) :-
    format_route_names(Path, RouteText),
    format('  ~w. ~w (~w km)~n', [Index, RouteText, Distance]),
    NextIndex is Index + 1,
    print_sorted_pairs(Rest, NextIndex).

print_routes_list([], _).
print_routes_list([route(Path, Distance) | Rest], Index) :-
    format_route_names(Path, RouteText),
    format('  ~w. ~w (~w km)~n', [Index, RouteText, Distance]),
    NextIndex is Index + 1,
    print_routes_list(Rest, NextIndex).

format_route_names(Path, RouteText) :-
    map_city_names(Path, Names),
    atomic_list_concat(Names, ' -> ', RouteText).
