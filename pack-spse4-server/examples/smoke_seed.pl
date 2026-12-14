/*  smoke_seed.pl -- a tiny seed for checking that spse4-server works,
    and with --mysql that data survives a restart.

        spse4-server --load=/usr/share/spse4/pack-spse4-server/examples/smoke_seed.pl
        spse4-server --mysql=spse4 --load=.../smoke_seed.pl     (first run)
        spse4-server --mysql=spse4                              (later runs)

    Safe to load more than once: it does nothing if microtheory
    'smoke' already exists.
*/

spse4_seed :-
    (   mt_store:mt_exists(smoke)
    ->  true
    ;   mt_store:mt_create(smoke, [description = "spse4-server smoke test"]),
        spse4_core:task_create(smoke, install,
            [has_nl = "Install prolog-mysql-store and spse4", status = completed]),
        spse4_core:task_create(smoke, setup_db,
            [has_nl = "Run prolog-mysql-store-setup", status = completed]),
        spse4_core:task_create(smoke, restart_check,
            [has_nl = "Restart the server and see these tasks again", status = pending]),
        spse4_core:edge_assert(smoke, setup_db, depends, install, []),
        spse4_core:edge_assert(smoke, restart_check, depends, setup_db, [])
    ).
