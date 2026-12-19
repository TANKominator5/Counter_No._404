# Counter No. 404 — design

The player enters a fictional government office carrying an Approval Request
Letter. It is the reference for the student's personal and school details.

## The applicant's route

Start at Main Approval (04). The main officer opens the file and reveals one
requirement at a time. Only revealed missions appear in the journal.

1. **High School Certificate:** At Education (01), inspect the letter and enter
   the Birth Certificate Number and High School ID. Use any Xerox machine
   and file the photocopy with the main officer.
2. **Residential Certificate:** Compare Housing's record (02) with the letter.
   Request a Revocation and Correction Form and supply both spellings. The old
   record stays in the folder marked revoked. Copy and file the corrected certificate.
3. **Civilian ID:** Attach both originals at Civilian Identification (03),
   confirm the personal information and submit. Collect the card after printing.
4. **Final approval:** Present the ID and letter at Main Approval. The officer
   checks them alongside the two filed photocopies and returns the signed letter.
   The receipt offers a restart or a return to the main menu.

## Handling papers

Select a paper in the folder, choose **Take out**, then **Inspect** to read
it. Only documents marked OUT are presented at a counter or copier. Return
extra papers to the folder before presenting a set. New documents arrive
loose and must be filed using **Put in folder**.

At Education, Housing and Civilian ID, the officer slides a form across the
desk. Click the ruled lines to type, then drag the mouse on the signature
line and choose **Hand back**. Use **Clear** to sign again. Opening the
folder or leaving the desk preserves unfinished entries for this session.
For Civilian ID, enter the date of birth and full name and take out exactly
the original school and corrected residential certificates.

## Other applicants

Five visitors each have three stops, spending 12–18 seconds at each desk
before walking to the next one. They finish in the waiting area. Aim at
someone and use Interact to hear about their application.

Choose **Any gossip?** during casual conversation, or ask an officer before
choosing a committee assignment. Each of the nine people has four disputes.
Advice travels to the other person, who reacts when you next speak. Their
first feud can also lead to a second choice and a reply to the instigator.
Completed topics stay closed for the rest of the run. Gossip is optional
and has no effect on scholarship eligibility.

Join behind the last person on the brass marks. The queue keeps your place
as it advances. Cutting ahead or trying to talk past someone gets you moved
aside; rejoin at the back. Talk to the offended visitor while they’re still
angry to apologise or provoke them. Leaving the lane gives up your place.

## Committee duty

Each of the four requirements starts with a hold at its issuing counter.
The office draws four different cases from a shuffled deck of five per run.
Objecting to the hold leads to a complaints interview and the same choice.

- Hear the full circular and interpret an exception. A wrong answer makes
  the officer repeat the reading. The answers change order on each attempt.
- Alternatively, collect an unrelated item at a random second counter and
  get a third officer to witness it. Quote the receipt back at the original
  desk. An incorrect code requires another witness visit.

The journal tracks the errand and suspended application step. The reference
number is printed on the witness receipt in the folder. Leaving
a conversation keeps the assignment. Clearing a hold once is enough, even
if a form is rejected or the player leaves before accepting the next task.

## Technical decisions

- Godot 4.7, GDScript and Forward+. One continuous scene with a reusable
  `CharacterBody3D` controller.
- Collision layers separate architecture, player, and aim targets. A single
  camera ray includes both world and interaction layers, including the copiers.
- Staff share one animated body and four interchangeable skinned portraits.
  Run `python tools/build_staff.py` with NumPy, SciPy, Pillow and embreex
  to regenerate `staff.glb` and the uniform textures. Local occlusion is
  baked into vertex colors. Desk lighting and wrist shadows are set up in
  Godot. The listening pose blends back to writing after an interaction.
- One scene-owned application session owns the quest state and document folder.
  `QuestManager` validates the forms, maintains separate applicant and officer
  inventories and creates fresh document resources for each session.
- Departments visited counts distinct administrative rooms entered.
  Processing time counts time in control of the player, excluding open panels.
- The UI is printed-office ephemera: dark ink and muted green on cream stock,
  with thin rules for form fields and burgundy reserved for official stamps.
  Controls are still legible and focusable as ordinary Godot controls.
- The greybox is built for scale and collision. Externally made models are
  installed separately from gameplay-owned collision and target anchors.

## Controls

| Control | Action |
| --- | --- |
| WASD / mouse | Walk / look |
| Shift | Walk briskly |
| E | Interact; continue or finish dialogue |
| Tab | Open or close the document folder |
| J | Open or close the quest journal |
| Esc | Open the pause menu or close a panel |

The office is one session. Starting a new application resets the documents and
the questline. No save system is required for this slice.

## Running from source

Open `project.godot` in the standard Godot 4.7 editor and press F5. The separate
controller sandbox is `scenes/levels/controller_test.tscn`.

From the project root, with `godot` pointing to the standard 4.7 console
executable:

```powershell
godot --headless --path . --editor --import --quit
godot --headless --path . --script res://tests/quest_flow_test.gd
godot --headless --path . --script res://tests/office_architecture_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/office_playthrough_test.gd
godot --headless --path . --fixed-fps 60 --script res://tests/visitors_test.gd
godot --headless --path . --script res://tests/office_gossip_test.gd
```

With the matching Windows export templates installed:

```powershell
New-Item -ItemType Directory -Force build
godot --headless --path . --export-release "Windows Desktop" build/Counter_No_404.exe
```
