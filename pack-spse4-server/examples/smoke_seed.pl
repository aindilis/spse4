/*  smoke_seed.pl -- a tiny seed for checking that spse4-server works,
    and with --mysql that data survives a restart.

        spse4-server --load=/usr/share/spse4/pack-spse4-server/examples/smoke_seed.pl
        spse4-server --mysql=spse4 --load=.../smoke_seed.pl     (first run)
        spse4-server --mysql=spse4                              (later runs)

    Safe to load more than once: each microtheory, task and edge is
    created only if it is missing, so a run that stopped part way is
    completed by the next one.
*/

spse4_seed :-
    (   mt_store:mt_exists(smoke)
    ->  true
    ;   mt_store:mt_create(smoke, [description = "spse4-server smoke test"])
    ),
    forall(smoke_task_(Id, Props), smoke_ensure_task_(Id, Props)),
    forall(smoke_edge_(From, To),  smoke_ensure_edge_(From, To)).

smoke_task_(install,       [has_nl = "Install prolog-mysql-store and spse4", status = completed]).
smoke_task_(setup_db,      [has_nl = "Run prolog-mysql-store-setup",          status = completed]).
smoke_task_(restart_check, [has_nl = "Restart the server and see these tasks again", status = open]).

smoke_edge_(setup_db,      install).
smoke_edge_(restart_check, setup_db).

smoke_ensure_task_(Id, Props) :-
    (   spse4_core:task_exists(smoke, Id)
    ->  true
    ;   spse4_core:task_create(smoke, Id, Props)
    ).

smoke_ensure_edge_(From, To) :-
    (   spse4_core:edge(smoke, From, depends, To)
    ->  true
    ;   spse4_core:edge_assert(smoke, From, depends, To, [])
    ).
