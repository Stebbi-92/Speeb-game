# Brelm's voices

Every spoken line in Brelm is recorded ahead of time with VoxCPM2 (Apache-2.0), each person in a voice of
their own designed from their voice facts in the bible. Two programs do it:

| File | Runs where | Does |
| --- | --- | --- |
| `export_lines.py` | anywhere (standard library only) | Reads the bible and the game and writes `manifest.json`: every voice with its description and stage, every line with its speaker, style and clip id |
| `render_voices.py` | the PC with the graphics card | Works through the manifest, stage by stage, saving its progress after every clip |
| `run.bat` | Windows | Double-click: carries on from where it stopped, then shows where it stands |

## Where the lines come from

- `docs/bible/13b-town-voices.md`: each town's named people, roll folk and crowd voices, their lines, and the
  `Voice:` line under each speaker. Crowd voices read the town's shared lines and the barks their `Says:` line names.
- `docs/bible/day-books/*.md`: the Voice facts tables (age, gender, body, temper, how they sound).
- `docs/bible/13-voices-and-barks.md`: the shared barks, by role, hour, weather and so on.
- `docs/bible/16-road-lines.md`, section 12, and `docs/bible/13-voices-and-barks.md`, section 20: the wounded. Six
  bandits and two of the Unlit have voices of their own. These shared lines are dealt out: no two bandits, and no two
  people of one town, get the same one, and a townsperson gets at most one for each kind of wound.
- `docs/bible/13c-wound-lines.md`: what each person says when hurt that nobody else says, two lines for each kind of
  wound, under the name of the voice. The exporter stops if a line is there twice or a name fits no voice. Every one has a style note for pain and fear (`STYLE`, "wounded …" and "unlit …").
- `world/spared.gd`: the four lines of a Hearthless who was spared and is met again, for each of the four men of the
  road who can be the one. They are recorded with the wounded ("Wound and fear lines").
- `world/quests.gd`: the quest dialogue, in stage 1. That is the beacon road's and the stories' answers
  (`say`, `last`) by the person in `who`, and each story's `pitch` by its giver. Long answers are recorded one
  paragraph per clip, the way the talk window shows them. The pilgrim's own `ask` lines are not voiced, and a
  paragraph the game fills in at play (`{…}`, `%s`) keeps the murmur.
- The talk window's other answers (`TALK` in `export_lines.py`): the services (the healer, the smith, the coffer, the
  stable, the captain, the archive, the pit), the road ledger's ends and the bands' own people (Thora, Ennis, Idris,
  Bair, Ileana, Nell, Solveig, Benedek, Corra), the Guild Post, the Crossing's people, the festivals, the wanted
  notices, the rebuilding, Brynja's verses and Ione's riddle. Each entry names a const or a function, who says it and
  how: where a line has narration round the words (`Thora reads it twice. "Say it with me."`), only the quoted words
  are recorded, and the game (`WVoices.said`) plays those and passes over the narration. A line filled in at play
  keeps the murmur.
- `world/places.gd`: the talk window's greet, about and rumour lines. A `<dir:…>` in a rumour is recorded once
  for each compass word, so whichever direction the game fills in has a recording.

Run `python tools/voices/export_lines.py` after any of these change and commit the new manifest. The renderer
records only what is new or changed: a clip's id is the md5 of `"<voice id>\n<text>"`, first 16 hex characters,
so changed words get a new id and are never played over an old recording.

A voice with no facts yet is listed as waiting. The renderer skips it until a newer manifest has its facts.

## Stages

1. **Stage 1:** the 20 people the player hears most (listed at the top of Town voices), then everyone with a talk window.
2. **Stage 2:** every other named person, the roll folk, and the crowd voices with the shared barks.

Each stage runs: design its voices → wait for approval → record every line → pack
`work/upload/brelm-voices-stage<N>.zip`. Stage 2 starts only after `render_voices.py uploaded 1`. If an
uploaded stage later gets new work (new lines, a voice re-approved, facts that arrived late), it's taken up
again before any later stage and packed again in full.

## On the PC

```
python render_voices.py status          where it stands, per stage, with time left
python render_voices.py                 the next thing to do (run.bat does this)
python render_voices.py approve-all     keep every new voice's pick (review.html lets you listen first)
python render_voices.py approve <voice> 2    use candidate 2 instead; its lines are recorded again
python render_voices.py redesign <voice>     three new candidates
python render_voices.py uploaded 1      stage 1's zip is uploaded; go on to stage 2
```

Ctrl+C, a crash or a reboot loses at most the clip being recorded. Everything is in `work/`: `state.db`
(progress), `voices/<id>/` (the candidates and the chosen `ref.wav`), `out/voice/<id>/<clip>.ogg` (the
recordings, 48 kHz mono, dry), `review.html`, `to_listen.txt` (clips whose words never matched exactly) and `upload/`.

Each line is checked by Whisper `small.en`: the words heard must match the line (≥ 0.90) and the pace must
be plausible. Otherwise it's taken again, up to three times. The best take is kept either way, and clips that
never pass are listed for a listen.

Setup: a CUDA build of PyTorch for your driver, then `pip install -r requirements.txt`, ideally in `.venv`
beside these files (run.bat uses it if it's there). The model (about 5 GB) downloads on the first run, into
`work/cache` or the folder named by `BRELM_VOICE_CACHE`.

## In the game

Each zip holds `voice/<voice id>/<clip id>.ogg` and `voice/index_stage<N>.json` (the clip list and which voice
each talk-window person has). They go into `assets/voice/`. Every spoken line plays from an `AudioStreamPlayer3D`
on the speaker's head, never as flat sound, so turning or moving changes it. A line with no recording falls back
to the murmur. A line heard in a recorded voice is not written over the speaker's head unless the player turns
on "Words over people's heads" (Settings, Reading; off by default). A murmured line still is.

In a release the clips travel in update parts of their own (`voice0`–`voice7` in `tools/split_pack.py`,
shared out by voice id), not in the code pack: a player fetches them once, and new lines for a few people
later change only the parts those people are in. `CASES=voices bash tools/update_test.sh` tests an update
with them (`python3 tools/voices/fake_clips.py` makes stand-ins of stage 1's size; `clean` takes them out).

## The test pack

`run.bat samples` makes a short pack of other kinds of voice work, to hear what VoxCPM2 does well before any of it is planned: raid shouts, a market crowd bed, the cast-out at a gate, a cheering pit, Brother Tull's spoken office, a three-voice chant, three great ones' last words and one try at the Sand Choir singing. What it says is in `samples.json`; how it is mixed is in `samples.py`. It reads the renderer's approved voices and designs the rest into `work/samples/`, so it never changes the renderer's progress. Open `work/samples/samples.html` to listen. `run.bat samples again` makes it fresh. It needs the graphics card, so don't run it while the renderer is running.

## Settings (Dec 24 listening test)

Stefan's pick from the A/B test ("E"): every voice is designed and every line recorded at 25 diffusion steps (`BRELM_STEPS`), and plain lines use Hi-Fi cloning: the voice's reference clip together with its exact words, the design line in `about.json`. Lines with a style note, such as shouts and "urgent", use reference-only cloning, because Hi-Fi copies the reference's calm delivery and lost the words in the test. Voices approved before the change are kept. Any clip made with older settings is recorded again as the run goes, and `status` shows how many are left. It takes about twice as long as before.

## The control page

Double-click `gui.bat` (or run `python gui.py`) and it opens in your browser at http://127.0.0.1:8765. Only this computer can reach it. Keep its window open while you use it.

- **Progress:** start and stop, each stage's progress and time left, and the live log. If the renderer crashes it is started again, as `run.bat` does.
- **Approve:** the approval round, one voice at a time. Each candidate says its design line and, by default, two of the person's real lines cloned the way they'd be recorded (a styled line such as a shout where they have one, since that is where voices differ most). Pick buttons (or keys 1–3), skip, back, undo a pick, and a count of voices approved, waiting for you and still to design, with a number on the tab. "None of these" sends the voice back for new candidates, with reasons such as "Too robotic" or "Too young" that add a few words to its description (kept in `work/feedback.json`). Picks and send-backs work while the renderer runs: it takes them up within a minute, and with nothing else to do it waits for your picks instead of stopping (`--no-wait` ends instead). The `trials` setting is how many real lines each candidate says (0 turns them off); each trial line adds about a recording per candidate to designing a voice.
- **Trailer:** the trailer's narrator and lines (`trailer.json`, kept apart from `manifest.json`). **Record the trailer voice** runs `go --trailer`: it designs the narrator, waits for your pick on that tab, records only those lines and stops, without packing or touching any stage. Each take is kept in `work/trailer/takes/`, and the one in use is `work/trailer/<key>.wav` (48 kHz mono, dry) for the trailer's film script. **Another take** records one line again; **Use this one** puts an earlier take back.
- **Record these first:** a card per group of lines that can jump the queue (`FOCUS` in `render_voices.py`; for now the wound and fear lines of hurt townsfolk, bandits and the Unlit). Its button runs `go --focus <name>`: only the voices that speak those lines are designed, you pick them on Approve, those lines are recorded first, and then the job carries straight on with everything else, as Start does. Every stage but the last goes on to the next instead of waiting for picks or an upload: it is packed, and a voice picked later is recorded then, before the later stage carries on. Only the last stage waits for your picks. `--no-wait` makes a run end instead.
- **Voices:** listen to every voice's candidates and choose one, approve every pick, redesign a voice, edit its description (saved in `work/descriptions.json`; "Back to the bible's" undoes it), go back to an earlier voice, and listen to the lines the word check wasn't sure of.
- **Settings:** steps, guidance, Hi-Fi cloning, candidates, tries per line and the word check (saved in `work/settings.json`).
- **Compare:** the same lines in up to four voices, made several ways (`ab.py`). Listen side by side, use a way's settings, or adopt a freshly designed voice.
- **Samples:** make the test pack and edit what it says.
- **Upload:** pack a stage, copy the clips into your speeb-game folder, commit and push a branch, with the steps for GitHub Desktop or for sending the zip to Claude.

Don't run `run.bat` at the same time: both use the graphics card.

## Long runs

The renderer is built to run for days unattended:

- **An error on a line** (from the model, not a crash) is written to `work/errors.log`, graphics memory is freed and the line tried again. After 3 errors the line is set aside as failed and the run goes on. If 4 lines in a row fail, the model is loaded afresh; if that happens 3 times, the process hands over to a fresh one.
- **A hard crash** (the process dies) is started again by `run.bat` or the control page: in 10 seconds, or after 5 minutes if 5 crashes come close together. A line that crashes it 3 times is set aside. "Try set-aside lines again" (or `retry-failed`) gives those another go.
- **A hang** (no progress for 20 minutes) ends the run so it starts fresh. That counts as a crash on that line.
- **Every 400 lines** it hands over to a fresh process, to keep memory clean.
- **The PC is kept awake** while it works. A disk with less than 1.5 GB free pauses it until there is room.
- The page and the renderer talk through `work/live.json` (what it is doing, with a beat every 4 seconds) and `work/control.json` (pause, resume, stop). So Pause and Stop on the page work even when it was started from `run.bat`.
