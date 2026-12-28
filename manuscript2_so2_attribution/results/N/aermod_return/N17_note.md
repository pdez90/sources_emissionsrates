# N17 AERMOD (welby_setup) scored with the frozen rules (N17_rules_frozen.txt, sha256 3be3d4f4...9983), 2026-12-24
Inputs: aermod_return_welby_setup.csv, aermod.out, as returned from the AERMOD run (sha256 of the files as returned in input_sha256.txt). In this public copy the two met file paths inside aermod.out were shortened to met_welby/..., so its sha256 differs from the recorded value; nothing else in the file changed.
Script: scripts/N17_score_aermod.R (seed 505). Outputs: N17_skill.csv, N17_ranking.csv, N17_sample_counts.csv.
aermod.out (member 0): AERMOD/AERMET 26135; MODELOPT NonDFAULT CONC FLAT FLGPOL URBAN; URBANOPT 2,900,000 (urban roughness 1 m); POLLUTID OTHER,
decay 0; FLAGPOLE 3.0 m (all 9 receptors at 3 m); PROFBASE 1559 m; surface station 03017, upper air 72562; 0 fatal errors; 10 warnings:
9 x RE W229 (extra DISCCART fields ignored under FLAT - receptors still at the right x, y and 3 m) and 1 x OU W540 (no table output; harmless);
1 calm hour and 2,500 missing hours (19.9%) over the whole run period; inside the windows, 38 of 642 hours missing.
Common sample (rule 3): evaluation 251 of 267 monitor-hours (11 events), held-out 217 of 231 (10), reserved 738 of 826 (31 of 34).
Identification metrics are on the common sample for all six models (rule 4), so they differ from N06_skill.csv / S04.
