# Railway graphics production

The graphics workflow runs on standard Ubuntu GitHub-hosted runners with CPU Cycles. It creates original 384 × 384 transparent sprites, textured or material-only GLBs, and a Shunt animation for train assignments. The station and train adapt the existing Godot infrastructure and vehicle mesh studies. The package follows the repository's Pillow and ZIP workflow used by the game screenshot kit.

1. Work from the current graphics branch. For a separate batch, create a branch named `feat/cloud-graphics-<batch>` from the graphics branch and open a draft PR against the graphics branch.
2. Edit `tools/graphics/queue.json` and commit to that branch. Supply 1–8 objects, each with a unique lowercase hyphenated `id`, a `model` of `station`, `bridge`, `train` or `pines`, and a three-component linear RGB `paint` in [0, 1]. Every commit changing this queue triggers the workflow. Before starting a new batch, copy any evidence you need from previous runs.
3. Open the Railway graphics Actions run for the commit. Rerun failed jobs for transient runner failures. Fix invalid assignments in a new commit.
4. Download the Actions artifact. It contains `railway-assets.zip`, `contact-sheet.png`, and `validation.json`. The archive includes individual models and sprites, train frames and a looping GIF. Artifacts expire after seven days.
5. Inspect the contact sheet and train GIF. Verify the archive against the SHA-256 manifest. Review fit, orientation and scale in Godot before selecting any asset for integration. Track review in the draft PR.

This public repository's queue and Actions output are suitable for public-safe project content only. Keep internal assignment details in the private coordination issue. The workflow uploads intermediate production assets to Actions and has read-only repository permissions.
