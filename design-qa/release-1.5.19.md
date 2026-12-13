# Red Juniors 1.5.19 release verification

## What changed

Requested by staff in chat on December 12 and 13, 2026.

- Find blood donors (`သွေးလှူရှင်ရှာမည်`): separate lists for donors still waiting and donors with a note (`မှတ်ချက်ရှိ`); people about to finish the four-month wait come first.
- Patients: monthly and yearly summary (`လချုပ်` / `နှစ်ချုပ်`): patients and donations for the period, by sex, blood group, age band, disease and hospital, with a month table in the yearly view.
- Special Events: the hospital is picked from the list, as on a donation record; old free-text names were spelled out by migration.
- Ledger and donors:
  - Typing an income name suggests the matching money donors; a new name can be added as a donor while saving. Old income records were linked to the donor of exactly that name by migration.
  - `အလှူရှင်အလိုက် ရငွေ` (new): the ledger's income for a month or a year by donor, with the number of gifts and, for a year, the months given in. The total is the ledger's income for the period; income linked to no donor is its own line. It opens from the ledger's top bar and from two buttons on the donors page.
  - An income name that is not on the donor list is asked about (go back, add as a donor, save without a link), not refused. The first build of this release refused it; that was changed before the store builds after re-reading the request: staff asked to connect the donors page and the ledger, and a collection box or an anonymous gift has no donor to pick.
- Patients, same-patient check (reported by staff on December 13: one patient "got overlapped"):
  - The check compares the name without its title (`ဦး`/`ဒေါ်`/`ကို`/`မောင်`/`မ`, spaces and invisible characters ignored), the blood group, the township and the ward or village. It now also finds records brought over from the old app, which have only a name and a written address: by the ward or village in that address or on their donations.
  - The warning lists every match with age, blood group, address, number of donations and the latest one. Staff can open the record they recognise, or add the patient as a different person of the same name.
  - Patient search finds a name typed under another title.
  - Editing a patient changes the name and address only on the donations that showed the old ones or were recorded in the same place. Donations written with another address are left alone, and the app says how many.
  - `php yii patient-repair/...` (server command): lists records that hold several people, takes one apart, merges duplicates, and reverts a batch. Nothing is written without `--apply=1`.

## Verification

- Full Flutter suite: 205 tests passed (183 before this session's later changes). New files: `test/money_donor_summary_test.dart` (10), `test/patient_duplicate_dialog_test.dart` (10); `test/ledger_money_donor_link_test.dart` gained the three "unlisted name" cases. `flutter analyze`: no errors; the only warning is the existing analyzer-plugin notice in `analysis_options.yaml`.
- Backend suite: 164 tests, 750 assertions passed (117 at the first deployment). New: `PatientNameTest`, `PatientRecordControllerTest`, `PatientRepairTest`, and four by-donor cases in `DonarRecordControllerTest`.
- Layout: the new screens were rendered with the app font at 320, 390 and 1440 wide with invented data (`release-1.5.19-*.png`); the widget tests assert no overflow at those widths.
- Production checks after the third backend deployment (read-only; the deployed controllers run on the server, no writes):
  - `donar-record/by-donor` against plain SQL: 2026 = 1,075 records, 27,180,000 kyat, 135 donors, 1 unlinked record (10,000); November 2026 = 98 records, 2,685,000 kyat; 2025 = 1,006 records, 25,356,000 kyat, 140 donors. Donor amounts plus unlinked equal the total in each case.
  - Patient search under another title: the record titled `ဒေါ်` is returned for the same name typed with `မ`, with `ဒေါ်` and with no title.
  - Same-patient warning against old-app records: 400 records tried under another title with the ward of one of their donations; 400 found (364 by the written address, 36 only by a donation recorded there). An unknown name in the same place: 0 matches.
  - Without a token the new endpoints answer 401; an unknown action answers 404. The App Review account signs in on production and reads the dashboard, the by-donor summary and patient search.

## Production data repair (December 13, 2026)

One patient record (id 980) held the donations of five different women of the same name: the January import had grouped patients by name alone, and an edit on December 12 had then written one address over all 13 donations. The senior staff member, warned of a duplicate, added the patient again (7710).

- `patient-repair/split 980` with the addresses from the September 19 backup: four new patient records (7711 to 7714) took 11 donations and their original addresses back. Batch `split-980-20261213-154159`.
- `patient-repair/merge 7710 980,7700`: the remaining two donations moved to 7710, which now has six, all from donors of blood group B; the emptied 980 and the unused 7700 were removed. Batch `merge-7710-20261213-154159`.
- Before and after: donations 16,318 and 16,318; linked donations 15,231 and 15,231; patients 7,654 and 7,656. Every change is in `patient_repair_log`; `php yii patient-repair/revert <batch> --apply=1` undoes a batch (the merge first, then the split).
- Not done: the same check lists 773 patient records whose donations were recorded in two or more places (4,425 donations). Since September 19 an edit wrote one address over donations from several old addresses on 47 patients (173 donations); those addresses are in `/root/backups/donation-addresses-20260919.tsv` on the server. Each needs a person to confirm before it is taken apart.

## Backend deployment

- Live revision: `b5409f9906dc2978c3782539ba63a54db7ffcd0b`, December 13, 2026, by `git pull --ff-only`, in three steps: `a1aac25` (find-donor lists, patient summary, income links, Special Event hospitals), `bc4a5f2` (same-patient rules, `patient-repair`, by-donor summary), `b5409f9` (old-app records in the warning, search under another title). Rollback revision: `105e245eb5b6a00cd505733e8b6ba208b404315b`.
- Migrations applied: `m261213_000001_spell_out_special_event_hospitals`, `m261213_000002_link_income_records_by_exact_name`, `m261213_000003_create_patient_repair_log`, each run alone from a temporary `--migrationPath`. `m260920_000001_add_member_id_unique_index` is still pending and still blocked by two pairs of members with the same card number.
- After each step: `php yii cache/flush-all`, `php-app-permissions donation` (ok), `php8.3-fpm` active.

## Web deployment

- Source revisions `b181584` (release bump) and `f3e3bd1` (same-patient dialog, income by donor). Vercel deployments `233Ri3YLsq894HDPERRQbBLjk6D2` and `9GAPtJ1KWhCw8xZubN9C7sxZbbzB` succeeded.
- Public `https://donation-coral-five.vercel.app/version.json` reports `1.5.19` / `194`; the served `main.dart.js` contains the new screens.

## Release packaging

Marketing version `1.5.19`, build `194`, package/bundle ID `com.red.juniors`, built with Flutter 3.47.6 from `f3e3bd1`. Upload records: `outputs/play-upload-2026-12-13-1.5.19/`.

### Android

- Bundle: `/Users/sithuaung/Downloads/red-juniors-1.5.19-194.aab`, 68,860,309 bytes; SHA-256 `5644547e6e6664780ab06b799cf39d1b94cfa897ac78909fd03e5decdd04f075`.
- Bundletool manifest: version name `1.5.19`, version code `194`, min SDK 24, target SDK 36. JAR signature verified; signer SHA-256 `E5:51:83:B0:7F:63:4D:24:A1:3A:09:72:20:7C:6C:0B:01:E8:28:CD:DC:C9:0C:5C:95:02:F2:AF:31:A5:0D:5D` matches the prior release. NDK `30.0.16248370` is the only NDK installed.
- The first build attempt stopped with "No space left on device". Five cache folders the owner approved were removed (two old Gradle caches, the Gradle build cache, the npm cache, one other project's `build/`), about 6 GB; the next build succeeded.
- Google Play Developer API: Google read version code 194 with the same SHA-256; the production release was committed at 100% rollout with en-US notes and sent for Google review. `play tracks` shows production `194 "1.5.19"`. Submitted, not yet confirmed live.

### iOS

- IPA: `/Users/sithuaung/Downloads/red-juniors-1.5.19-194.ipa`, 28,148,357 bytes; SHA-256 `18a349a4bc72edccc4e2afe5ceb7d543d99b3812a1a6cddf2eff51084836fc06`. Bundle `com.red.juniors`, version `1.5.19` (194), display name Red Juniors, `ITSAppUsesNonExemptEncryption` false. Deep strict code-signature check passed; signed by `Apple Distribution: Sithu Aung (V66GW9RJ44)`, `get-task-allow` false.
- `flutter build ipa --release` built the archive but could not export it: Xcode's Apple ID session had expired and this Mac holds no distribution certificate for the team. The archive was exported with `xcodebuild -exportArchive -allowProvisioningUpdates` and the App Store Connect API key, which signs with the cloud-managed distribution certificate.
- `xcrun altool` upload with the API key: UPLOAD SUCCEEDED, delivery UUID `825bd15b-4715-4058-8b8c-c7b4f434996f`.
- Processing: build `194` is `VALID`, `usesNonExemptEncryption` false. Internal state `IN_BETA_TESTING`; the internal group "Red Juniors" (access to all builds) lists 194. What to Test was set in English.
- App Review: not submitted. The owner asked for a submission; the App Review checklist that must pass first does not:
  - Guideline 5.1.1(ix) is unchanged: the app handles health data and the developer account is an individual one (see `release-1.5.13.md`). The only store version is still 1.5.13 with build 188, Rejected, with an `UNRESOLVED_ISSUES` submission from September 11, 2026; a rejected item can only be resubmitted from the web page ("Update Review", reply, "Resubmit").
  - The age-rating questionnaire has unanswered questions Apple added since (`socialMedia`, `socialMediaAgeRestricted`, `datingAndRelationships`, `sharedLocation`); a submission is refused until they are answered.
  - The store screenshots are the ones uploaded for earlier versions, not captures of this build.
  - The support URL is `https://diwartapati.vercel.app` (another app's site) and the privacy policy URL still carries the old name (`safe-blood`); both load.
  - Passed: the App Review account from App Review Information signs in on the production API and reads live data; export compliance is answered by `Info.plist`.

## Open items

- 773 patient records hold donations recorded in two or more places; 47 patients had donation addresses overwritten by an edit since September 19 (see "Production data repair"). Not changed without a decision.
- The `donation` database has no scheduled backup on the server; the latest dump is from September 19, 2026.
- Monthly sponsors (`လစဉ်ထောက်ပံ့သူများ`): 141 payments are recorded there (44 in 2026, 11,000,000 kyat) and none of them appears in the ledger's income. To confirm with the group whether that is intended.
- Two income records are linked to no donor (ids 592 and 3795); one donation (id 581) is dated 2002; the 2026 patient summary counts 974 donations that name a patient in writing but are attached to none.
- `m260920_000001_add_member_id_unique_index` cannot run until the two pairs of members sharing a card number (B-0801, D-0266) are sorted out.
