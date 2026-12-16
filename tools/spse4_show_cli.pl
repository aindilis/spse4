/*  tools/spse4_show_cli.pl -- print microtheories (the spse4-show command).

    spse4-show (--mysql=DSN | --load=FILE ...) [MT ...]
               [--format=prolog|facts|json|text] [--status=S1,S2,...]
               [--goal=TASK] [--ready] [--packs=installed] [--help]

    With no MT, lists the microtheories.  With one or more, prints their
    tasks and edges.  Reads only: nothing is written to the store, and
    --load and --mysql cannot be combined (a seed run against MySQL
    would write to it).

    Formats:
      prolog  (default) one term per line, in the shape of the API calls
              that create them, so the output can be read back:
                  microtheory(Mt, [specializes=Parents, tasks=N]).
                  task(Mt, Id, [Key=Value, ...]).        % task_create/3
                  edge(Mt, From, Kind, To, [Key=Value]). % edge_assert/5
      facts   the stored facts themselves, as ist(Mt, Fact).
      json    one JSON document: {"microtheories": [...]}.
      text    for reading: tasks grouped by status, edges, ready tasks.

    The packs are found next to this script, as for spse4-server.
*/
:- initialization(main, main).

:- use_module(library(main)).
:- use_module(library(option)).
:- use_module(library(lists)).
:- use_module(library(apply)).
:- use_module(library(pairs)).
:- use_module(library(pprint)).
:- use_module(library(http/json)).

mysql_store_dir('/usr/share/prolog-mysql-store/prolog').

add_mysql_store_dir :-
    mysql_store_dir(Dir),
    (   exists_directory(Dir)
    ->  assertz(user:file_search_path(library, Dir))
    ;   true
    ).

use_pack_dir(installed, _, _, Name) :-
    absolute_file_name(pack(Name), _, [file_type(directory), file_errors(fail)]),
    !.
use_pack_dir(_, Root, P, _Name) :-
    atomic_list_concat([Root, '/', P, '/prolog'], Dir),
    (   exists_directory(Dir)
    ->  asserta(user:file_search_path(library, Dir))
    ;   true
    ).

:- prolog_load_context(directory, Here),
   atomic_list_concat([Here, '/..'], Root0),
   absolute_file_name(Root0, Root, [file_type(directory)]),
   current_prolog_flag(argv, Argv),
   ( memberchk('--packs=installed', Argv) -> Pref = installed ; Pref = bundled ),
   forall(member(P-Name, ['pack-allen'-allen, 'pack-mt-store'-mt_store,
                          'pack-spse4-core'-spse4_core,
                          'pack-spse4-scheduler'-spse4_scheduler]),
          use_pack_dir(Pref, Root, P, Name)),
   add_mysql_store_dir.

:- use_module(library(mt_store)).
:- use_module(library(spse4_core)).
:- use_module(library(spse4_scheduler)).

:- dynamic failed_/0.

main(Argv) :-
    argv_options(Argv, Positional, Opts),
    (   option(help(true), Opts) -> usage, halt(0) ; true ),
    option(format(Fmt0), Opts, prolog),
    atom_string(Fmt, Fmt0),
    (   memberchk(Fmt, [prolog, facts, json, text])
    ->  true
    ;   die("Unknown --format=~w (use prolog, facts, json or text)", [Fmt])
    ),
    open_source(Opts),
    maplist(to_atom, Positional, Mts),
    show(Fmt, Mts, Opts),
    (   failed_ -> halt(1) ; halt(0) ).

to_atom(X, A) :- format(atom(A), "~w", [X]).

die(Fmt, Args) :-
    format(user_error, Fmt, Args), nl(user_error),
    halt(2).

usage :-
    format("Usage: spse4-show (--mysql=DSN | --load=FILE ...) [MT ...] [options]~n~n"),
    format("With no MT, list the microtheories; otherwise print each one.~n"),
    format("Reads only; never writes to the store.~n~n"),
    format("  --mysql=DSN       read from MySQL/MariaDB (the DSN given to spse4-server)~n"),
    format("  --load=FILE       read a seed file into memory instead (repeatable)~n"),
    format("  --format=F        prolog (default), facts, json or text~n"),
    format("  --status=S1,S2    only tasks with these statuses (edges between them)~n"),
    format("  --goal=TASK       add the critical path to TASK~n"),
    format("  --ready           add the tasks that are ready to start~n"),
    format("  --packs=installed use pack_install'ed packs if present~n~n"),
    format("Examples:~n"),
    format("  spse4-show --mysql=spse4~n"),
    format("  spse4-show --mysql=spse4 data_diode > data_diode.pl~n"),
    format("  spse4-show --mysql=spse4 data_diode --format=text --status=open,in_progress~n").

% ---------------------------------------------------------------------
% Where the data comes from
% ---------------------------------------------------------------------

open_source(Opts) :-
    findall(F, member(load(F), Opts), Files),
    (   option(mysql(DSN0), Opts)
    ->  (   Files \== []
        ->  die("Give either --mysql or --load, not both: loading a seed into MySQL would change it.", [])
        ;   true
        ),
        atom_string(DSN, DSN0),
        open_mysql(DSN)
    ;   Files \== []
    ->  maplist(load_seed, Files)
    ;   die("Say where to read from: --mysql=DSN or --load=FILE (see --help).", [])
    ).

open_mysql(DSN) :-
    (   catch(use_module(library(mt_store_mysql)), E, true), nonvar(E)
    ->  die("Cannot load the MySQL backend: ~q~nIs prolog-mysql-store installed?", [E])
    ;   true
    ),
    quietly_(catch(mt_store_mysql:mt_store_mysql_init([connection_id(DSN)]), E2, true)),
    (   nonvar(E2)
    ->  die("Cannot use MySQL DSN '~w': ~q", [DSN, E2])
    ;   mt_store:backend_register(mt_store_mysql)
    ).

load_seed(F) :-
    (   exists_file(F) -> true ; die("No such file: ~w", [F]) ),
    quietly_(consult(F)),
    (   current_predicate(user:spse4_seed/0)
    ->  quietly_(user:spse4_seed)
    ;   true
    ).

%   quietly_(:Goal)
%   Run Goal with anything it prints moved to stderr, so stdout carries
%   only the output asked for (and can be redirected to a file).
quietly_(Goal) :-
    with_output_to(string(S), Goal),
    (   S == "" -> true ; format(user_error, "~s", [S]) ).

% ---------------------------------------------------------------------
% Collecting a microtheory
% ---------------------------------------------------------------------

%   mt_data(+Mt, +Opts, -Data)
%   Data = mt(Mt, Parents, Tasks, Edges, Extras) where
%     Tasks  = [Id-Props], Props = [Key=Value] in stored order
%     Edges  = [edge(From, Kind, To, Props)]
%     Extras = [ready=Ids, critical_path=Goal-Path] as asked for
mt_data(Mt, Opts, mt(Mt, Parents, Tasks, Edges, Extras)) :-
    findall(P, specialization(Mt, P), Parents),
    task_list(Mt, Ids0),
    findall(Id-Props,
            ( member(Id, Ids0),
              findall(K=V, task_property(Mt, Id, K, V), Props),
              status_ok(Opts, Props) ),
            Tasks),
    pairs_keys(Tasks, Ids),
    findall(edge(F, K, T, EP),
            ( edge(Mt, F, K, T),
              edge_shown(Opts, Ids, F, T),
              edge_property(Mt, F, K, T, EP) ),
            Edges),
    extras(Mt, Opts, Extras).

status_ok(Opts, Props) :-
    (   option(status(S0), Opts)
    ->  atomic_list_concat(Ss, ',', S0),
        ( memberchk(status=S, Props) -> true ; S = open ),
        memberchk(S, Ss)
    ;   true
    ).

edge_shown(Opts, Ids, F, T) :-
    (   option(status(_), Opts)
    ->  memberchk(F, Ids), memberchk(T, Ids)
    ;   true
    ).

extras(Mt, Opts, Extras) :-
    (   option(ready(true), Opts)
    ->  task_ready(Mt, Ready), E1 = [ready=Ready]
    ;   E1 = []
    ),
    (   option(goal(G0), Opts)
    ->  to_atom(G0, G),
        (   task_exists(Mt, G)
        ->  critical_path(Mt, G, Path), E2 = [critical_path=G-Path]
        ;   format(user_error, "No task ~w in ~w; no critical path.~n", [G, Mt]),
            E2 = []
        )
    ;   E2 = []
    ),
    append(E1, E2, Extras).

% ---------------------------------------------------------------------
% Output
% ---------------------------------------------------------------------

show(Fmt, [], _) :- !,
    mt_list(Mts0), sort(Mts0, Mts),
    findall(M-Ps-N,
            ( member(M, Mts),
              findall(P, specialization(M, P), Ps),
              task_list(M, Ts), length(Ts, N) ),
            Rows),
    list_mts(Fmt, Rows).
show(Fmt, Mts, Opts) :-
    findall(D,
            ( member(Mt, Mts),
              (   mt_exists(Mt)
              ->  mt_data(Mt, Opts, D)
              ;   format(user_error, "No microtheory ~w (spse4-show with no MT lists them).~n", [Mt]),
                  assertz(failed_), fail
              ) ),
            Ds),
    emit(Fmt, Ds).

% --- listing ---

list_mts(prolog, Rows) :-
    forall(member(M-Ps-N, Rows),
           out_term(microtheory(M, [specializes=Ps, tasks=N]))).
list_mts(facts, Rows) :-
    forall(( member(M-Ps-_, Rows), member(P, Ps) ),
           out_term(specialization(M, P))),
    forall(member(M-_-_, Rows), out_term(mt_exists(M))).
list_mts(json, Rows) :-
    findall(_{mt: M, specializes: Ps, tasks: N}, member(M-Ps-N, Rows), Ds),
    json_out(_{microtheories: Ds}).
list_mts(text, Rows) :-
    forall(member(M-Ps-N, Rows),
           (   Ps == []
           ->  format("~w~t~30|~d tasks~n", [M, N])
           ;   atomic_list_concat(Ps, ', ', PsA),
               format("~w~t~30|~d tasks~t~42|(specializes ~w)~n", [M, N, PsA])
           )).

% --- microtheories ---

emit(prolog, Ds) :-
    forall(member(mt(Mt, Ps, Ts, Es, Xs), Ds),
           (   length(Ts, NT), length(Es, NE),
               format("% ~w: ~d tasks, ~d edges~n", [Mt, NT, NE]),
               out_term(microtheory(Mt, [specializes=Ps, tasks=NT])),
               forall(member(Id-Props, Ts), out_term(task(Mt, Id, Props))),
               forall(member(edge(F, K, T, EP), Es), out_term(edge(Mt, F, K, T, EP))),
               emit_extras_prolog(Mt, Xs),
               nl
           )).
emit(facts, Ds) :-
    forall(member(mt(Mt, Ps, Ts, Es, Xs), Ds),
           (   format("% ~w~n", [Mt]),
               forall(member(P, Ps), out_term(specialization(Mt, P))),
               forall(member(Id-Props, Ts),
                      (   out_term(ist(Mt, task(Id))),
                          forall(member(K=V, Props),
                                 out_term(ist(Mt, task_property(Id, K, V))))
                      )),
               forall(member(edge(F, K, T, EP), Es),
                      (   out_term(ist(Mt, edge(F, K, T))),
                          forall(member(PK=PV, EP),
                                 out_term(ist(Mt, edge_property(F, K, T, PK, PV))))
                      )),
               emit_extras_prolog(Mt, Xs),
               nl
           )).
emit(json, Ds) :-
    maplist(mt_json, Ds, Js),
    json_out(_{microtheories: Js}).
emit(text, Ds) :-
    forall(member(D, Ds), emit_text(D)).

emit_extras_prolog(Mt, Xs) :-
    (   memberchk(ready=R, Xs) -> out_term(ready(Mt, R)) ; true ),
    (   memberchk(critical_path=G-P, Xs) -> out_term(critical_path(Mt, G, P)) ; true ).

out_term(T) :-
    print_term(T, [ right_margin(78),
                    write_options([quoted(true), portray(true), numbervars(true)])
                  ]),
    format(".~n").

% --- JSON ---

mt_json(mt(Mt, Ps, Ts, Es, Xs), J) :-
    maplist(task_json, Ts, TJ),
    maplist(edge_json, Es, EJ),
    J0 = _{mt: Mt, specializes: Ps, tasks: TJ, edges: EJ},
    (   memberchk(ready=R, Xs) -> J1 = J0.put(ready, R) ; J1 = J0 ),
    (   memberchk(critical_path=G-P, Xs)
    ->  J = J1.put(critical_path, _{goal: G, path: P})
    ;   J = J1
    ).

task_json(Id-Props, _{id: Id, props: PJ}) :- props_json(Props, PJ).
edge_json(edge(F, K, T, EP), _{from: F, kind: K, to: T, props: PJ}) :- props_json(EP, PJ).

%   props_json(+Pairs, -Dict)
%   A key given once maps to its value; a key given more than once (a
%   multi-valued property) maps to a list.  Compound values (durations,
%   dates) become their Prolog text, e.g. "hours(2)".
props_json(Props, Dict) :-
    findall(K, member(K=_, Props), Ks0), list_to_set(Ks0, Ks),
    findall(K-JV,
            ( member(K, Ks),
              findall(V, member(K=V, Props), Vs),
              maplist(json_value, Vs, JVs),
              ( JVs = [JV] -> true ; JV = JVs ) ),
            Pairs),
    dict_pairs(Dict, _, Pairs).

json_value(V, V) :- ( string(V) ; number(V) ), !.
json_value(V, S) :- atom(V), !, atom_string(V, S).
json_value(V, S) :- format(string(S), "~q", [V]).

json_out(D) :-
    json_write_dict(current_output, D, [width(78)]), nl.

% --- text ---

emit_text(mt(Mt, Ps, Ts, Es, Xs)) :-
    length(Ts, NT), length(Es, NE),
    (   Ps == []
    ->  format("~w  (~d tasks, ~d edges)~n", [Mt, NT, NE])
    ;   atomic_list_concat(Ps, ', ', PsA),
        format("~w  (specializes ~w; ~d tasks, ~d edges)~n", [Mt, PsA, NT, NE])
    ),
    status_order(Order),
    forall(member(S, Order),
           forall(( member(Id-Props, Ts), task_status(Props, S) ),
                  text_task(S, Id, Props))),
    forall(( member(Id-Props, Ts), task_status(Props, S), \+ memberchk(S, Order) ),
           text_task(S, Id, Props)),
    (   Es == [] -> true
    ;   format("~nedges~n"),
        forall(member(edge(F, K, T, _), Es),
               format("  ~w~t~32|~w~t~42|~w~n", [F, K, T]))
    ),
    (   memberchk(ready=R, Xs)
    ->  atomic_list_concat(R, ', ', RA), format("~nready: ~w~n", [RA])
    ;   true
    ),
    (   memberchk(critical_path=G-P, Xs)
    ->  atomic_list_concat(P, ' -> ', PA),
        format("~ncritical path to ~w: ~w~n", [G, PA])
    ;   true
    ),
    nl.

status_order([in_progress, open, showstopper, habitual, completed,
              cancelled, skipped, obsoleted, rejected, ridiculous, deleted]).

task_status(Props, S) :-
    ( memberchk(status=S0, Props) -> S = S0 ; S = open ).

text_task(S, Id, Props) :-
    ( memberchk(has_nl=NL, Props) -> true ; NL = "" ),
    ( memberchk(lead=L, Props) -> format(atom(LA), "  [~w]", [L]) ; LA = '' ),
    format("  ~w~t~16|~w~t~44|~w~w~n", [S, Id, NL, LA]).
