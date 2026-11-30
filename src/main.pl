:- module(main, [main/0]).

:- use_module(knowledge_base).
:- use_module(graph_engine).
:- use_module(route_optimizer).
:- use_module(dijkstra).
:- use_module(cli).

:- initialization(main, main).

main :-
    start_cli.
