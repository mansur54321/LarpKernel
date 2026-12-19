# OPPO models and their kernels

[Back to the lineup page](./README.md)

The model files of this lineup are built from OnePlusOSS, which holds no OPPO trees, so an OPPO phone takes a [generic GKI file](./README.md#generic-gki-files): the Android common kernel at the version the phone runs.

1. Read the version on the phone: `adb shell uname -r` prints a string like `6.6.118-android15-8-o-g…-4k`.
2. Take the file with that version and that `androidNN`: `GKI-android15-6.6.118`.
3. Read the [limits of the generic files](./README.md#generic-gki-files) before flashing. None of them was booted, and no OPPO phone has an audit against its stock modules.

## Bootloader unlock

A custom kernel needs an unlocked bootloader. The search found no official route for any model in the table below:

- The list of models that OPPO's In-Depth Test app accepts is in an [announcement on oppo.cn](https://www.oppo.cn/shop/thread-402624020-1), last updated on 2021-11-22. It takes phones sold in mainland China only and ends with the Find X3, Reno6 and K5 generations. None of the 133 models here is on it.
- The [announcement for ColorOS 17](https://www.oppo.cn/shop/thread-403035020-1), which opens the app to phones on ColorOS 17.0 or later, names realme models only.

This was collected on 2026-12-20 by a search of OPPO community posts and third-party lists. Nothing was tried on a phone, and finding no route is not proof that there is none. The page lists official routes only.

## Models

133 models (179 model codes) have firmware with a GKI kernel in [oem-kernel-build-version](https://github.com/luigimak/oem-kernel-build-version), as it was on 2026-12-19. The table uses the model names of that database. A kernel version is listed under each Android version whose firmware runs it. Where the codes of one name run different kernel lines, they are different phones and are listed apart. 28 more models in the database only have firmware with a 4.19 or 5.4 kernel. Those are not GKI kernels, and this builder does not cover them.

`*` marks the one version that has no file here: 6.18.21, which the Android 17 firmware of 13 models runs. SUSFS has no branch for the `android17-6.18` line yet.

| Model | Codes | KMI | Kernel versions by Android version |
| --- | --- | --- | --- |
| A3 | `CPH2693` `PKA110` | `android13-5.15`, `android14-6.1` | `CPH2693`: A16: 5.15.197<br>`PKA110`: A15: 6.1.141, 6.1.172 |
| A3 4G | `CPH2669` | `android13-5.15` | A14: 5.15.180, 5.15.197; A16: 5.15.197 |
| A3 ENERGY | `PKD110` | `android13-5.15` | A15: 5.15.180, 5.15.197 |
| A3 PRO | `CPH2639` `CPH2665` `PJY110` | `android13-5.15`, `android15-6.6` | `CPH2639` `CPH2665`: A16: 5.15.197<br>`PJY110`: A15: 6.6.118 |
| A3I | `PKL110` | `android13-5.15` | A15: 5.15.180, 5.15.197 |
| A3X | `PKD130` | `android13-5.15` | A15: 5.15.180, 5.15.197 |
| A3X 4G | `CPH2641` | `android13-5.15` | A14: 5.15.180, 5.15.197; A15: 5.15.197 |
| A3X 5G | `CPH2681` | `android13-5.15` | A15: 5.15.197 |
| A5 | `CPH2735` `CPH2751` `PKQ110` | `android13-5.15`, `android15-6.6`, `android17-6.18` | `CPH2735` `CPH2751`: A15: 5.15.149, 5.15.180; A16: 5.15.180, 5.15.197; A17: 6.18.21*<br>`PKQ110`: A16: 6.6.127 |
| A5 4G | `CPH2727` | `android13-5.15` | A16: 5.15.197; A17: 5.15.197 |
| A5 ENERGY | `PKV110` | `android13-5.15` | A16: 5.15.197 |
| A5 PRO | `CPH2695` | `android13-5.15`, `android17-6.18` | A16: 5.15.197; A17: 6.18.21* |
| A5 PRO 4G | `CPH2711` | `android13-5.15` | A15: 5.15.149; A16: 5.15.170, 5.15.180, 5.15.197; A17: 5.15.197 |
| A5I | `CPH2773` | `android13-5.15` | A14: 5.15.180, 5.15.197 |
| A5I PRO | `CPH2755` | `android13-5.15` | A16: 5.15.197; A17: 5.15.197 |
| A5X | `CPH2733` | `android13-5.15`, `android17-6.18` | A16: 5.15.197; A17: 6.18.21* |
| A5X 4G | `CPH2725` | `android13-5.15` | A16: 5.15.197; A17: 5.15.197 |
| A6 | `CPH2785` `CPH2831` `PLS120` | `android13-5.15`, `android17-6.18` | `CPH2785`: A17: 6.18.21*<br>`CPH2831`: A16: 5.15.180, 5.15.197; A17: 6.18.21*<br>`PLS120`: A16: 5.15.197 |
| A6 4G | `CPH2817` | `android13-5.15` | A16: 5.15.197; A17: 5.15.197 |
| A6 PRO 4G | `CPH2799` | `android16-6.12` | A16: 6.12.58 |
| A6 PRO 5G | `CPH2781` | `android13-5.15`, `android17-6.18` | A15: 5.15.180; A16: 5.15.197; A17: 6.18.21* |
| A6C | `PMC110` | `android13-5.15` | A16: 5.15.197 |
| A6K | `CPH2891` `PLT120` | `android13-5.15` | A16: 5.15.197; A17: 5.15.197 |
| A6S | `CPH2789` `CPH2889` | `android13-5.15`, `android17-6.18` | `CPH2789`: A16: 5.15.197; A17: 6.18.21*<br>`CPH2889`: A17: 6.18.21* |
| A6S 4G | `CPH2815` | `android13-5.15` | A16: 5.15.197; A17: 5.15.197 |
| A6S PRO | `PMT110` | `android13-5.15` | A16: 5.15.197 |
| A6S PRO 4G | `CPH2833` | `android16-6.12` | A16: 6.12.23, 6.12.58; A17: 6.12.69 |
| A6T | `CPH2853` | `android13-5.15`, `android17-6.18` | A16: 5.15.197; A17: 6.18.21* |
| A6T 4G | `CPH2847` | `android13-5.15` | A16: 5.15.197; A17: 5.15.197 |
| A6T PRO 4G | `CPH2849` | `android13-5.15` | A16: 5.15.197; A17: 5.15.197 |
| A6X | `CPH2783` `CPH2823` `PLT140` | `android13-5.15`, `android17-6.18` | `CPH2783`: A16: 5.15.180, 5.15.197; A17: 6.18.21*<br>`CPH2823`: A17: 6.18.21*<br>`PLT140`: A16: 5.15.197 |
| A6X 4G | `CPH2819` | `android13-5.15` | A16: 5.15.197; A17: 5.15.197 |
| A7 PRO | `CPH2931` `PYE110` | `android13-5.15` | A16: 5.15.197 |
| A7 PRO MAX | `CPH2909` | `android16-6.12` | A16: 6.12.58 |
| A18 | `CPH2591` | `android15-6.6` | A15: 6.6.30, 6.6.118 |
| A38 | `CPH2579` | `android15-6.6` | A15: 6.6.30, 6.6.82, 6.6.118 |
| A40 | `CPH266923317` | `android13-5.15` | A16: 5.15.197 |
| A58 | `CPH2577` | `android15-6.6` | A15: 6.6.82 |
| A59 | `CPH2617` | `android15-6.6` | A15: 6.6.118 |
| A60 | `CPH2631` | `android13-5.15` | A16: 5.15.197 |
| A60 5G | `CPH2683` | `android13-5.15` | A15: 5.15.180; A16: 5.15.197 |
| A78 | `CPH2483` `CPH2495` | `android15-6.6` | A15: 6.6.118 |
| A78 4G | `CPH2565` `CPH256522342` | `android13-5.15` | A15: 5.15.180, 5.15.197 |
| A79 | `CPH2553` `CPH2557` | `android15-6.6` | A15: 6.6.118 |
| F27 | `CPH2637` | `android13-5.15` | A15: 5.15.149; A16: 5.15.197 |
| F27 PRO+ | `CPH2643` | `android15-6.6` | A16: 6.6.118 |
| F29 | `CPH2721` | `android15-6.6` | A16: 6.6.127; A17: 6.6.127 |
| F29 PRO | `CPH2705` | `android14-6.1` | A16: 6.1.157 |
| F31 PRO | `CPH2763` | `android14-6.1` | A16: 6.1.157 |
| F31 PRO+ | `CPH2757` | `android13-5.15` | A16: 5.15.197 |
| F33 | `CPH2777` | `android13-5.15`, `android17-6.18` | A16: 5.15.197; A17: 6.18.21* |
| F33 PRO | `CPH2835` | `android13-5.15` | A16: 5.15.197 |
| F35 PRO | `CPH2829` | `android14-6.1` | A17: 6.1.157, 6.1.172 |
| FIND N2 FLIP | `CPH2437` | `android12-5.10` | A16: 5.10.246 |
| FIND N3 | `CPH2499` `PHN110` | `android13-5.15` | A14: 5.15.123; A15: 5.15.167; A16: 5.15.180, 5.15.197; A17: 5.15.197 |
| FIND N3 FLIP | `CPH2519` `PHT110` | `android13-5.15` | A16: 5.15.197; A17: 5.15.197 |
| FIND N5 | `CPH2671` `PKH110` `PKH120` | `android15-6.6` | A15: 6.6.57; A16: 6.6.89, 6.6.118; A17: 6.6.118 |
| FIND N6 | `CPH2765` `PLP110` `PLP120` | `android16-6.12` | A16: 6.12.38; A17: 6.12.69 |
| FIND X5 PRO | `CPH2305` | `android12-5.10` | A15: 5.10.226; A16: 5.10.236 |
| FIND X6 | `PGFM10` | `android13-5.15` | A14: 5.15.123; A15: 5.15.149, 5.15.167 |
| FIND X6 PRO | `PGEM10` | `android13-5.15` | A14: 5.15.123; A15: 5.15.167; A16: 5.15.180 |
| FIND X7 | `PHZ110` | `android14-6.1` | A14: 6.1.57; A15: 6.1.75, 6.1.128; A16: 6.1.157 |
| FIND X7 ULTRA | `PHY110` | `android14-6.1` | A14: 6.1.57; A15: 6.1.118 |
| FIND X8 | `CPH2651` `PKB110` | `android15-6.6` | A15: 6.6.30, 6.6.82; A16: 6.6.89, 6.6.118; A17: 6.6.118 |
| FIND X8 PRO | `CPH2659` `PKC110` `PKC130` | `android15-6.6` | A15: 6.6.30, 6.6.82; A16: 6.6.89, 6.6.118; A17: 6.6.118 |
| FIND X8 ULTRA | `PKJ110` `PKU110` | `android15-6.6` | A15: 6.6.66; A16: 6.6.66, 6.6.89, 6.6.118; A17: 6.6.118 |
| FIND X8S | `PKT110` | `android15-6.6` | A17: 6.6.118 |
| FIND X8S+ | `PLB110` | `android15-6.6` | A17: 6.6.118 |
| FIND X9 | `CPH2797` `PLJ110` | `android16-6.12` | A16: 6.12.23, 6.12.58; A17: 6.12.69 |
| FIND X9 PRO | `CPH2791` `PLG110` `PLG120` | `android16-6.12` | A16: 6.12.23, 6.12.58; A17: 6.12.69 |
| FIND X9 ULTRA | `CPH2841` `PMA110` `PMA120` | `android16-6.12` | A16: 6.12.58; A17: 6.12.69 |
| FIND X9s | `CPH2873` | `android15-6.6` | A16: 6.6.118; A17: 6.6.118 |
| FIND X9s PRO | `PME110` | `android16-6.12` | A17: 6.12.69 |
| FIND X10 | `CPH2911` `PMW110` | `android16-6.12` | A17: 6.12.69 |
| FIND X10 E | `PNA110` | `android15-6.6` | A17: 6.6.118 |
| FIND X10 PRO MAX | `CPH2913` `PMX110` | `android17-6.18` | A17: 6.18.21* |
| K10 | `PGJM10` | `android12-5.10` | A14: 5.10.226, 5.10.246 |
| K12+ | `PKS110` | `android13-5.15` | A16: 5.15.197 |
| K12X | `CPH2667` | `android13-5.15` | A16: 5.15.197 |
| K13 | `CPH2729` | `android14-6.1` | A16: 6.1.157; A17: 6.1.157 |
| K13 TURBO | `CPH2761` | `android15-6.6` | A16: 6.6.118; A17: 6.6.118 |
| K13 TURBO PRO | `CPH2731` | `android15-6.6` | A16: 6.6.118; A17: 6.6.118 |
| K13X | `CPH2753` | `android13-5.15`, `android17-6.18` | A16: 5.15.197; A17: 6.18.21* |
| K14 | `CPH2869` | `android17-6.18` | A17: 6.18.21* |
| K14+ | `CPH3009` | `android14-6.1` | A17: 6.1.157, 6.1.172 |
| K14X | `CPH2871` | `android17-6.18` | A17: 6.18.21* |
| K15 PRO | `PMH110` | `android15-6.6` | A16: 6.6.118 |
| K15 PRO+ | `PMG110` | `android15-6.6` | A16: 6.6.118 |
| PAD 2 | `OPD2201` `OPD2202` | `android12-5.10` | A14: 5.10.168, 5.10.209; A15: 5.10.226; A16: 5.10.246 |
| PAD 3 | `OPD2405` `OPD2406` | `android14-6.1` | A16: 6.1.134, 6.1.157 |
| PAD 3 PRO | `OPD2401` `OPD2402` | `android14-6.1` | A16: 6.1.118, 6.1.141, 6.1.157; A17: 6.1.157 |
| PAD 4 PRO | `OPD2409` | `android15-6.6` | A16: 6.6.89, 6.6.118; A17: 6.6.118 |
| PAD 5 | `OPD2506` | `android15-6.6` | A16: 6.6.118; A17: 6.6.118 |
| PAD 5 5G | `OPD2503` | `android14-6.1` | A16: 6.1.157 |
| PAD 5 PRO | `OPD2511` | `android16-6.12` | A16: 6.12.58; A17: 6.12.69 |
| PAD 5 WIFI | `OPD2502` | `android14-6.1` | A16: 6.1.157 |
| PAD 6 | `OPD2601` | `android15-6.6` | A16: 6.6.118; A17: 6.6.118 |
| PAD AIR5 | `OPD2501` | `android14-6.1` | A16: 6.1.134, 6.1.157; A17: 6.1.172 |
| PAD AIR 2 | `OPD2301` | `android12-5.10` | A14: 5.10.246 |
| PAD MINI | `OPD2515` `OPD2516` | `android16-6.12` | A16: 6.12.58; A17: 6.12.69 |
| PAD NEO LTE | `OPD2303` | `android12-5.10` | A14: 5.10.236, 5.10.246 |
| PAD NEO WIFI | `OPD2302` | `android12-5.10` | A14: 5.10.236, 5.10.246 |
| PAD SE | `OPD2417` | `android16-6.12` | A16: 6.12.23, 6.12.58 |
| PAD SE LTE | `OPD2420` | `android16-6.12` | A16: 6.12.58 |
| PAD SE WIFI | `OPD2419` | `android16-6.12` | A16: 6.12.58 |
| RENO8 PRO | `CPH2357` `PGAM10` | `android12-5.10` | A14: 5.10.226, 5.10.246 |
| RENO8 PRO+ | `PFZM10` | `android12-5.10` | A15: 5.10.246 |
| RENO8 T 4G | `CPH248122282` | `android12-5.10` | A15: 5.10.236, 5.10.246 |
| RENO9 PRO | `PGX110` | `android12-5.10` | A15: 5.10.246 |
| RENO10 | `CPH2531` | `android15-6.6` | A15: 6.6.118 |
| RENO10 PRO | `PHV110` | `android12-5.10` | A15: 5.10.246 |
| RENO10 PRO+ | `CPH2521` | `android12-5.10` | A16: 5.10.246 |
| RENO11 | `CPH2599` | `android15-6.6` | A16: 6.6.118 |
| RENO11 F | `CPH2603` | `android15-6.6` | A16: 6.6.118 |
| RENO11 PRO | `CPH2607` | `android16-6.12` | A16: 6.12.58 |
| RENO12 | `CPH2625` `PJV110` | `android12-5.10`, `android14-6.1` | `CPH2625`: A16: 6.1.157<br>`PJV110`: A14: 5.10.209; A15: 5.10.226 |
| RENO12 F | `CPH2687` `CPH268724242` | `android13-5.15` | A16: 5.15.197 |
| RENO12 PRO | `CPH2629` `PJW110` | `android13-5.15`, `android14-6.1` | `CPH2629`: A16: 6.1.157<br>`PJW110`: A14: 5.15.123, 5.15.149; A15: 5.15.149, 5.15.167; A16: 5.15.197 |
| RENO13 | `CPH2689` `PKM110` | `android14-6.1` | A15: 6.1.75; A16: 6.1.157 |
| RENO13 F | `CPH2699` | `android15-6.6` | A16: 6.6.127; A17: 6.6.127 |
| RENO13 F 4G | `CPH2701` | `android16-6.12` | A16: 6.12.58 |
| RENO13 PRO | `CPH2697` `PKK110` | `android14-6.1` | A15: 6.1.75; A16: 6.1.157 |
| RENO14 | `CPH2737` `PLA110` | `android14-6.1` | A16: 6.1.157; A17: 6.1.157 |
| RENO14 F | `CPH2743` | `android15-6.6` | A16: 6.6.127; A17: 6.6.127 |
| RENO14 PRO | `CPH2739` `PKZ110` | `android15-6.6` | A16: 6.6.118; A17: 6.6.118 |
| RENO15 | `CPH2825` | `android15-6.6` | A16: 6.6.118; A17: 6.6.118 |
| RENO15 F | `CPH2801` | `android15-6.6` | A16: 6.6.127; A17: 6.6.127 |
| RENO15 PRO | `CPH2813` | `android15-6.6` | A16: 6.6.118; A17: 6.6.118 |
| RENO15 PRO MAX | `CPH2811` | `android15-6.6` | A16: 6.6.118; A17: 6.6.118 |
| RENO 15 PRO | `PLV110` | `android15-6.6` | A16: 6.6.89, 6.6.118; A17: 6.6.118 |
| RENO 16 | `CPH2865` `PMM110` | `android15-6.6` | A16: 6.6.118; A17: 6.6.118 |
| RENO 16 F | `CPH2859` | `android14-6.1` | A16: 6.1.157; A17: 6.1.157 |
| RENO 16 PRO | `CPH2863` `PMK110` | `android15-6.6` | A16: 6.6.118; A17: 6.6.118 |
