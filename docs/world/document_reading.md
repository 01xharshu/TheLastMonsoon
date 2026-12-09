# Wall notices and Arjun's record
Updated: 2026-10-05 IST

## Period and scope
Suryagarh is fictional north India in 1857. The [National Archives teaching source](https://cdn.nationalarchives.gov.uk/documents/education/india1857.pdf) reproduces the Calcutta Gazette's 16 May 1857 proclamation. [Rajiv Gandhi University's history course](https://rgu.ac.in/wp-content/uploads/2023/05/MAHIS-505.pdf) describes a seditious poster pasted on Delhi walls before the uprising. These support printed proclamations and posted notices as period categories. Our English market/road wording, local placements, and removable/reposted paper are original gameplay interpretations, not facsimiles or proof of exact local practice. No modern photographic wanted-poster template is introduced.

## Behavior
- O opens Arjun's record with an unroll motion. O, Escape, or controller B closes it with a roll-up.
- E on the Bhairavpur market notice board reaches, detaches and lifts its sheet. Closing returns the sheet, holds it flat at the board briefly, then releases the hands. One board is at (-347, terrain height, 271), beside the market lane. Building-mounted notices were removed by the intervening world revision; this placement keeps building labels/text absent. Wanted/bounty progression remains outside this document feature.
- Both hands follow paper edge targets after locomotion. The scroll hands follow opposite roller ends; rollers keep a circular cross section while the paper shortens. Held paper has printed ink. Early close records the current opening/lift/reach amounts and reverses them without jumping fully open. Arjun turns toward a posted sheet during the reach. Weapons stow for reading and restore on completion. Recovery retains a modal input lock, preventing overlapping documents or premature movement.
- Opening is blocked during incompatible map/inventory/weapon-wheel, mounted, climbing, rest, river, low-stance, first-person or dead states.
- Six reusable cards show identity, live fame/recognition, stamina, actually owned weapons, actual health/injury and the current notice. Wide screens leave room for the character; narrow screens use a scrollable single column.
- Reuse meshes, materials and UI nodes. Draw parchment only during transition/resize; poll data at 4 Hz and replace label content only when its snapshot changes. Document motion processing stops while inactive. This is a local efficiency change, not an 8 GB full-world performance certification.

## Handheld notes and tasks

Use E at the market board to lift and read its notice. The public work board, work offers and J errand journal open in the same reader. Shift+O shows the current task. The optional private story letter also uses the handheld view. O on its own opens the Traveller's Record.

Use Z to zoom, Left and Right to switch sheets, R to toggle readable text, F to view the reverse, and O or Escape to put the paper away. Enter invokes an available job action after Arjun lowers the page. Controller equivalents are left shoulder, D-pad Left and Right, A, X, B and Y respectively. The right column shows the available actions, with the document title below its rule.

To add a document, call `Player/UI/IdentityScroll.open_documents` with an array of page dictionaries. Supply `title` and `body`, and optionally `back`, `art` or `back_art` (Texture2D for original illustrations or physical maps), plus an existing gameplay `action` Callable and `action_label` when needed. The reader uses the existing world and character rig. A cached arm mesh shares the original skeleton and the camera excludes the rest of Arjun's model. The prior camera, input and equipment return on close.

Set `TLM_DOCUMENT_REVIEW` to an OS temporary directory to capture frames with `tools/world/validate_document_reading.gd`. Delete the directory after inspection.

## Evidence and remaining gates
Validator: tools/world/validate_document_reading.gd runs in the actual Suryagarh scene with a bounded watchdog.
Latest captures: docs/world/captures/document_{market_board,partial_unroll,unroll,cards,wall_lift,notice_cards,hand_contact,repost,narrow}.png. Latest motion preview replaces document_scroll_motion.mp4. Raw intermediate movie frames live in the Godot user cache (user://document_review_frames); the repository retains the final video and distinct still views.
Functional checks cover six cards, physical prop visibility, temporary wall removal, repost, modal recovery, equipment restoration, unchanged fame, no settled parchment redraw, and narrow layout.
Final Metal/Forward+ world pass: DOCUMENT READING: PASS. Both reading palms measured 0 m gap to their paper edge targets. Wrist basis is explicitly aligned with the paper, elbow poles are transformed into rig space, and the reading height follows the shoulders. Inspected fresh lift, settled contact, close/recovery and responsive card captures. These contact measurements do not certify the entire transition or final hand anatomy.
The rejected pale text cards were replaced with dark ink cards, category illustrations, prominent values, compact details, and stamina/health bars. All six fit in the 1280×720 wide-screen capture; 800×600 uses a scrollable single column.
Normal-speed preview: docs/world/captures/document_scroll_motion.mp4. Frames are timed with actual capture timestamps rather than assigned a faster playback rate. The sequence uses a staged close camera at the actual placed market board in the full Suryagarh world; it is not manual player-control acceptance.
Prior FortCook/FortSteward skeleton errors were from the September world revision. Current regression logs and capture results are recorded in document_reading_validation.json.
Owner acceptance of the revised card design, natural finger/cloth detail, and continuous manual-play contact remain open. No production acceptance or full-world frame-rate certification is implied.

2026-10-05 continuation: headless world PASS for the actual placed board, ground support, O-key input, notice removal/press-back, palm contact, early-close continuity, unflattened rollers, cache/redraw and narrow cards. Fresh Metal/Forward+ world PASS with no runtime or shutdown errors. Inspected actor-visible board, reading grip, partial unroll, restored sheet and cards; prior hidden-actor capture was superseded. No human assets created or replaced. Latest normal-speed staged preview is 10.52 seconds.
