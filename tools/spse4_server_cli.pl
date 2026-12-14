/*  tools/spse4_server_cli.pl -- start the SPSE4 server (the spse4-server command).

    spse4-server [--port=4040] [--bind=localhost] [--load=FILE ...]
                 [--mysql=DSN] [--users=FILE] [--packs=installed]
                 [--open] [--help]

    --mysql=DSN   keep microtheories and tasks in MySQL/MariaDB through
                  prolog-mysql-store, using ODBC DSN from ~/.odbc.ini
                  (create it with prolog-mysql-store-setup; see INSTALL).
                  Without it the store is in memory and lost on exit.

    --load=FILE   consult FILE before serving; if it defines spse4_seed/0,
                  that is called to create microtheories and tasks (the
                  store is in memory: FILE is the lasting copy).  Repeatable.
    --users=FILE  user accounts (see pack-spse4-server/README.md).  Default
                  ~/.config/spse4/users.pl if it exists.  Without one, a
                  single account "me" with a fresh random password is made,
                  with write access to every microtheory that exists after
                  loading; the banner prints a login link.
    --bind=HOST   localhost (default: this machine only) or 0.0.0.0 (every
                  interface: plain HTTP, so only behind TLS or a VPN).
    --packs=installed
                  prefer packs you installed with pack_install/1 (e.g. a
                  newer git checkout); any not installed fall back to the
                  bundled copy.  Default: bundled, all six.
    --open        open the login link in a private browser window
                  (Firefox, else Chromium/Chrome).  The password is in the
                  link, so it is visible to other local users while the
                  browser runs; fine on a single-user machine.

    The packs are found next to this script (the pack-NAME/prolog directories one level up), so this
    works from a checkout or from the installed package.
*/
:- initialization(main, main).
:- dynamic pack_source/2.

:- use_module(library(main)).
:- use_module(library(option)).
:- use_module(library(lists)).
:- use_module(library(process)).

%   add_mysql_store_dir
%   The Debian package prolog-mysql-store installs library(mysql_store)
%   here; add it after the bundled packs so the MySQL backend can load.
mysql_store_dir('/usr/share/prolog-mysql-store/prolog').

add_mysql_store_dir :-
    mysql_store_dir(Dir),
    (   exists_directory(Dir)
    ->  assertz(user:file_search_path(library, Dir))
    ;   true
    ).

%   use_pack_dir(+Pref, +Root, +Dir, +Name)
%   bundled (default): always use the copy shipped next to this script,
%   so the six packs are the versions tested together.
%   installed: use a pack_install'ed copy of Name if SWI-Prolog has one,
%   else fall back to the bundled copy.  Never downloads anything.
use_pack_dir(installed, _, _, Name) :-
    absolute_file_name(pack(Name), _, [file_type(directory), file_errors(fail)]),
    !,
    assertz(pack_source(Name, installed)).
use_pack_dir(_, Root, P, Name) :-
    atomic_list_concat([Root, '/', P, '/prolog'], Dir),
    (   exists_directory(Dir)
    ->  asserta(user:file_search_path(library, Dir)),
        assertz(pack_source(Name, bundled))
    ;   assertz(pack_source(Name, missing))
    ).

:- prolog_load_context(directory, Here),
   atomic_list_concat([Here, '/..'], Root0),
   absolute_file_name(Root0, Root, [file_type(directory)]),
   current_prolog_flag(argv, Argv),
   ( memberchk('--packs=installed', Argv) -> Pref = installed ; Pref = bundled ),
   forall(member(P-Name, ['pack-allen'-allen, 'pack-mt-store'-mt_store, 'pack-pddl'-pddl,
                          'pack-spse4-core'-spse4_core, 'pack-spse4-scheduler'-spse4_scheduler,
                          'pack-spse4-server'-spse4_server]),
          use_pack_dir(Pref, Root, P, Name)),
   add_mysql_store_dir,
   nb_setval(spse4_root, Root).

:- use_module(library(mt_store)).
:- use_module(library(spse4_core)).
:- use_module(library(spse4_scheduler)).
:- use_module(library(spse4_server)).

main(Argv) :-
    argv_options(Argv, _, Opts),
    (   option(help(true), Opts) -> usage, halt(0) ; true ),
    option(port(Port), Opts, 4040),
    option(bind(Bind), Opts, localhost),
    storage_backend(Opts, Backend),
    forall(member(load(F), Opts), load_seed(F)),
    nb_getval(spse4_root, Root),
    atomic_list_concat([Root, '/spse4-web'], Web),
    (   users_file(Opts, UF)
    ->  Server = [users_file(UF)], Login = none
    ;   random_password(Pass),
        mt_list(Mts),
        (   Mts == []
        ->  format(user_error,
                   "WARNING: no microtheories exist, so the page will be empty.~n\
Give --load a file that defines spse4_seed/0 (it creates the tasks).~n", [])
        ;   true
        ),
        spse4_user_add(me, Pass, [write(Mts)]),
        Server = [users_file('/nonexistent/users.pl')], Login = me(Pass, Mts)
    ),
    spse4_server_start([port(Port), bind(Bind), client_dir(Web), acl_mode(strict),
                        mt_store_backend(Backend) | Server]),
    banner(Port, Bind, Login, URL),
    storage_banner(Backend),
    (   option(open(true), Opts) -> open_private(URL) ; true ),
    thread_get_message(_).

%   storage_backend(+Opts, -Spec)
%   With --mysql=DSN, switch mt_store to MySQL now, before --load runs
%   and before the "me" account's microtheory list is taken, so both
%   see the stored data.  The server is given the same Spec.
storage_backend(Opts, mysql([connection_id(DSN)])) :-
    option(mysql(DSN0), Opts), !,
    atom_string(DSN, DSN0),
    (   catch(use_module(library(mt_store_mysql)), E, true), nonvar(E)
    ->  format(user_error, "Cannot load the MySQL backend: ~q~n\
Is prolog-mysql-store installed?~n", [E]),
        halt(1)
    ;   true
    ),
    (   catch(mt_store_mysql:mt_store_mysql_init([connection_id(DSN)]), E2, true), nonvar(E2)
    ->  format(user_error, "Cannot use MySQL DSN '~w': ~q~n", [DSN, E2]),
        format(user_error, "Create it with (see /usr/share/doc/spse4/INSTALL.txt):~n", []),
        format(user_error, "  prolog-mysql-store-setup --db ~w --user ~w --dsn ~w \\~n", [DSN, DSN, DSN]),
        format(user_error, "    --schema /usr/share/spse4/pack-mt-store/sql/spse4_schema.sql \\~n", []),
        format(user_error, "    --schema /usr/share/spse4/pack-mt-store/sql/spse4_addon.sql~n", []),
        halt(1)
    ;   mt_store:backend_register(mt_store_mysql)
    ).
storage_backend(_, memory).

storage_banner(memory) :-
    format("Storage: in memory (lost when the server stops; --mysql=DSN keeps it)~n").
storage_banner(mysql(O)) :-
    option(connection_id(DSN), O),
    format("Storage: MySQL, DSN ~w~n", [DSN]).

load_seed(F) :-
    consult(F),
    (   current_predicate(user:spse4_seed/0) -> user:spse4_seed ; true ).

users_file(Opts, F) :- option(users(F), Opts), !.
users_file(_, F) :-
    expand_file_name('~/.config/spse4/users.pl', [F]),
    exists_file(F).

banner(Port, Bind, Login, URL) :-
    (   Login = me(Pass, Mts)
    ->  atomic_list_concat(Mts, ',', MtsA),
        format(atom(URL), 'http://localhost:~w/?u=me&p=~w&mts=~w', [Port, Pass, MtsA])
    ;   format(atom(URL), 'http://localhost:~w/', [Port])
    ),
    format("~nSPSE4 at ~w~n", [URL]),
    (   Login = me(_, _) -> format("(account 'me', new password each run)~n") ; true ),
    (   Bind == localhost -> true
    ;   format("WARNING: listening on ~w, not just this machine; plain HTTP.~n", [Bind])
    ),
    findall(N, pack_source(N, installed), Inst),
    (   Inst == [] -> true ; format("Using installed packs: ~w (rest bundled)~n", [Inst]) ),
    format("Ctrl-C to stop.~n").

usage :-
    format("spse4-server [--port=4040] [--bind=localhost] [--load=FILE] [--mysql=DSN] [--users=FILE] [--packs=installed] [--open]~n"),
    format("See the header of tools/spse4_server_cli.pl.~n").

%   open_private(+URL): a private window in the first browser found
open_private(URL) :-
    (   member(Cmd-Args, [ firefox-['--private-window'], 'firefox-esr'-['--private-window'],
                           chromium-['--incognito'], 'google-chrome'-['--incognito'] ]),
        absolute_file_name(path(Cmd), Exe, [access(execute), file_errors(fail)])
    ->  append(Args, [URL], All),
        process_create(Exe, All, [detached(true), stdout(null), stderr(null)]),
        format("Opened a private ~w window.~n", [Cmd])
    ;   format(user_error, "No Firefox or Chromium found; open the link yourself.~n", [])
    ).

%   random_password(-Pass): 16 letters and digits from the OS random source
random_password(Pass) :-
    Alphabet = "abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789",
    string_length(Alphabet, N),
    (   catch(( use_module(library(crypto)), crypto_n_random_bytes(16, Bytes) ), _, fail)
    ->  true
    ;   set_random(seed(random)), length(Bytes, 16),
        maplist([B]>>random_between(0, 255, B), Bytes)
    ),
    maplist([B, C]>>( I is B mod N, sub_string(Alphabet, I, 1, _, C) ), Bytes, Cs),
    atomics_to_string(Cs, Pass).
