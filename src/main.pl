% Application entrypoint that loads core modules and starts the CLI menu.
:- module(main, [main/0]).

:- use_module(knowledge_base).
:- use_module(graph_engine).
:- use_module(city_utils).
:- use_module(route_optimizer).
:- use_module(dijkstra).
:- use_module(astar).
:- use_module(cli).

:- initialization(main, main).

% main/0 launches the interactive router CLI.
main :-
    start_cli.
