name(spse4_server).
version('0.3.10').
title('SPSE4 server: HTTP + Pengines + broadcast fanout + per-mt ACL').
keywords([server, pengines, http, websocket, broadcast, frkcsa, spse4]).
author('Andrew Dougherty', '552578+aindilis@users.noreply.github.com').
packager('FRKCSA', 'https://frdcsa.org').
maintainer('Andrew Dougherty', '552578+aindilis@users.noreply.github.com').
home('https://github.com/aindilis/pack-spse4-server').
download('https://github.com/aindilis/pack-spse4-server/releases/*.zip').
requires(prolog >= '9.0.0').
requires(mt_store).
requires(spse4_core).
