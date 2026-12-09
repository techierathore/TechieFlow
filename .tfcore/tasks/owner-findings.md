# owner-findings

`*owner-findings {App} {findings}` takes the owner's findings through to verified in one go, in YOLO: it sorts them into changes and faults, folds the changes into the documents, builds what changed, fixes the faults, verifies, and ends with one closing message and one status gate. It chains `amend-docs`, `build-phase` and `triage-and-fix`, which stay for when only one of them is wanted (project A TF-086, 9 Dec 2026). The findings are a written list, a file, a folder of screenshots with a notes file, or any mix.

First: `bash .tfcore/utils/tf-phase.sh start owner-findings {App}` prints the start time; keep it. `bash .tfcore/utils/tf-yolo.sh on --source owner-findings` unless YOLO is already on.

## Steps

1. Sort. Read every finding and put each in one list:
   - **change**: the owner wants the app to do or look different from what the BRD, the UI design or the mockup says (a new field, a new rule, a moved control, a changed word);
   - **fault**: the app does not do or look like what the documents already say (a crash, a wrong number, a screen unlike its mockup).
   A finding that could be either is written to `docs/{App}-Decision-Request.md` with both readings (`.tfcore/tasks/_owner-language.md`) and handled as a **fault** against the documents as they are, so the run never stops on it. Print the two lists, one line per finding, before step 2.
2. Changes. With any change: `.tfcore/tasks/amend-docs.md` on the change list, every step but its status gate. Note the rows it added or demoted.
3. Build. With any change: `.tfcore/tasks/build-phase.md` on those rows, every step but its status gate (it chains the verifier and fixes what fails, as it always does). No change: skip.
4. Faults. With any fault: `.tfcore/tasks/triage-and-fix.md` on the fault list as its evidence, steps 1 to 4. Its fix step writes its own run record around the verify it chains.
5. Verify. When step 3 or 4 did not chain a verify that covered every row named in steps 2 to 4 (a row amended and not built, a fault that needed no code), `*verify` those rows now: `.tfcore/tasks/verify-phase.md`, every step but its status gate.
6. Run the status gate (`.tfcore/tasks/_status-update-gate.md`) once, for the whole run. The run records are the ones steps 2 to 5 wrote; do not emit another over the same window. When this run is the last step of a goal, write the sentinel (`.tfcore/tasks/_yolo-mode.md`).
7. Closing message, one short section per step: the findings as sorted (with any written to the Decision-Request file); the documents amended and the rows that changed; what was built; the faults found, logged and fixed, each with its miss id; the rows verified, by verdict; the next command from the gate.
