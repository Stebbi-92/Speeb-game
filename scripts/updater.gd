extends Node
## Keeps Brelm current without reinstalling.
##
## On start it asks the lobby worker (or GitHub directly, if the worker is silent) for the newest release.
##
## The installed game (Windows, Linux) is the program with its data beside it, never inside it:
##   Brelm.exe (or Brelm.x86_64), Brelm.pck (the code pack) and parts/ (the game's data in parts)
## A code pack has res://.code_pack in it, and scripts, scenes and settings; the parts (arms, foes, world
## models, textures, sound, voices, tools/split_pack.py) hold the rest, each named for its sources. On
## starting, the parts the code pack names (res://parts.json) are loaded at once, in _init, before any
## other script or asset is read: from user://update/parts/ if an update fetched one, else from parts/.
##
## An update reads the release's list of parts (Brelm-<OS>-godot4.6-rtc1-parts3.json) and fetches the
## code pack and only the parts not already here, into user://update/. On restart a little script waits
## for the game to close, puts the code pack in place of Brelm.pck beside the program, and starts it.
## Godot 4.6's release builds refuse --main-pack ("compiled without support for path overrides"), so the
## pack the program starts from must be the one beside it; until 0.48 the updater restarted with
## --main-pack, and every such update quit at once and was marked failed.
## A release that this build cannot take part by part (a new engine or plugin, or a list it cannot read)
## is fetched whole as the release's zip and put over the installed game the same way. macOS (an app may
## not be rewritten from inside) is pointed to the release page.

signal checked
signal progress(done: int, total: int)
signal finished(ok: bool, message: String)
signal check_failed(message: String)   ## the look for a new version found no answer
signal files_checked(ok: bool, message: String)   ## "Check game files" is done (ok: nothing left to mend)

const REPO := "Stebbi-92/Speeb-game"
## What the installed build carries beside its pack (see the top). Raised when a plugin's library changes.
const LIBS := "rtc1"
const DIR := "user://update/"
## Left by updaters before 0.48 (a pack started with --main-pack, its version, the restart tried onto it
## and the one that came up, the parts inside the installed program): cleared on start
const PACK := DIR + "Brelm.pck"
const VERSION_FILE := DIR + "version.txt"
const STARTED := DIR + "started.txt"
const BOOTED := DIR + "booted.txt"
const INSTALL := DIR + "install.json"
## A fetched code pack waits here until the game closes, when it is put in place of the one beside the
## program (a pack must never change under a running game: Godot reads it afresh for each file)
const NEXT := DIR + "Brelm.next.pck"
const NEXT_VERSION := DIR + "next.txt"
const FAILED := DIR + "failed.txt"
## Split updates: the parts fetched (the ones as installed are in parts/ beside the program)
const PARTS_DIR := DIR + "parts/"
## The list of parts for the version waiting (kept so a clean-up never takes what it needs)
const NEXT_PARTS := DIR + "next-parts.json"
## ...and for the version running, with each part's hash, for "Check game files"
const LIVE_PARTS := DIR + "live-parts.json"
## A part fetched again by "Check game files" waits as <name>.fix and replaces <name> on the next start
const FIX := ".fix"
## A whole new game (when a pack cannot bring it): fetched as the release's zip, unpacked here, and put
## over the installed game by a little script once the game has closed
const INSTALL_ZIP := DIR + "install.zip"
const INSTALL_DIR := DIR + "install/"
const INSTALL_VERSION := DIR + "install-version.txt"

var failed := ""          ## a version that was not put in place here; not offered again

var current := ""
var latest := {}          ## {version, name, notes, page, news, pack_url, pack_size}
var available := false    ## a newer release exists
var can_reinstall := false   ## ...with no pack for this build (a new engine or plugin), but its whole
                             ## game can be fetched and put over this one (Windows, Linux, a folder we may write)
var reinstall_ready := ""    ## the version unpacked in user://update/install, to be put in place on restart
var can_patch := false    ## ...and it has a pack this build can run
var staged := ""          ## the version whose code pack waits in user://update, if any
var busy := false

var _http: HTTPRequest
var _dl: HTTPRequest
var _man: HTTPRequest
var _tried_github := false
## Looks again after a check that found no answer: the lobby and GitHub both out is most often a minute's
## trouble (GitHub's rate limit, a restart), so try twice more, after half a minute and then two minutes
const RETRY_S: Array[float] = [30.0, 120.0]
var _retry := 0
var _assets := {}            ## the newest release's files: {name: {url, size, digest}}
var _queue: Array = []       ## files still to fetch: [{url, dest, size, sha}]
var _q_total := 0            ## bytes in the whole fetch
var _q_done := 0             ## bytes of the files already fetched
var _next_plan := {}         ## the parts list of the version being fetched
var _repairing := false      ## the fetch is "Check game files", not an update
var on_code_pack := false    ## this run started from a code pack, with its parts loaded beside it
var parts_missing := PackedStringArray()   ## parts a code pack named that were nowhere to be found
var parts_from := {}         ## part name -> where it was loaded from (a file, or "install")
var mended := false          ## missing parts were fetched again: a restart takes them in


func _init() -> void:
	_load_parts()


## A code pack carries no models, textures or sound: load the parts it names, before anything is read.
## Each from user://update/parts/ (fetched by an update, or mended) if it is there, else from parts/
## beside the program (as it was installed).
func _load_parts() -> void:
	if not FileAccess.file_exists("res://.code_pack"):
		return
	on_code_pack = true
	var inst := install_parts_dir()
	for p in my_plan().get("parts", []):
		var n := str(p.get("name", ""))
		if FileAccess.file_exists(PARTS_DIR + n + FIX):
			DirAccess.remove_absolute(PARTS_DIR + n)
			DirAccess.rename_absolute(PARTS_DIR + n + FIX, PARTS_DIR + n)
		if FileAccess.file_exists(PARTS_DIR + n) and ProjectSettings.load_resource_pack(ProjectSettings.globalize_path(PARTS_DIR + n), true):
			parts_from[n] = PARTS_DIR + n
		elif FileAccess.file_exists(inst.path_join(n)) and ProjectSettings.load_resource_pack(inst.path_join(n), true):
			parts_from[n] = "install"
		else:
			parts_missing.append(n)


## The pack the program starts from: beside it, named for it (Brelm.exe -> Brelm.pck). On macOS, in the app.
static func install_pack_path() -> String:
	var exe := OS.get_executable_path()
	var base := exe.get_file().get_basename() + ".pck"
	if os_name() == "macOS":
		return exe.get_base_dir().path_join("../Resources/" + base).simplify_path()
	return exe.get_base_dir().path_join(base)


## The parts as the game was installed: parts/ beside the program.
static func install_parts_dir() -> String:
	return OS.get_executable_path().get_base_dir().path_join("parts")


## This platform's parts, from res://parts.json (in every pack since split updates came in).
static func my_plan() -> Dictionary:
	if not FileAccess.file_exists("res://parts.json"):
		return {}
	var all = JSON.parse_string(FileAccess.get_file_as_string("res://parts.json"))
	return all.get(os_name(), {}) if all is Dictionary and all.get(os_name()) is Dictionary else {}


static func os_name() -> String:
	return "macOS" if OS.get_name() == "macOS" else "Windows" if OS.get_name() == "Windows" else OS.get_name()


## Whether an update may be put in place part by part here: the game runs from a code pack beside the
## program, in a folder it may write to.
static func can_swap() -> bool:
	return FileAccess.file_exists("res://.code_pack") and FileAccess.file_exists(install_pack_path()) and install_dir_writable()


func _enter_tree() -> void:
	current = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	failed = _read(FAILED) if FileAccess.file_exists(FAILED) else ""
	if FileAccess.file_exists(DIR + "installing.txt"):
		# A new version was put in place before this start (its code pack, or the whole game)
		var want := _read(DIR + "installing.txt")
		DirAccess.remove_absolute(DIR + "installing.txt")
		if compare(current, want) < 0:
			push_warning("Updater: version %s was not put in place; still %s." % [want, current])
			failed = want
			DirAccess.make_dir_recursive_absolute(DIR)
			_write(FAILED, want)
			_clear_next()
		_clear_install()
	reinstall_ready = _read_or(INSTALL_VERSION) if DirAccess.dir_exists_absolute(INSTALL_DIR) else ""
	if reinstall_ready != "" and compare(reinstall_ready, current) <= 0:
		_clear_install()
		reinstall_ready = ""
	# What updaters before 0.48 left: a pack for --main-pack, its version, a record of the installed parts
	# and the restart it tried. Only once this game starts from the pack beside it (in a debug build a test
	# may still start one with --main-pack)
	if FileAccess.file_exists(install_pack_path()):
		for f in [PACK, VERSION_FILE, INSTALL, STARTED, BOOTED]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(f)
	if on_code_pack and not parts_missing.is_empty():
		# Some of the game's data is not here (taken away by hand, or never put in place): fetch it again
		# (mend_missing, once the updater is up), and say so
		push_warning("Updater: parts missing for %s: %s" % [current, ", ".join(parts_missing)])
	var held := "noupdate" in OS.get_cmdline_user_args() or (OS.has_feature("editor") and "updtest" not in OS.get_cmdline_user_args())
	var nxt := _read(NEXT_VERSION) if FileAccess.file_exists(NEXT) else ""
	if nxt != "" and compare(nxt, current) > 0 and nxt != failed and can_swap():
		# Fetched last time but never restarted onto: put it in place now, before anything else loads
		staged = nxt
		if not held:
			_apply_and_go()
		return
	if nxt != "":
		_clear_next()


func _ready() -> void:
	# Half a minute up (a dedicated server shows no title) also counts as having started
	get_tree().create_timer(30.0).timeout.connect(mark_booted)
	_http = HTTPRequest.new()
	_http.timeout = 10.0
	_http.request_completed.connect(_on_latest)
	add_child(_http)
	_dl = HTTPRequest.new()
	_dl.request_completed.connect(_on_download)
	add_child(_dl)
	_man = HTTPRequest.new()
	_man.timeout = 20.0
	_man.request_completed.connect(_on_manifest)
	add_child(_man)
	# A dedicated server looks when its own settings say (scripts/server_admin.gd)
	if not parts_missing.is_empty():
		mend_missing.call_deferred()
	elif DisplayServer.get_name() != "headless" and not OS.has_feature("editor") and "server" not in OS.get_cmdline_user_args():
		check.call_deferred()


func _process(_delta: float) -> void:
	if busy and _dl.get_body_size() > 0:
		if _q_total > 0:
			progress.emit(_q_done + _dl.get_downloaded_bytes(), _q_total)
		else:
			progress.emit(_dl.get_downloaded_bytes(), _dl.get_body_size())


# ------------------------------------------------------------------ asking

func check() -> void:
	_tried_github = false
	var u: String = Net.lobby_url() if Net.has_method("lobby_url") else ""
	if OS.is_debug_build() and OS.get_environment("BRELM_RELEASES") != "":
		u = ""
	if u == "" or _http.request(u + "/latest") != OK:
		_ask_github()


func _check_again() -> void:
	if _http.get_http_client_status() == HTTPClient.STATUS_DISCONNECTED and not busy:
		check()


func _ask_github() -> void:
	_tried_github = true
	_http.cancel_request()
	var test := OS.get_environment("BRELM_RELEASES") if OS.is_debug_build() else ""
	_http.request(test if test != "" else "https://api.github.com/repos/%s/releases?per_page=10" % REPO,
		["User-Agent: Brelm-updater", "Accept: application/vnd.github+json"])


func _on_latest(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	var data = null
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		data = JSON.parse_string(body.get_string_from_utf8())
	if data == null:
		if not _tried_github:
			_ask_github()
		else:
			check_failed.emit("No answer came from the release list. Try again later.")
			if _retry < RETRY_S.size():
				get_tree().create_timer(RETRY_S[_retry]).timeout.connect(_check_again)
				_retry += 1
		return
	_retry = 0
	if data is Array:    # straight from GitHub: shape it like the worker's answer
		var rel := {}
		for r in data:
			if r is Dictionary and not r.get("draft", false):
				rel = r
				break
		var assets := {}
		for a in rel.get("assets", []):
			assets[str(a.get("name", ""))] = {"url": str(a.get("browser_download_url", "")), "size": int(a.get("size", 0)), "digest": str(a.get("digest", ""))}
		data = {"version": str(rel.get("tag_name", "")).trim_prefix("v"), "name": str(rel.get("name", "")),
			"notes": str(rel.get("body", "")), "page": str(rel.get("html_url", "")), "assets": assets, "news": ""}
	if not (data is Dictionary):
		check_failed.emit("The release list gave an answer this version cannot read.")
		return
	var assets: Dictionary = data.get("assets", {}) if data.get("assets") is Dictionary else {}
	var pack := {}   # (a whole pack to start with --main-pack: no longer, see the top)
	latest = {"version": str(data.get("version", "")), "name": str(data.get("name", "")),
		"notes": str(data.get("notes", "")), "page": str(data.get("page", "")), "news": str(data.get("news", "")),
		"pack_url": str(pack.get("url", "")), "pack_size": int(pack.get("size", 0)), "pack_sha": _sha_of(pack.get("digest", ""))}
	# A pack holds scripts: only one from this game's own releases is ever taken, and only from the release
	# that names this version (not an older pack offered under a newer number)
	var tag := "v" + str(latest.version)
	if not release_file(str(latest.pack_url), tag):
		latest.pack_url = ""
	# The page is opened by the system (OS.shell_open): only ever this game's page on GitHub, never a file
	# or a share on the network that a changed answer could name
	if not str(latest.page).begins_with(REPO_PAGE):
		latest.page = REPO_PAGE + "releases" if latest.version != "" else ""
	available = latest.version != "" and compare(latest.version, current) > 0
	can_patch = available and latest.pack_url != "" and latest.version != failed   # a pack that would not start here is not offered again
	if available and staged == latest.version:
		can_patch = false    # already fetched; it waits for a restart
	reinstall_ready = _read_or(INSTALL_VERSION) if DirAccess.dir_exists_absolute(INSTALL_DIR) else ""
	if reinstall_ready != "" and compare(reinstall_ready, current) <= 0:
		_clear_install()
		reinstall_ready = ""
	var zip: Dictionary = assets.get(zip_name(), {}) if assets.get(zip_name()) is Dictionary else {}
	can_reinstall = available and not can_patch and reinstall_ready != latest.version and latest.version != failed \
		and release_file(str(zip.get("url", "")), tag) and install_dir_writable()
	if can_reinstall:
		latest.zip_url = str(zip.url)
		latest.zip_size = int(zip.get("size", 0))
		latest.zip_sha = _sha_of(zip.get("digest", ""))
	_assets = assets
	_queue = []
	_q_total = 0
	_next_plan = {}
	_signed = {}
	if available and signer() != null and (can_patch or can_reinstall or assets.has(manifest_name())):
		# This game knows the key its releases are signed with: nothing is fetched that the signed list
		# does not name, by its SHA-256
		_signed = await _fetch_signed(assets, tag)
		if _signed.is_empty():
			push_warning("Updater: release %s carries no good signature; it is not fetched." % tag)
			latest.unsigned = true
			can_patch = false
			can_reinstall = false
			checked.emit()
			return
		if can_reinstall:
			latest.zip_sha = str(_signed.get(zip_name(), ""))
			can_reinstall = latest.zip_sha != ""
	# A split release: read its list of parts, to fetch only what is not here
	var man: Dictionary = assets.get(manifest_name(), {}) if assets.get(manifest_name()) is Dictionary else {}
	var mu := str(man.get("url", ""))
	if available and latest.version != failed and staged != latest.version and release_file(mu, tag):
		_man.cancel_request()
		if _man.request(mu, ["User-Agent: Brelm-updater"]) == OK:
			return
	checked.emit()


# ------------------------------------------------------------------ signed releases

## The public half of the key Brelm's releases are signed with (tools/make_release_key.gd makes the pair;
## the private half is kept only as the BRELM_SIGN_KEY secret of the Release workflow). Every game from the release
## that first carried it takes only updates whose signed list holds. Never change it lightly: games that know
## this key refuse a release signed with any other.
const RELEASE_KEY := """-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAymm16qwG8ZYhHF/A9HtI
P3WcsvTkqgtw4S2ZQ2AX7O5x/kfWSgJVjiG88lv4TcqeADFhNbOKLwFicRVxuEFI
lSjGKrcCD7YJX7mIYTYHp5iI16lRdg2VNBar98weOsJz5oE8OJ059YdafaevNNl+
xl0h1fJAU73ElIysEd6bz3HgDL92UwirUuVEHt2zqyMecp3+p+AmrwqFkLtslt8x
A9N/xRsLmzsAscfjR9nwtGxGd2M7ghyoh3vumXg2Ci87Vpr4OIubUyiY3u0ljPRt
k2TWHWCmQv1yrn/AV0wyh7Leg9Gv69vHBgRH6keiVyuweTEppoF5uNU6DLoXD9r3
aLJbYUjkXJAIvzRNPinvlmBrNMCQTb5lMugO/EmHK050+MzyDltm4i4Dq+QB1hkU
jFo4MEiDW3rO7dC5uhSyXZpADAv9yyB4riBM9nZw9gANUlGE6iDhNWHEoqSMEx73
+kbfQzrHCRuJCSKpJyi8jKzjmi9keVSBcV8lQ/atTuzxAgMBAAE=
-----END PUBLIC KEY-----"""
## The signed list of a release's files, {"tag", "files": {name: sha256}}, and its signature (RSA, SHA-256)
const SIGNED_LIST := "Brelm-signed.json"
const SIGNED_SIG := "Brelm-signed.json.sig"

var _signed := {}           ## the newest release's files by name -> SHA-256, from its signed list
var _sig_http: HTTPRequest


## The key a release must be signed with, or null when this game has none. (A debug build may be given
## another for the tests: BRELM_RELEASE_KEY, the path of a public key.)
static func signer() -> CryptoKey:
	var pem := RELEASE_KEY
	if OS.is_debug_build() and OS.get_environment("BRELM_RELEASE_KEY") != "":
		pem = FileAccess.get_file_as_string(OS.get_environment("BRELM_RELEASE_KEY"))
	if pem.strip_edges() == "":
		return null
	var k := CryptoKey.new()
	return k if k.load_from_string(pem, true) == OK else null


## Whether this text was signed by the key's private half.
static func signed_by(text: PackedByteArray, sig: PackedByteArray, key: CryptoKey) -> bool:
	if key == null or sig.is_empty():
		return false
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(text)
	return Crypto.new().verify(HashingContext.HASH_SHA256, h.finish(), sig, key)


## Fetches the release's signed list and its signature, and gives the files it names if the signature
## holds and the list is this release's own; else {}.
func _fetch_signed(assets: Dictionary, tag: String) -> Dictionary:
	var lu := str(assets.get(SIGNED_LIST, {}).get("url", "")) if assets.get(SIGNED_LIST) is Dictionary else ""
	var su := str(assets.get(SIGNED_SIG, {}).get("url", "")) if assets.get(SIGNED_SIG) is Dictionary else ""
	if not release_file(lu, tag) or not release_file(su, tag):
		return {}
	var text := await _get_bytes(lu)
	var sig := await _get_bytes(su)
	if not signed_by(text, sig, signer()):
		return {}
	var d = JSON.parse_string(text.get_string_from_utf8())
	if not (d is Dictionary) or str(d.get("tag", "")) != tag or not (d.get("files") is Dictionary):
		return {}
	var out := {}
	for n in d.files:
		out[str(n)] = str(d.files[n]).to_lower()
	return out


func _get_bytes(u: String) -> PackedByteArray:
	if _sig_http == null:
		_sig_http = HTTPRequest.new()
		_sig_http.timeout = 20.0
		add_child(_sig_http)
	if _sig_http.request(u, ["User-Agent: Brelm-updater"]) != OK:
		return PackedByteArray()
	var r: Array = await _sig_http.request_completed
	return r[3] if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else PackedByteArray()


static func _sha_bytes(b: PackedByteArray) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode()


## The list's name carries PARTS_LIST, raised whenever the games out there must stop fetching parts:
## "parts2" when the clean-up that took an update's parts mid-download was mended (_tidy_parts), and
## "parts3" when updates stopped restarting with --main-pack (see the top). A release carries no list
## under an older name, so a game from before takes the whole game's zip instead.
const PARTS_LIST := "parts3"


static func manifest_name() -> String:
	var v := Engine.get_version_info()
	return "Brelm-%s-godot%d.%d-%s-%s.json" % [os_name(), v.major, v.minor, LIBS, PARTS_LIST]


func _on_manifest(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	var m = null
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		m = JSON.parse_string(body.get_string_from_utf8())
	if signer() != null and _sha_bytes(body) != str(_signed.get(manifest_name(), "-")):
		m = null   # the list of parts is not the signed one: take nothing from it
	var q := plan_fetch(m, _assets, install_parts_dir(), PARTS_DIR, "v" + str(latest.get("version", ""))) if m is Dictionary and can_swap() else []
	if not q.is_empty():
		_queue = q
		_next_plan = m
		var total := 0
		for it in q:
			total += int(it.size)
		latest.pack_size = total     # what the update costs: the code pack and the changed parts only
		can_patch = true
		can_reinstall = false
	checked.emit()   # else the whole game (its zip), if it can be put in place here


## What a split update must fetch: its code pack, and each part not already in parts_dir nor in inst_dir
## (the parts as installed), of the right size. Empty if the list cannot be used (then the whole game).
## tag: the release the code pack must come from (its scripts are this version's own); parts may come from
## any release of the game, as one left unchanged is not published again.
static func plan_fetch(m: Dictionary, assets: Dictionary, inst_dir: String, parts_dir: String, tag := "") -> Array:
	var q := []
	var code = m.get("code")
	if not (code is Dictionary) or str(m.get("libs", "")) != LIBS:
		return []
	var cu := _asset_url(code, assets, tag)
	if cu == "":
		return []
	q.append({"url": cu, "dest": NEXT, "size": int(code.get("size", 0)), "sha": str(code.get("sha256", ""))})
	for p in m.get("parts", []):
		if not (p is Dictionary):
			return []
		var n := str(p.get("name", ""))
		if n == "" or not _plain_name(n):
			return []
		if _has_part(parts_dir.path_join(n), int(p.get("size", -1))) or _has_part(inst_dir.path_join(n), int(p.get("size", -1))):
			continue
		var u := _asset_url(p, assets)
		if u == "":
			return []
		q.append({"url": u, "dest": parts_dir + n, "size": int(p.get("size", 0)), "sha": str(p.get("sha256", ""))})
	return q


static func _has_part(path: String, size: int) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	return f != null and f.get_length() == size


## A file of the list: from this release's own files, or (a part left as it was) from an earlier
## release of the game. Never from anywhere else.
static func _asset_url(e: Dictionary, assets: Dictionary, tag := "") -> String:
	var n := str(e.get("name", ""))
	var u := ""
	if assets.get(n) is Dictionary:
		u = str(assets[n].get("url", ""))
	if u == "":
		u = str(e.get("url", ""))
	return u if release_file(u, tag) else ""


const PACK_HOME := "https://github.com/" + REPO + "/releases/download/"
## The game's own page on GitHub: the only place "Open release page" may take the player.
const REPO_PAGE := "https://github.com/" + REPO + "/"


## Whether a web address is a file of this game's own releases: PACK_HOME, then <tag>/<name>, each plain
## (letters, digits, . _ - +), nothing more. A bare prefix test is not enough: "../" or an escaped one
## after it could reach another repository's files on a server that tidies the path. tag: if given, the
## release the file must belong to.
static func release_file(u: String, tag := "") -> bool:
	var home := pack_home()
	if not u.begins_with(home):
		return false
	var bits := u.substr(home.length()).split("/")
	if bits.size() != 2 or not _plain_name(bits[0]) or not _plain_name(bits[1]):
		return false
	return tag == "" or bits[0] == tag


## A plain file or folder name: letters, digits, . _ - + only, and not . or .. alone.
static func _plain_name(n: String) -> bool:
	if n == "" or n == "." or n == ".." or n.begins_with(".."):
		return false
	for c in n:
		if not ((c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c in [".", "_", "-", "+"]):
			return false
	return true


## Where this game's own release files are; a test (a debug build only) may point it at a local server.
static func pack_home() -> String:
	if OS.is_debug_build() and OS.get_environment("BRELM_PACK_HOME") != "":
		return OS.get_environment("BRELM_PACK_HOME")
	return PACK_HOME


## The SHA-256 GitHub gives a release asset ("sha256:<hex>"), as plain hex; empty if none.
static func _sha_of(digest) -> String:
	var d := str(digest) if digest != null else ""
	return d.trim_prefix("sha256:").to_lower() if d.begins_with("sha256:") else ""


## The SHA-256 of a file, read in pieces.
static func file_sha256(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	while f.get_position() < f.get_length():
		ctx.update(f.get_buffer(1 << 20))
	f.close()
	return ctx.finish().hex_encode()


## The whole pack this build could start from with --main-pack: no longer fetched (see the top), and no
## longer published, so an updater from before 0.48 takes the whole game's zip instead.
static func pack_name() -> String:
	var os := "macOS" if OS.get_name() == "macOS" else "Windows" if OS.get_name() == "Windows" else OS.get_name()
	var v := Engine.get_version_info()
	return "Brelm-%s-godot%d.%d-%s.pck" % [os, v.major, v.minor, LIBS]


# ------------------------------------------------------------------ checking the game's files

var _check_thread: Thread


## Reads every fetched part this game runs on and sets it beside the hash it was published with; any
## that differ are fetched again (they go in place on the next start). Answers with files_checked.
func check_files() -> void:
	if busy or (_check_thread != null and _check_thread.is_alive()):
		return
	if not on_code_pack:
		files_checked.emit(true, "This game runs as it was installed. If something in it is broken, install it again from the release page; your saves stay.")
		return
	var live = JSON.parse_string(_read_or(LIVE_PARTS)) if FileAccess.file_exists(LIVE_PARTS) else null
	if not (live is Dictionary):
		files_checked.emit(true, "There is no list to check this version's files against. Next update, there will be.")
		return
	var todo := []
	for p in live.get("parts", []):
		if p is Dictionary and parts_from.get(str(p.get("name", ""))) is String and parts_from[str(p.name)] != "install":
			todo.append(p)
	busy = true
	_check_thread = Thread.new()
	_check_thread.start(_hash_parts.bind(todo))


func _hash_parts(todo: Array) -> void:
	var bad := []
	for p in todo:
		var path := PARTS_DIR + str(p.name)
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null or f.get_length() != int(p.get("size", -1)) or file_sha256(path) != str(p.get("sha256", "")):
			bad.append(p)
	_checked_parts.call_deferred(bad)


func _checked_parts(bad: Array) -> void:
	_check_thread.wait_to_finish()
	busy = false
	if bad.is_empty():
		files_checked.emit(true, "All the game's files are whole.")
		return
	_queue = []
	for p in bad:
		var u := str(p.get("url", ""))
		if not u.begins_with(pack_home()):
			u = pack_home() + "v%s/%s" % [current, str(p.name)]
		_queue.append({"url": u, "dest": PARTS_DIR + str(p.name), "size": int(p.get("size", 0)), "sha": str(p.get("sha256", ""))})
	_q_total = 0
	for it in _queue:
		_q_total += int(it.size)
	_q_done = 0
	_repairing = true
	busy = true
	files_checked.emit(false, "%d of the game's files were damaged. Fetching them again..." % bad.size())
	_fetch_next()


## Fetches again the parts this version names that were nowhere to be found (parts_missing): from where
## the list of this version's parts says (live-parts.json, kept since its update), else from this
## version's own release. They go to user://update/parts/; finished follows, then a restart takes them in.
func mend_missing() -> void:
	if busy or parts_missing.is_empty():
		return
	var live = JSON.parse_string(_read_or(LIVE_PARTS)) if FileAccess.file_exists(LIVE_PARTS) else null
	var known := {}
	if live is Dictionary:
		for p in live.get("parts", []):
			if p is Dictionary:
				known[str(p.get("name", ""))] = p
	_queue = []
	for n in parts_missing:
		var p: Dictionary = known.get(n, {"name": n})
		var u := str(p.get("url", ""))
		if not release_file(u):
			u = pack_home() + "v%s/%s" % [current, n]
		_queue.append({"url": u, "dest": PARTS_DIR + n, "size": int(p.get("size", 0)), "sha": str(p.get("sha256", ""))})
	DirAccess.make_dir_recursive_absolute(PARTS_DIR)
	_q_total = 0
	for it in _queue:
		_q_total += int(it.size)
	_q_done = 0
	_repairing = true
	busy = true
	files_checked.emit(false, "%d of the game's files are missing. Fetching them again..." % _queue.size())
	_fetch_next()


# ------------------------------------------------------------------ a whole new game

## The release's zip for this platform; none for macOS (an app may not be rewritten from inside).
static func zip_name() -> String:
	match os_name():
		"Windows": return "Brelm-Windows.zip"
		"Linux": return "Brelm-Linux.zip"
	return ""


## The installed game's folder may be written to (the installer puts it in the player's own programs).
static func install_dir_writable() -> bool:
	var testing := OS.is_debug_build() and OS.get_environment("BRELM_PACK_HOME") != ""
	if zip_name() == "" or (OS.has_feature("editor") and not testing):
		return false
	var t := OS.get_executable_path().get_base_dir().path_join(".brelm-write-test")
	var f := FileAccess.open(t, FileAccess.WRITE)
	if f == null:
		return false
	f.close()
	DirAccess.remove_absolute(t)
	return true


## Fetches the whole game (a new engine or plugin came in) and unpacks it beside the saves.
func download_install() -> void:
	if busy or not can_reinstall:
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	_clear_install()
	_queue = [{"url": latest.zip_url, "dest": INSTALL_ZIP, "size": int(latest.zip_size), "sha": str(latest.get("zip_sha", "")), "zip": true}]
	_q_total = int(latest.zip_size)
	_q_done = 0
	_repairing = false
	busy = true
	_fetch_next()


## Unpacks the fetched zip into INSTALL_DIR. False if it would not open or held a path out of it.
func _unpack_install() -> bool:
	var z := ZIPReader.new()
	if z.open(ProjectSettings.globalize_path(INSTALL_ZIP)) != OK:
		return false
	var root := ProjectSettings.globalize_path(INSTALL_DIR)
	var ok := true
	for name in z.get_files():
		if name.ends_with("/"):
			continue
		if name.begins_with("/") or ".." in name.replace("\\", "/").split("/") or ":" in name or "\\" in name:
			ok = false
			break
		var out := root.path_join(name)
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		var f := FileAccess.open(out, FileAccess.WRITE)
		if f == null:
			ok = false
			break
		f.store_buffer(z.read_file(name))
		f.close()
	z.close()
	DirAccess.remove_absolute(INSTALL_ZIP)
	return ok and FileAccess.file_exists(root.path_join(OS.get_executable_path().get_file()))


## Starts the little script that waits for this game to close, copies the whole new game over it and
## starts it, then ends this game. False if it could not be started.
func _run_install() -> bool:
	var src := ProjectSettings.globalize_path(INSTALL_DIR).trim_suffix("/")
	var dst := OS.get_executable_path().get_base_dir()
	return _put_in_place(
		["xcopy \"%s\\*\" \"%s\\\" /E /Y /Q /R >nul" % [src.replace("/", "\\"), dst.replace("/", "\\")]],
		["cp -rf %s/. %s/" % [_sh(src), _sh(dst)], "chmod +x %s; chmod +x %s/*.sh 2>/dev/null" % [_sh(OS.get_executable_path()), _sh(dst)]],
		reinstall_ready)


## Starts the little script that puts the fetched code pack in place of the one beside the program once
## this game has closed, and starts it, then ends this game. False if it could not be started (then
## nothing has changed).
func _apply_and_go() -> bool:
	var v := _read(NEXT_VERSION)
	var src := ProjectSettings.globalize_path(NEXT)
	var dst := install_pack_path()
	var ok := _put_in_place(
		["copy /Y \"%s\" \"%s\" >nul && del \"%s\"" % [src.replace("/", "\\"), dst.replace("/", "\\"), src.replace("/", "\\")]],
		["cp -f %s %s && rm -f %s" % [_sh(src), _sh(dst), _sh(src)]],
		v)
	if not ok:
		push_warning("Updater: could not start putting %s in place." % v)
		return false
	DirAccess.remove_absolute(NEXT_VERSION)
	DirAccess.remove_absolute(LIVE_PARTS)
	if FileAccess.file_exists(NEXT_PARTS):
		DirAccess.rename_absolute(NEXT_PARTS, LIVE_PARTS)
	return true


## The script both of the above use: wait for this game to end (a minute at most), run the copy lines,
## start the program again. installing.txt names the version it should come up as (checked on start).
func _put_in_place(win_copy: Array, sh_copy: Array, want: String) -> bool:
	var exe := OS.get_executable_path()
	var pid := str(OS.get_process_id())
	var args := restart_args()
	var script := ProjectSettings.globalize_path(DIR)
	var started := 0
	if os_name() == "Windows":
		script = script.path_join("put-in-place.bat")
		var lines := PackedStringArray([
			"@echo off",
			"rem Brelm's updater: puts the new version in place once the game has closed, then starts it.",
			"set n=0",
			":wait",
			"tasklist /FI \"PID eq %s\" 2>nul | find \" %s \" >nul || goto copy" % [pid, pid],
			"set /a n+=1",
			"if %n% GEQ 60 goto copy",
			"timeout /t 1 /nobreak >nul",
			"goto wait",
			":copy"])
		lines.append_array(PackedStringArray(win_copy))
		lines.append("start \"\" \"%s\" %s" % [exe.replace("/", "\\"), " ".join(Array(args).map(func(a): return "\"%s\"" % str(a).replace("\"", "")))])
		lines.append("")
		_write(script, "\r\n".join(lines))
		started = OS.create_process("cmd.exe", ["/c", script.replace("/", "\\")])
	else:
		script = script.path_join("put-in-place.sh")
		var lines := PackedStringArray([
			"#!/bin/sh",
			"# Brelm's updater: puts the new version in place once the game has closed, then starts it.",
			"n=0",
			"while kill -0 %s 2>/dev/null && [ $n -lt 60 ]; do sleep 1; n=$((n+1)); done" % pid])
		lines.append_array(PackedStringArray(sh_copy))
		lines.append("exec %s %s" % [_sh(exe), " ".join(Array(args).map(func(a): return _sh(str(a))))])
		lines.append("")
		_write(script, "\n".join(lines))
		started = OS.create_process("/bin/sh", [script])
	if started <= 0:
		return false
	_write(DIR + "installing.txt", want)
	# A planned stop, not a crash: take down the "still running" flag (scripts/report.gd) first, or the
	# new start finds it and offers to send a crash report for the update
	if FileAccess.file_exists("user://running"):
		DirAccess.remove_absolute("user://running")
	get_tree().quit()
	return true


## A word for the shell, quoted so nothing in it (a space, a quote, a $) is read as the shell's own.
static func _sh(t: String) -> String:
	return "'%s'" % t.replace("'", "'\\''")


func _clear_install() -> void:
	if DirAccess.dir_exists_absolute(INSTALL_DIR):
		_rm_tree(ProjectSettings.globalize_path(INSTALL_DIR))
	DirAccess.remove_absolute(INSTALL_ZIP)
	DirAccess.remove_absolute(INSTALL_ZIP + ".part")
	DirAccess.remove_absolute(INSTALL_VERSION)


static func _rm_tree(path: String) -> void:
	for d in DirAccess.get_directories_at(path):
		_rm_tree(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


# ------------------------------------------------------------------ fetching

func download() -> void:
	if busy or not can_patch:
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	DirAccess.make_dir_recursive_absolute(PARTS_DIR)
	if _queue.is_empty():
		return
	_q_total = 0
	for it in _queue:
		_q_total += int(it.size)
	_q_done = 0
	_repairing = false
	busy = true
	_fetch_next()


## Starts the next file of the fetch.
func _fetch_next() -> void:
	var it: Dictionary = _queue[0]
	_dl.download_file = str(it.dest) + ".part"
	if _dl.request(str(it.url), ["User-Agent: Brelm-updater"]) != OK:
		busy = false
		finished.emit(false, "The road to the new version could not be opened.")


func cancel() -> void:
	if busy:
		_dl.cancel_request()
		busy = false
		if not _queue.is_empty():
			DirAccess.remove_absolute(str(_queue[0].dest) + ".part")


func _on_download(result: int, code: int, _h: PackedStringArray, _body: PackedByteArray) -> void:
	if _queue.is_empty():
		busy = false
		return
	var it: Dictionary = _queue[0]
	var dest := str(it.dest)
	var part := dest + ".part"
	var size := 0
	if FileAccess.file_exists(part):
		var f := FileAccess.open(part, FileAccess.READ)
		size = f.get_length()
		f.close()
	var ok := result == HTTPRequest.RESULT_SUCCESS and code == 200 and size > 0
	if ok and int(it.size) > 0 and size != int(it.size):
		ok = false
	if ok and str(it.get("sha", "")) != "" and file_sha256(part) != str(it.sha):
		ok = false   # not the file that was published
	if ok and signer() != null and str(it.get("sha", "")) == "":
		ok = false   # this game takes only files whose SHA-256 a signed list gave
	if not ok or not (_looks_like_zip(part) if it.get("zip", false) else _looks_like_pack(part)):
		busy = false
		DirAccess.remove_absolute(part)
		finished.emit(false, "The download failed. Try again later.")
		return
	# A part in use (repaired while the game runs on it) waits beside it; anything else goes in place
	var to := dest + FIX if _repairing and FileAccess.file_exists(dest) else dest
	DirAccess.remove_absolute(to)
	DirAccess.rename_absolute(part, to)
	_q_done += size
	_queue.pop_front()
	if not _queue.is_empty():
		_fetch_next()
		return
	busy = false
	if it.get("zip", false):
		if not _unpack_install():
			_clear_install()
			finished.emit(false, "The new version would not unpack. Try again later.")
			return
		_write(INSTALL_VERSION, latest.version)
		reinstall_ready = latest.version
		can_reinstall = false
		finished.emit(true, "Version %s is ready. Restart to walk it." % latest.version)
		return
	if _repairing:
		_repairing = false
		mended = true
		finished.emit(true, "Game files mended. Restart to use them.")
		return
	if _next_plan.is_empty():
		DirAccess.remove_absolute(NEXT_PARTS)
	else:
		_write(NEXT_PARTS, JSON.stringify(_next_plan))
	_write(NEXT_VERSION, latest.version)
	staged = latest.version
	can_patch = false
	finished.emit(true, "Version %s is ready. Restart to walk it." % latest.version)


func _looks_like_zip(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var magic := f.get_32()
	f.close()
	return magic == 0x04034b50    # "PK\3\4"


func _looks_like_pack(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var magic := f.get_32()
	f.close()
	return magic == 0x43504447    # "GDPC"


## Saves, then puts the fetched version in place and starts it (or starts again on mended files).
func restart() -> void:
	if mended and staged == "" and reinstall_ready == "":
		if Game.has_method("save"):
			Game.save()
		relaunch()
		return
	if reinstall_ready != "" and staged == "":
		if Game.has_method("save"):
			Game.save()
		if not _run_install():
			finished.emit(false, "The new version could not be put in place. Download it from the release page.")
		return
	if staged == "" or not FileAccess.file_exists(NEXT):
		return
	if Game.has_method("save"):
		Game.save()
	if not _apply_and_go():
		finished.emit(false, "The new version could not be put in place. Download it from the release page.")


## Starts this program again and ends this one: on the fetched version if one waits, else as it runs now.
## For the dedicated server's Restart. False if the new start could not be made.
func relaunch() -> bool:
	if staged != "" and FileAccess.file_exists(NEXT) and _apply_and_go():
		return true
	var args := restart_args()
	if FileAccess.file_exists("user://running"):
		DirAccess.remove_absolute("user://running")
	if OS.create_process(OS.get_executable_path(), args) > 0:
		get_tree().quit.call_deferred()
		return true
	var f := FileAccess.open("user://running", FileAccess.WRITE)   # still running after all
	if f:
		f.store_string(current)
	push_warning("Updater: could not start again.")
	return false


## What this game was started with, for starting it again.
static func restart_args() -> PackedStringArray:
	var args := PackedStringArray()
	if DisplayServer.get_name() == "headless":    # a dedicated server keeps running without a window
		args.append("--headless")
	# Godot hides its own options from get_cmdline_args(), so carry the renderer over by hand
	# (compatibility mode starts on OpenGL, and must restart on it too)
	if DisplayServer.get_name() != "headless" and RenderingServer.get_rendering_device() == null:
		args.append_array(["--rendering-driver", "opengl3"])
	args.append_array(OS.get_cmdline_args())
	var user := OS.get_cmdline_user_args()
	if user.size() > 0:
		args.append("--")
		args.append_array(user)
	return args


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path).strip_edges()


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(text)
		f.close()


## The game came up on this version.
func mark_booted() -> void:
	_tidy_parts()
	if failed != "" and compare(current, failed) >= 0:
		failed = ""
		DirAccess.remove_absolute(FAILED)


## Takes away fetched parts that neither this version nor the one waiting needs.
## Never while a fetch runs: the parts it has already fetched are no longer in _queue, and the list that
## names them (NEXT_PARTS) is written only once the last file is in. This runs half a minute after start
## and on every return to the title, so in 0.43 and 0.44 it took the parts of any update that was still
## downloading then, and the restart found them gone and fell back to the installed game.
func _tidy_parts() -> void:
	if busy or not DirAccess.dir_exists_absolute(PARTS_DIR):
		return
	var keep := {}
	for p in my_plan().get("parts", []):
		keep[str(p.get("name", ""))] = true
	for p in _next_plan.get("parts", []):
		if p is Dictionary:
			keep[str(p.get("name", ""))] = true
	if FileAccess.file_exists(NEXT_PARTS) and FileAccess.file_exists(NEXT):
		var nx = JSON.parse_string(_read(NEXT_PARTS))
		if nx is Dictionary:
			for p in nx.get("parts", []):
				if p is Dictionary:
					keep[str(p.get("name", ""))] = true
	for f in DirAccess.get_files_at(PARTS_DIR):
		var n := f.trim_suffix(FIX).trim_suffix(".part")
		if not keep.has(n):
			DirAccess.remove_absolute(PARTS_DIR + f)


func _read_or(path: String) -> String:
	return _read(path) if FileAccess.file_exists(path) else ""


func _clear_next() -> void:
	DirAccess.remove_absolute(NEXT)
	DirAccess.remove_absolute(NEXT_VERSION)


## Compares versions like 0.3.0-alpha: numbers first, then a release outranks its pre-releases.
static func compare(a: String, b: String) -> int:
	var pa := a.split("-", true, 1)
	var pb := b.split("-", true, 1)
	var na := pa[0].split(".")
	var nb := pb[0].split(".")
	for i in maxi(na.size(), nb.size()):
		var x := int(na[i]) if i < na.size() else 0
		var y := int(nb[i]) if i < nb.size() else 0
		if x != y:
			return 1 if x > y else -1
	var ta := pa[1] if pa.size() > 1 else ""
	var tb := pb[1] if pb.size() > 1 else ""
	if ta == tb:
		return 0
	if ta == "":
		return 1
	if tb == "":
		return -1
	return 1 if ta > tb else -1
