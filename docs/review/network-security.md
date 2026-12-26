# Review part 1: network and security

Alpha 0.46.0 (`main` @ cb4b11b). Scope: `scripts/net.gd` (every `@rpc` in the game lives here), `scripts/tunnel.gd`,
`scripts/updater.gd`, `scripts/server_admin.gd`, `scripts/server_panel.gd`, `scripts/report.gd`,
`scripts/presence.gd`, the shared-call gate into the waste (`_call_req` and the 251 `_rq_*`/`_w_*` methods), and the
lobby worker (`tools/lobby/lobby-worker.js`). It builds on `docs/polish/inventory/world_coop_ui.md` (top problem 4,
"a client can ask the host to broadcast almost any world change") and does not repeat it.

How bad: **exploit** (someone else can do harm with it), **crash**, **wrong** (a bug), **rough** (works, but weak).

## The threat model in one paragraph

Co-op is host-authoritative for the world and client-authoritative for each pilgrim's own body, hits, kills and pack.
The hidden playtest menu (Ctrl+F8) gives any player a full kit, so a joiner cheating *their own* character is not
something the network can stop and this review does not try. What matters is what one machine can do to *others*:
a joiner to the host's world and the other pilgrims, a host (or a server in the public list) to the machines that
join it, a download to the player's computer, and anyone on the internet to the lobby and to servers.

## Findings fixed in this PR

| # | How bad | Where | What was wrong | What this PR does |
|---|---|---|---|---|
| 1 | exploit | `world/wasteland.gd:11020` (`apply_world`) | A joiner takes the world's `uid` from the host's snapshot and names its character file `user://wasteland/char_<uid>.dat` with it. A hostile host could send a uid with `../` and `\` in it. On Windows paths are tidied before the folders are looked up, so the joiner would write (and, through `write_safe`'s `.bak` step and `set_aside_damaged`, rename) a `.dat` file anywhere it may write. | The uid is cut to letters, digits, `-` and `_` (`Net.clean_world_name`) as it is read. Real uids are digits, so nothing changes for them. |
| 2 | exploit | `scripts/net.gd:736-791` (`_call`, `_call_one`) | On the receiving end any level method whose name starts with `_` could be called by the host: `_ready`, `_exit_tree`, save and test helpers. The prefix gate existed only on the host's side for joiners. | Both now take only the shared doings (`CALL_PREFIXES`), plus `_tree_take` for `_call_one` (`CALL_ONE_EXTRA`). Everything the host really sends was checked against the call sites. |
| 3 | exploit | `scripts/net.gd:718` (`HOST_ONLY`) | A joiner could ask the host to broadcast the world's own turning. Saying `_w_dawn` ends the night for everyone, kills every foe, skips the great raid's start, and gives each pilgrim the night theme's dawn gift again, as often as it is sent. `_w_clock`, `_w_weather`, `_w_great_spoils`, `_w_vigil_end` (light any beacon), `_w_settler_paid`, `_w_vault_done` and others were open too. | 21 methods added to `HOST_ONLY`. Each one was checked: every call site is in the host's watch (`_world_tick` and the `Net.authority()` block of `_physics_process`), in a function that returns unless it is the authority, or in the host-only dev menu. Mouth rise and fall stay open, as `mouth.gd`'s test expects. The rest of the deny-list problem is recommendation R1. |
| 4 | exploit | `scripts/net.gd:709` (`_call_req`) | The "by" rewrite (a request names who asks, and the host makes it the sender) only looked at the first argument. `_rq_board(bid, by)`, `_rq_leave`, `_rq_station`, `_rq_beast_hit(id, amount, by)`, `_w_mark`, `_w_book`, `_w_tended`, `_w_event_end`, `_w_slain` and others take `by` later, so a joiner could put another pilgrim on or off a boat, or take their credit. | `_by_at` finds the argument named `by` wherever it stands and rewrites that one. `_takes_by` still answers for the first place, for `fell.gd`'s test. |
| 5 | exploit | `scripts/net.gd` `_settled_peer`, `_event_req`, `_ask_checkpoint`, `_eye_seen`, `_fx`, `_downed`, `_revive` | These `any_peer` calls did not check that the sender was one of the fellowship. A machine that connected but never said hello (so never gave the password), one refused, or one kicked (it stays connected 12 s while the word reaches it) could trigger trial events, set off the Unblinking Eye, and, through the host's relay, show shots, downings and revives on every other machine. `_revive` also took the reviver's id from its arguments. | Each checks `players.has(sender)` (on the host) or `_fellow(sender)` (host or roster, on every machine). `_revive` uses the sender as the reviver. |
| 6 | exploit | `scripts/net.gd:398` (`_on_peer_connected`) | A machine that connects and never says hello keeps its place for ever. Eight of them fill a server. | A machine with no hello after 60 s (`HELLO_WAIT`) is let go. Long on purpose: a host still raising its world hears nothing for many seconds. |
| 7 | exploit | `scripts/net.gd:1578` (discovery) | The LAN discovery port answers `BRELM?` (6 bytes) with about 500 bytes of JSON, to whoever asks. A dedicated server on the internet could be used to flood someone else with forged-sender packets (about 80 times amplification). | Only local addresses are answered (`is_local_address`: private IPv4, loopback, link-local, IPv6 ULA and link-local). The LAN list works as before. |
| 8 | exploit | `scripts/updater.gd:306-331`, `399-406` | Every release download was checked with a plain prefix test on `https://github.com/Stebbi-92/Speeb-game/releases/download/`. A URL that goes on with `../` or `%2e%2e/` could reach another repository's files on a server that tidies paths, and an answer that names an older genuine pack under a newer number would be installed as an update. | `release_file()` takes only `<home><tag>/<name>`, each part plain (letters, digits, `. _ - +`, never `..`). The pack, the code pack, the zip and the parts list must come from the tag `v<version>` the release names. Fetched parts may still come from any release, as `split_pack.py` intends. |
| 9 | exploit | `scripts/title.gd:564`, `scripts/server_panel.gd:739` (via `updater.gd:304`) | "Open release page" hands the release's `page` to `OS.shell_open`. On Windows that runs whatever it names, a program or a file on a network share. The page comes from the lobby (or a lobby address set in Options). | The updater keeps a page only if it is on `https://github.com/Stebbi-92/Speeb-game/`, else the releases page there. |
| 10 | exploit | `scripts/updater.gd:556` (`_unpack_install`) | The zip check refused `..` between `/` only. On Windows a name with `\..\` gets out of the folder (zip slip). | Names with a backslash are refused. |
| 11 | wrong | `scripts/updater.gd:597-599` (`_run_install`, Linux) | The script that puts a whole new game in place quoted its paths with `'...'` but did not escape a `'` inside them. A home folder like `/home/o'brien` broke the update. | All words go through `_sh()`. |
| 12 | wrong | `scripts/updater.gd:384` (`plan_fetch`) | A part's name was checked for `/` and `..` only; `\` and `:` got through on Windows. | Part names must be plain (`_plain_name`). |
| 13 | crash | `scripts/net.gd:604` (`_choose`) | On a dedicated server the leader's chosen land and difficulty were taken as sent. A land number out of range is a script error on the server, and difficulty 7 indexes past `["Pilgrim", "Hermit", "Unblinking"]`. | The land must be one of `Game.LEVELS`, and difficulty is clamped to 0-2. |
| 14 | rough | `scripts/net.gd:430` (`_hello`) | Names kept line breaks, control marks, right-to-left overrides and BBCode brackets. A name with a line break could forge lines in the server's log and console. A second hello from the same machine took a second place. | `clean_name()` takes those out (brackets become parentheses). A second hello is ignored. |
| 15 | exploit | lobby `/announce` | Any address could announce a fellowship under another's join code. `/code/<code>` answered with the first match, so pilgrims typing a friend's code could be sent to a stranger's server. | A code held by another address is refused (409) until that entry expires. |
| 16 | exploit | lobby `/code/` | No limit on lookups, so private fellowships (found only by their code) could be found by trying codes. | 30 lookups a minute for each address. |
| 17 | exploit | lobby `/turn` | Each answer is a day-long TURN relay login, paid for by the lobby's Cloudflare account, and anyone could ask for any number. | 30 an hour for each address; past that it answers STUN only (the game still tries a direct link). The answer is now made inside the Lobby object, which keeps the count. |
| 18 | rough | lobby `/reports` | Anyone can read every error report. | If the secret `REPORTS_KEY` is set, only with `?key=`. Not set, it works as today. |
| 19 | rough | lobby, all POSTs | Bodies of any size were read whole. | Bodies over 16 KB are refused. |
| 20 | wrong | `scripts/net.gd:938-948`, `scripts/level.gd:3184`, `scripts/enemy.gd:2639` | (Found by part 3, fixed here at its request.) A joiner's blow did not carry `harm_arm`, so the Ice-iron War-pick's frost and the Dome-steel Hand Cannon's stagger never happened when a joiner used them. | `arm` goes through `Net.hit`, `_hit` and `net_hit`, kept only if it is a known arm, and is set and restored around `hurt()` like the other `harm_*` statics. |

The worker changes take effect when the worker is deployed again. They need no new secrets; `REPORTS_KEY` is
optional.

## Follow-ups done (Stefan chose R1, R2, R4 and R6; R3 and R5 went to the masterpiece roadmap)

- **R1, the allow-list.** `_call_req` now passes a joiner's `_w_*` word only if it is in `JOINER_W` (57 methods: a
  pilgrim's own deeds the others must see, such as kills, boats steered, smokes, marks, books, friends, a guard raised,
  and the foe words a joiner's fight can raise). Any other `_w_*` method, and any new one, is the host's alone. The
  list came from every call site of every method: a call is the host's if its function returns unless it is the
  authority, sits in an `if Net.authority()` block, or is only ever called from such places, or its name says host.
  64 more methods were found to be the host's and are listed in `HOST_ONLY`. `_w_flag` from a joiner must start with
  one of `JOINER_FLAGS` (things found, given, met), so a joiner cannot set the ending, a vow, a rite or a token.
  `_rq_qadvance` no longer moves on a step the host counts itself (kill, nest, kindle, count, trial, choose, books).
  `BRELM_NETREFUSED=<file>` (or the `netrefused` argument) has the host write down every joiner word it refuses,
  which is how the co-op tests were checked for anything refused that should not be.
- **R2, signed releases.** `tools/release.sh publish` writes `Brelm-signed.json` (every file of the release by its
  SHA-256, `tools/sign_release.py`) and signs it with `openssl` and the `BRELM_SIGN_KEY` secret. Once
  `Updater.RELEASE_KEY` holds the public key, the game fetches the list and its signature, checks it, and takes only
  files the list names (the parts list too, whose parts carry their own SHA-256). An unsigned or wrongly signed
  release is shown but never fetched. `tools/make_release_key.gd` makes the key pair. Until the key is put in, the
  game works as before, and a release made with the key in the game but no secret stops with an error.
  **Turned on 26 December 2026:** Stefan made the key pair (with openssl), set `BRELM_SIGN_KEY`, and the public
  half is in `Updater.RELEASE_KEY`. `check listings` checks the game reads it, and every `update_test.sh` case
  now runs with its release signed (a test key stands in for the game's, through `BRELM_RELEASE_KEY`).
- **R4, bans over the link.** The meeting place passes the address it saw for each pilgrim to the host
  (`m.ip`), the tunnel keeps it with the link, and `Net._address_of` gives it for a peer that came in that way. A
  server ban by address now holds for them too.
- **R6.** `docs/wiki/Playing-Together.md` says that Discord's Join carries the word.
- **For part 6, fellowship listings.** Every listing from the network (the lobby's list, a code lookup, a LAN
  answer) goes through `Net.clean_listing` before the title sees it: a real port, plain short text, clamped
  numbers, true booleans, a code of letters and digits, at most four LAN addresses, and nothing else. The lobby's
  list is read only up to 2 MB and 500 servers, a code lookup up to 64 KB, a LAN packet up to 4 KB and 64 answers.
  `debug_listings` (`check listings`) feeds it bad shapes.
- **The signed list after the updater rework (PR 210).** Updates no longer carry whole packs, so the signed list
  covers the zips, the code pack, the parts and the parts list (`-parts3.json`). A parts list whose SHA-256 is not
  the signed one is not used, and every fetched file must carry a SHA-256.

## Recommendations for Stefan (as first written)

These change how co-op works, or the release process, so they are not code changes here.

- **R1. Turn the shared-call gate into an allow-list (exploit, large).** About 120 `_w_*` methods can still be sent by
  a joiner and are broadcast to everyone. Some are meant to be (a joiner's own kill: `_w_slain`, `_w_boss_down`,
  `_w_safety`; a friendship: `_w_flag`; a cache: `_w_event_end`). Others are host-only by intent but called from
  places too tangled to prove here (`_w_quest`, `_w_qstep`, `_w_town`, `_w_stage`, `_w_note`). The safe way is to
  name, for each method, who may send it, and to give the joiner-sent ones an `_rq_` form the host checks (for
  example `_rq_qadvance` advances any quest with no check, `quests.gd:1397`). This is a few days of careful work
  with `qbot_coop.sh`, `fest_coop.sh` and `soak_test.sh` as the net.
- **R2. Sign release packs (exploit, medium).** The updater trusts the lobby (or GitHub) for each file's SHA-256.
  Anyone who can change the lobby's answer, or a lobby address set in Options, can offer any file of this
  repository's releases. Signing the code pack with a key kept off GitHub (Godot's `Crypto.verify` with an RSA key
  baked into the game) would make a changed answer harmless. It needs a step in `tools/release.sh`.
- **R3. Host-checked loot (exploit, large, changes play).** Joiners roll their own kill drops and send the item list
  (`_rq_satchel`). With the dev menu open to all this only matters if the dev menu is ever closed to joiners
  (`docs/polish/inventory/world_coop_ui.md` top problem 3). Do both together, or neither.
- **R4. Bans through the WebRTC link (rough).** A pilgrim who comes in by the meeting place shows as 127.0.0.1, so
  a server ban keeps only their name (`net.gd:1319`). Name bans are easy to step around. The tunnel could pass the
  pilgrim's ICE address (or a meeting-place id) to the host so bans can hold. Kicks still work.
- **R5. Packet size (rough).** Nothing caps the size of one reliable RPC. A hostile joiner can send arrays of many
  megabytes in `_call_req`. Godot has no per-RPC limit; the guard would be a size check on `args` in `_call_req`
  (`var_to_bytes(args).size()`), at the cost of encoding every request twice. Worth it only for public servers.
- **R6. The Discord join secret carries the fellowship's password (by design).** Anyone a host lets see "Join" on
  Discord learns the word. Fine for friends; say so in the wiki's co-op page.

## Checked and found sound

- Every `authority` RPC really is host-only: `Net` is an autoload, so its authority is peer 1, and the host's relay
  stamps the real sender. Object decoding is off (`allow_object_decoding` is false by default), so no RPC can make
  objects. `_w_snap_part` caps parts (4,096) and the unpacked size (512 MB), and `bytes_to_var` makes no objects.
- `Figure.clean` clamps every look field; `_hit` clamps amount and pierce; `server_set_option` clamps its numbers;
  `clean_world_name` keeps server world names to plain letters.
- The meeting place gives each host code a key, so no one can take a fellowship's code there; joiners cannot fake
  their id; messages are capped at 16 KB and 16 joiners a code.
- The server console reads only its own terminal; the window's buttons open only the settings and saves folders.
- Error reports are sent only with the player's yes, and take user names out of paths on both ends.
- `report.gd` and `presence.gd`: the Discord pipe caps frame size at 64 KB; a join secret is used only if it is a
  join code.

## For other parts

- Part 5 (quests): `_rq_qadvance` and `_rq_qchoose` (`world/quests.gd:1397`, `wasteland.gd:11366-11375`) take any
  quest and stage from a joiner with no check that the asker is at that step. This is R1's worst case.
- Part 2 (saves): `Game.write_safe` writes wherever it is told; the uid fix above is the only network path into it
  I found, but a path check there (stay inside `user://`) would close the class.

## Tests

Run on this branch, headless, Godot 4.6.3:

- `tools/coop_test.sh`: snapshot, kick, foe gunfire: pass
- `tools/server_test.sh`: SERVERWORLD all true: pass
- `tools/server_test.sh api`: SERVERAPI all true: pass
- `tools/joinfight_test.sh`: JOINFIGHT ok (one earlier run was killed for memory while run beside the server
  test; alone it passes)
- `tools/link_test.sh` (local worker with these changes): LINKTEST listed, joined, no fallback, LINKRATE over the
  link: pass
- Lobby by hand (`wrangler dev`): a second address announcing a held code gets 409, the owner can announce again,
  the 31st code lookup in a minute gets 429, `/turn` answers.
- `tools/update_test.sh`: code, textures and whole (zip) cases: UPDATE ok for each (exit 0)

After the follow-ups (merged with PR 210), on this branch:

- `tools/update_test.sh` with `CASES="code signed forged"`: UPDATE ok for each. signed: a list signed with the
  key the game is given, the update goes through. forged: the same list signed by another key, the update is
  seen, nothing is fetched and the old version runs on.
- `check listings`: LISTINGS kept=2 shapes_ok=true gate=true local=true: pass
- `tools/coop_test.sh`, `tools/link_test.sh`, `tools/joinfight_test.sh`: pass. Earlier on the branch also
  `fest_coop.sh`, `qbot_coop.sh` (68 played, none stuck), `soak_test.sh` (one bot: this machine has no memory
  for two) and both server tests passed. With `BRELM_NETREFUSED` set, the host refused no joiner word in any of
  them.
