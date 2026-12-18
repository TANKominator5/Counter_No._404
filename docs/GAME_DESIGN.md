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

## Technical decisions

- Godot 4.7, GDScript and Forward+. One continuous scene with a reusable
  `CharacterBody3D` controller.
- Collision layers separate architecture, player, and aim targets. A single
  camera ray includes both world and interaction layers, including the copiers.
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
```

With the matching Windows export templates installed:

```powershell
New-Item -ItemType Directory -Force build
godot --headless --path . --export-release "Windows Desktop" build/Counter_No_404.exe
```
