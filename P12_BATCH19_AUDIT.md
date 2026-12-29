# P12 Batch 19 | Desktop and mobile calendar comparison

The offline calendar joins the R6310 and R6311 quota branches to the B18 civil opening and relative timing functions. Four synthetic tests feed that plan into RunnerStart immediately before and at the login and search thresholds. They include a leap day. No device clock, platform service, real account, network request or booking is involved.

The original mobile code ran 13 quota paths through Unicorn with string operations modeled, stopping at the R6312 call boundary or a null return. PP 11831 identifies LOWER BERTH. R6311 routes it to GENERAL. Case conversion and substring behavior remain hypotheses. Tests use ASCII inputs and UTC civil dates. Unknown quota returns no fixed calendar in this adapter.

The private desktop scheduler and mobile Dart model were compared over 13 quota inputs, 13 uppercase classes, two dates and five delays. Of 1,690 paired fixtures, 468 agreed on opening, login, search and label. Another 520 had no fixed opening on either side. The 390 lower-berth rows had only a mobile plan. The remaining 312 differed on delay bounds. Mobile retains the B18 bounds of -60 through 59 and the desktop reference uses 0 through 60. The desktop module is read-only. These counts describe fixtures, not independent binary executions or current rules.

Run dart test/p12_b19_calendar.dart from source. Supply the private cases.json path to replay the comparison. SHA-256 042266645ff66d678018b8a390baa53a54b26f4931f30bec308dbb0c7be0025c. All 26 standalone test scripts passed. VM and compiled replay share inputs. No APK or Flutter changes. GeckoView Android rendering and end-to-end behavior remain unverified.
