# Riverside Merchant Camp

The west-bank cloth traders stop outside Bhairavpur on a surveyed shelf near river coordinate Z 405. Select **Riverside Merchant Camp** on the existing field map. Two low canvas shelters and trade crates frame an open space with three existing adult MPFB actors. The site reads as a temporary stop. It remains present across visits.

The cloth merchant offers **A parcel from the riverside traders** as a page in the shared handheld reader. Press Enter to accept it and put the page away, interact with the merchant again to collect the sealed cloth sample, then take it to the Bhairavpur market receiver. Leave the receiver room to approach and return with the parcel. The shared errand ledger handles progress, cancellation, saves and the single nine-rupee wage.

Run `python3 tools/world/run_tutorial_guard_check.py --checks validate_river_merchant_camp` for the populated check. Optional `--native --review` captures a disposable view. Neither mode exercises an uninterrupted journey from the village to the camp.

7 December review: a small terrain survey moved the camp off the steepest bank. Both shelters and all three merchants were visible in two native eye-height views, with water still in the background. The current headless populated run passed all 12 checks, including the walk from the south meadow, handheld offer, resumed delivery and exact one-time payment. For a native still-only review, set `TLM_MERCHANT_VIEW_ONLY=1` with the command above and `--native --review`. This skips the market handover.
