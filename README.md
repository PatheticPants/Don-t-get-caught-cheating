# Don't get caught cheating

A Roblox classroom game. You sit a test you have not studied for, a teacher patrols the room, and you
pass by any means you can get away with.

![Pods](docs/pods.jpg)

![Screens from the first build, before the pods](docs/screens.jpg)

## How it plays

Each round is one test: 14 s of intermission, 150 s of exam, 14 s of results. There are 8 questions
(two a well-read student knows, six that almost nobody does), two per page, in two forms (A and B) so your neighbour's answers are not always yours. Desks sit in pods
of four, two pairs facing each other, so there is always someone beside you and someone across.

| Key | Action | Risk |
|---|---|---|
| W | Look at your paper and click answers | none |
| F | Phone: photograph the page, then hide it in your lap while it solves (8 s) | high while aiming, medium in your lap |
| Q (hold) | Peek at the answer sheet beside you | high; the neighbour may notice and cover up, and a kid in a tie tells the teacher |
| E (hold) | Peek at the sheet across the table | higher: you are stretched over the desks |
| G | Throw a paper ball so the teacher goes to investigate | high for a moment |
| S | Look up and act natural | none |

On a phone or tablet the six buttons along the bottom do the same jobs (hold the two PEEK buttons), you
drag to look around, tap answers on the paper, and tap the test to take the photo. The game is locked to
landscape.

The teacher has a vision cone. Being seen in a risky pose fills the suspicion bar; the eye on the HUD
opens as the teacher's attention gets close. A full bar means caught: an F and no coins. Teachers
rotate between rounds (Mr. Dozer, Ms. Hawk, Coach Brick) and differ in speed, eyesight and habits.
Classmates are NPCs with their own skill (the ones in glasses are worth copying), replaced by real
players as they join: each player takes a classmate's seat (a pod at a time), the classmate comes back
when they leave, and anyone who joins with 45 s or more of a test left sits it straight away. The server
holds 24 players, one per desk. Once per test the teacher may step out of the room, which is a free
window unless it is a fake-out.

Coins from grades buy upgrades in the School Shop between tests. One item costs Robux: the game pass
"QuizWiz Pro" (60 Robux, id in `Constants.GamePasses`) halves the phone's solving time.

## Layout

```
src/                         Luau source, pushed into Studio by tools/sync.py
  ReplicatedStorage/Shared/  Constants, TeacherMath (shared vision maths), CharacterBuilder
  ServerScriptService/       GameManager + Services (Round, Teacher, Data, Remotes)
  ServerStorage/Modules/     QuestionBank (answers never leave the server)
  StarterPlayerScripts/      ClientController + Client (CameraRig, DeskView, PhoneView, World, Hud, Audio)
studio/                      Scripts that build the classroom and set place settings
blender/                     classroom_kit.blend, the scripts that model it, and the exported .glb
audio/sfx/                   16 sound effects (ElevenLabs), with their Roblox asset ids in asset_ids.txt
tools/                       Small MCP client and helpers used to drive Studio and Blender
```

The server is authoritative. The client only sends requests (`SetPose`, `SetAnswer`, `SnapPhoto`,
`ThrowBall`, `HandIn`, `BuyUpgrade`); every argument is validated and rate limited, and the teacher's
movement is published as segments that both sides evaluate with the same maths.

## Working on it

1. Open the place in Roblox Studio with the Studio MCP server enabled.
2. Edit files under `src/`, then run `python tools/sync.py` (stop Play first).
3. Press Play. Saving needs "Enable Studio Access to API Services"; without it the game uses
   temporary data and says so in the console.

Studio-only test hooks: `workspace:SetAttribute("DgccNoCatch", true)` on the server stops suspicion
rising, the client's `ReplicatedStorage.DgccDebug` BindableEvent can set poses, answer and hand in, and
`ServerStorage.DgccServerDebug` can act as any player or trigger the step-out and a tattling classmate.

Touch can be tested in Studio: `tools/dev_set.lua` (Edit mode) switches the viewport to an iPad, and
`tools/dbg_touch.lua` (server, during Play) makes the HUD act as if no keyboard were attached. The desk
papers must keep `CanQuery` on, or taps never reach their SurfaceGuis. Studio stops drawing frames when
the monitor sleeps, which hangs screenshots; `tools/display_awake.ps1` keeps it on.

Multiplayer can be tested without a second account: `tools/mp_start.lua` (run in Edit mode) starts a
Studio test with simulated players, and the other `tools/mp_*.lua` files inspect it. Studio only
answers scripts for the window it has in front, so a client must leave before the server can be queried.

To rebuild the meshes, open `blender/classroom_kit.blend`, run the scripts in `blender/scripts/` in
order and export with `export_all.py`.
