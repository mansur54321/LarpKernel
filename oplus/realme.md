# realme models and their kernels

[Back to the lineup page](./README.md)

realme does not publish its kernel source at OnePlusOSS, so a realme phone takes a [generic GKI file](./README.md#generic-gki-files): the Android common kernel at the version the phone runs.

1. Read the version on the phone: `adb shell uname -r` prints a string like `6.6.89-android15-8-o-g…-4k`.
2. Take the file with that version and that `androidNN`: `GKI-android15-6.6.89`.
3. Read the [limits of the generic files](./README.md#generic-gki-files) before flashing. None of them was booted, and only the [realme 11 Pro](../rmx3770-6.6.118) has an audit against its stock modules.

## Models

90 models (117 model codes) have firmware with a GKI kernel in [oem-kernel-build-version](https://github.com/luigimak/oem-kernel-build-version), as it was on 2026-12-19. The table uses the model names of that database. A kernel version is listed under each Android version whose firmware runs it; `*` marks the two versions that have no file here. Where the codes of one name run different kernel lines, they are different phones and are listed apart. 14 more models in the database only have firmware with a 4.19 or 5.4 kernel. Those are not GKI kernels, and this builder does not cover them.

The last column says what was found about unlocking the bootloader, which has to come before any custom kernel:

| Result | Models | Meaning |
| --- | --- | --- |
| official app, realme or OPPO page | 18 | A post by realme or OPPO names the model for the In-Depth Test app |
| official app, third-party page | 10 | Only a forum thread or a third-party list says the app works for the model |
| unofficial route | 1 | A forum thread describes a route without an official app for that firmware |
| none found | 61 | The search found no page that documents a working route. That is not proof that there is none |

The column was collected on 2026-12-19 by a search of realme and OPPO community posts, XDA and a few third-party lists. Nothing in it was tried on a phone, and it has at least one known miss: the `RMX3770` behind the [realme 11 Pro audit](../rmx3770-6.6.118) has an unlocked bootloader, while its row says none found. Region matters in almost every row: most official routes are for units sold in mainland China, some need China firmware, and the India tools were built for Android 12 or 13, with owners reporting refusals on later firmware.

From Android 17 on, realme phones run ColorOS, and the [OPPO announcement](https://www.oppo.cn/shop/thread-403035020-1) sets the rules for them: the app accepts phones on ColorOS 17.0 or later, places open one month after the stable release of a model and then on the first day of each month, and an approval is valid for 14 days. It names the GT8 Pro, GT7 Pro, GT8, Neo8, GT 7, Neo7, Neo7 Turbo, Neo7 SE and 15T, and special editions of the GT8 Pro and GT7 Pro.

| Model | Codes | KMI | Kernel versions by Android version | Bootloader unlock |
| --- | --- | --- | --- | --- |
| 10 | `RMX3630` | `android12-5.10` | A14: 5.10.198, 5.10.226, 5.10.236 | none found |
| 10 PRO+ | `RMX3686` `RMX3687` | `android15-6.6` | A15: 6.6.30, 6.6.82 | official app: In-Depth Test app. IN (RMX3686) and CN; India tool built for Android 12 only. [realme or OPPO page](https://c.realme.com/in/post-details/1706624354453819392) |
| 11 4G | `RMX3636` | `android12-5.10` | A15: 5.10.226, 5.10.236 | none found |
| 11 5G | `RMX3780` | `android13-5.15` | A14: 5.15.104, 5.15.123, 5.15.149; A15: 5.15.149, 5.15.180, 5.15.197 | official app: In-Depth Test app. IN only; tool built for Android 13 only. [realme or OPPO page](https://c.realme.com/in/post-details/1762445750232457216) |
| 11 PRO 5G | `RMX3770` `RMX3771` | `android15-6.6` | A15: 6.6.118 | none found |
| 11 PRO+ 5G | `RMX3740` `RMX3741` | `android15-6.6` | A15: 6.6.30, 6.6.118 | none found |
| 11X 5G | `RMX3785` | `android13-5.15` | A14: 5.15.149; A15: 5.15.180, 5.15.197 | official app: In-Depth Test app. IN only; tool built for Android 13 only. [realme or OPPO page](https://c.realme.com/in/post-details/1762445250472820736) |
| 12 | `RMX3999` | `android13-5.15` | A14: 5.15.123, 5.15.149; A15: 5.15.167; A16: 5.15.180, 5.15.197 | none found |
| 12 4G | `RMX3871` | `android13-5.15` | A15: 5.15.149, 5.15.167 | none found |
| 12 5G | `RMX3992` | `android13-5.15` | A14: 5.15.123; A15: 5.15.167; A16: 5.15.197 | none found |
| 12 PRO | `RMX3842` `RMX3843` | `android12-5.10` | A14: 5.10.198; A15: 5.10.226; A16: 5.10.246 | official app: In-Depth Test app on CN firmware. CN firmware only; IN units need an unofficial region switch to the CN ROM. [third-party page](https://xdaforums.com/t/unlock-bootloader-on-realme-12-pro-in-rmx3842-rmx3843-device-region-change.4731861/) |
| 12 PRO+ 5G | `RMX3840` `RMX3841` | `android12-5.10` | A14: 5.10.198; A15: 5.10.209, 5.10.226; A16: 5.10.246 | official app: In-Depth Test app on CN firmware. CN firmware only; other regions need an unofficial region switch to the CN ROM (non-IN units have no modem while on it). [third-party page](https://xdaforums.com/t/unlock-bootloader-on-realme-12-pro-plus-rmx3840-rmx3841-device-region-change.4711314/) |
| 12+ 5G | `RMX3867` | `android15-6.6` | A15: 6.6.82; A16: 6.6.89, 6.6.118 | none found |
| 12X | `RMX3993` `RMX3998` | `android13-5.15` | A14: 5.15.123, 5.15.149; A15: 5.15.167; A16: 5.15.197 | none found |
| 13 | `RMX3951` `RMX3952` | `android13-5.15` | A14: 5.15.149; A15: 5.15.167; A16: 5.15.180, 5.15.197 | none found |
| 13 PRO | `RMX3988` `RMX3989` `RMX3990` `RMX5002` | `android12-5.10`, `android14-6.1` | `RMX3988` `RMX3989` `RMX3990`: A14: 5.10.198, 5.10.209; A15: 5.10.226; A16: 5.10.246<br>`RMX5002`: A14: 6.1.57 | none found |
| 13 PRO+ 5G | `RMX3920` `RMX3921` | `android12-5.10` | A14: 5.10.198, 5.10.209; A15: 5.10.226; A16: 5.10.246 | none found |
| 13+ 5G | `RMX5000` | `android14-6.1` | A14: 6.1.75; A15: 6.1.128; A16: 6.1.157 | none found |
| 14 PRO | `RMX5055` `RMX5056` `RMX5057` | `android14-6.1` | A15: 6.1.128; A16: 6.1.157 | none found |
| 14 PRO+ 5G | `RMX5050` `RMX5051` `RMX5054` | `android14-6.1` | A15: 6.1.75, 6.1.118; A16: 6.1.157 | none found |
| 14/P3 | `RMX5075` | `android14-6.1` | A15: 6.1.118; A16: 6.1.157 | none found |
| 14T | `RMX5074` `RMX5078` | `android13-5.15` | A15: 5.15.149, 5.15.167; A16: 5.15.197 | none found |
| 14X | `RMX3943` | `android13-5.15`, `android17-6.18` | A16: 5.15.197; A17: 6.18.21* | none found |
| 14X 5G | `RMX3940` | `android13-5.15` | A14: 5.15.149; A15: 5.15.167; A16: 5.15.197 | none found |
| 15 | `RMX5106` | `android14-6.1` | A15: 6.1.115; A16: 6.1.157; A17: 6.1.157 | none found |
| 15 5G | `RMX5105` | `android14-6.1` | A15: 6.1.115; A16: 6.1.157 | none found |
| 15 PRO | `RMX5100` `RMX5101` | `android15-6.6` | A15: 6.6.57; A16: 6.6.118; A17: 6.6.118 | none found |
| 15T | `RMX5111` `RMX5112` | `android13-5.15` | A15: 5.15.180; A16: 5.15.197 | official app: In-Depth Test app (ColorOS 17 version). CN-market units on ColorOS 17; verified CN account and monthly quota. [realme or OPPO page](https://www.oppo.cn/shop/thread-403035020-1) |
| 15X 5G | `RMX5250` | `android13-5.15`, `android17-6.18` | A15: 5.15.180; A16: 5.15.197; A17: 6.18.21* | none found |
| 16 5G | `RMX5171` | `android13-5.15` | A16: 5.15.197 | none found |
| 16 PRO | `RMX5120` | `android14-6.1` | A16: 6.1.134, 6.1.157; A17: 6.1.157 | none found |
| 16 PRO+ | `RMX5131` | `android15-6.6` | A16: 6.6.89, 6.6.118; A17: 6.6.118 | none found |
| 16T | `RMX5268` | `android13-5.15` | A16: 5.15.197 | none found |
| C63 5G | `RMX3950` | `android13-5.15` | A14: 5.15.149; A15: 5.15.167; A16: 5.15.197 | none found |
| C67 5G | `RMX3782` | `android13-5.15` | A14: 5.15.149; A15: 5.15.180, 5.15.197 | none found |
| C73 5G | `RMX3945` | `android13-5.15` | A15: 5.15.167; A16: 5.15.197 | none found |
| C75 4G | `RMX3941` | `android12-5.10`, `android15-6.6` | A14: 5.10.209; A15: 6.6.30 | none found |
| C75X | `RMX5020` | `android15-6.6` | A16: 6.6.118 | none found |
| GT2 | `RMX3551` | `android12-5.10` | A14: 5.10.209 | none found |
| GT3/NEO5 | `RMX3706` `RMX3709` | `android12-5.10` | A14: 5.10.198, 5.10.209; A15: 5.10.209, 5.10.226; A16: 5.10.236, 5.10.246 | official app: In-Depth Test app. CN (GT Neo5) only; global GT3 not documented. [realme or OPPO page](https://www.realmebbs.com/post-details/1626138770372190208) |
| GT5 150W | `RMX3820` | `android13-5.15` | A14: 5.15.123; A15: 5.15.167; A16: 5.15.180, 5.15.197 | official app: In-Depth Test app. CN only. [third-party page](https://www.droidrooter.com/blog/rootable-android-devices-complete-list-2026) |
| GT5 240W | `RMX3823` | `android13-5.15` | A14: 5.15.94, 5.15.123; A15: 5.15.149, 5.15.167; A16: 5.15.180, 5.15.197 | official app: In-Depth Test app. CN only. [third-party page](https://www.droidrooter.com/blog/rootable-android-devices-complete-list-2026) |
| GT5 PRO | `RMX3888` | `android14-6.1` | A14: 6.1.25*, 6.1.57; A15: 6.1.75, 6.1.118; A16: 6.1.118, 6.1.141; A17: 6.1.157 | official app: In-Depth Test app. CN only. [realme or OPPO page](https://www.realmebbs.com/post-details/1735132421420474368) |
| GT6 | `RMX3800` `RMX3851` | `android14-6.1` | A14: 6.1.57; A15: 6.1.75, 6.1.118; A16: 6.1.118, 6.1.141, 6.1.157; A17: 6.1.157 | official app: In-Depth Test app. CN units only; no app for global RMX3851. [third-party page](https://magiskcn.com/realme-unlock-app.html) |
| GT6T/6SE | `RMX3853` | `android14-6.1` | A14: 6.1.57; A15: 6.1.118; A16: 6.1.141, 6.1.157 | none found |
| GT7 | `RMX5061` `RMX6688` | `android14-6.1`, `android15-6.6` | `RMX5061`: A15: 6.1.115; A16: 6.1.134, 6.1.157; A17: 6.1.157, 6.1.172<br>`RMX6688`: A15: 6.6.30, 6.6.66; A16: 6.6.66, 6.6.89, 6.6.118; A17: 6.6.118 | official app: In-Depth Test app (ColorOS 17 version). CN-market units (RMX6688) on ColorOS 17 only; units sold outside mainland China not covered. [realme or OPPO page](https://www.oppo.cn/shop/thread-403035020-1) |
| GT7 PRO | `RMX5010` `RMX5011` `RMX5090` | `android15-6.6` | A15: 6.6.30, 6.6.66, 6.6.89; A16: 6.6.66, 6.6.89, 6.6.118; A17: 6.6.118 | official app: In-Depth Test app (ColorOS 17 version). CN-market units (RMX5010, RMX5090) only; global units not covered. [realme or OPPO page](https://www.oppo.cn/shop/thread-403035020-1) |
| GT7T | `RMX5085` | `android15-6.6` | A15: 6.6.50; A16: 6.6.118; A17: 6.6.118 | none found |
| GT8 | `RMX6699` | `android15-6.6` | A16: 6.6.66, 6.6.89, 6.6.118; A17: 6.6.118 | official app: In-Depth Test app (ColorOS 17 version). CN-market units on ColorOS 17; verified CN account and monthly quota. [realme or OPPO page](https://www.oppo.cn/shop/thread-403035020-1) |
| GT8 PRO | `RMX5200` `RMX5210` | `android16-6.12` | A16: 6.12.23, 6.12.58; A17: 6.12.69 | official app: In-Depth Test app (ColorOS 17 version). CN-market units on ColorOS 17 only; units sold outside mainland China not covered. [realme or OPPO page](https://www.oppo.cn/shop/thread-403035020-1) |
| GT 2 PRO | `RMX3300` `RMX3301` | `android12-5.10` | A14: 5.10.168, 5.10.198, 5.10.209; A15: 5.10.209, 5.10.226 | official app: In-Depth Test app. IN (RMX3301) per official post; EU units reported unsupported. [realme or OPPO page](https://c.realme.com/in/post-details/1526491339024314368) |
| GT NEO3 150W | `RMX3562` | `android12-5.10` | A14: 5.10.168, 5.10.209 | official app: In-Depth Test app. CN only. [third-party page](https://xdaforums.com/t/unlock-bootloader-on-indian-variant.4610627/) |
| GT NEO5 240W | `RMX3708` | `android12-5.10` | A14: 5.10.198; A15: 5.10.209, 5.10.226; A16: 5.10.236, 5.10.246 | official app: In-Depth Test app. CN only. [realme or OPPO page](https://www.realmebbs.com/post-details/1626138770372190208) |
| GT NEO6 | `RMX3852` | `android14-6.1` | A14: 6.1.57; A15: 6.1.118; A16: 6.1.118, 6.1.141, 6.1.157; A17: 6.1.157 | official app: In-Depth Test app. CN only. [realme or OPPO page](https://www.realmebbs.com/post-details/1868926687249940480) |
| GT NEO6 SE | `RMX3850` | `android14-6.1` | A14: 6.1.57; A15: 6.1.118; A16: 6.1.118, 6.1.141, 6.1.157; A17: 6.1.157 | official app: In-Depth Test app. CN only. [third-party page](https://magiskcn.com/realme-unlock-app.html) |
| GT NEO7 | `RMX5060` | `android14-6.1` | A15: 6.1.75, 6.1.128; A16: 6.1.134, 6.1.157; A17: 6.1.157 | official app: In-Depth Test app (ColorOS 17 version). CN-market units on ColorOS 17; verified CN account and monthly quota. [realme or OPPO page](https://www.oppo.cn/shop/thread-403035020-1) |
| GT NEO7 SE | `RMX5080` | `android15-6.6` | A15: 6.6.50; A16: 6.6.66, 6.6.89, 6.6.118; A17: 6.6.118 | official app: In-Depth Test app (ColorOS 17 version). CN-market units on ColorOS 17; verified CN account and monthly quota. [realme or OPPO page](https://www.oppo.cn/shop/thread-403035020-1) |
| GT NEO7 TURBO | `RMX5062` | `android14-6.1` | A15: 6.1.115; A16: 6.1.134, 6.1.157; A17: 6.1.157 | official app: In-Depth Test app (ColorOS 17 version). CN-market units on ColorOS 17; verified CN account and monthly quota. [realme or OPPO page](https://www.oppo.cn/shop/thread-403035020-1) |
| GT NEO7X | `RMX5071` | `android14-6.1` | A15: 6.1.75, 6.1.118; A16: 6.1.118, 6.1.141, 6.1.157 | official app: In-Depth Test app. CN only. [third-party page](https://m.zol.com.cn/article/9641866.html) |
| GT NEO 3 80W | `RMX3560` `RMX3561` | `android12-5.10` | A14: 5.10.168, 5.10.209 | official app: In-Depth Test app on CN firmware. CN firmware (RMX3560) only; IN/global RMX3561 need an unofficial region switch. [third-party page](https://xdaforums.com/t/unlock-bootloader-on-indian-variant.4610627/) |
| GT NEO 3 150W | `RMX3563` | `android12-5.10` | A14: 5.10.168, 5.10.209 | unofficial route: region switch to CN firmware (RMX3562) + In-Depth Test app. no official app for IN/EU firmware. [third-party page](https://xdaforums.com/t/unlock-bootloader-on-indian-variant.4610627/) |
| GT NEO 5 SE | `RMX3700` `RMX3701` | `android12-5.10` | A14: 5.10.168, 5.10.198, 5.10.209; A15: 5.10.226; A16: 5.10.236, 5.10.246 | official app: In-Depth Test app. CN only. [third-party page](https://magiskcn.com/realme-unlock-app.html) |
| NARZO 60 | `RMX3750` | `android15-6.6` | A15: 6.6.118 | official app: In-Depth Test app. IN only; tool built for Android 13 only. [realme or OPPO page](https://c.realme.com/in/post-details/1713849929648164864) |
| NARZO 70 5G | `RMX3869` | `android15-6.6` | A15: 6.6.82; A16: 6.6.118 | none found |
| NARZO 70 PRO | `RMX3868` | `android15-6.6` | A15: 6.6.82; A16: 6.6.118 | none found |
| NARZO 70 TURBO 5G | `RMX5003` | `android14-6.1` | A14: 6.1.75; A15: 6.1.128; A16: 6.1.157 | none found |
| NARZO 80 PRO 5G | `RMX5033` | `android14-6.1` | A15: 6.1.128; A16: 6.1.157 | none found |
| NARZO 80X 5G | `RMX3944` | `android13-5.15` | A15: 5.15.167; A16: 5.15.197 | none found |
| NARZO 90X | `RMX5264` | `android13-5.15`, `android17-6.18` | A16: 5.15.197; A17: 6.18.21* | none found |
| NARZO 100 LITE 5G | `RMX5261` | `android13-5.15` | A16: 5.15.197 | none found |
| NARZO N55 | `RMX3710` | `android15-6.6` | A15: 6.6.118 | none found |
| NARZO N65 5G | `RMX3997` | `android13-5.15` | A14: 5.15.149; A15: 5.15.167; A16: 5.15.197 | none found |
| NEO 8 | `RMX8899` | `android16-6.12` | A16: 6.12.38; A17: 6.12.69 | official app: In-Depth Test app (ColorOS 17 version). CN-market units on ColorOS 17; verified CN account and monthly quota. [realme or OPPO page](https://www.oppo.cn/shop/thread-403035020-1) |
| P1 5G | `RMX3870` | `android15-6.6` | A15: 6.6.82; A16: 6.6.118 | none found |
| P1 PRO 5G | `RMX3844` | `android12-5.10` | A14: 5.10.198; A15: 5.10.209, 5.10.226; A16: 5.10.246 | none found |
| P1 SPEED 5G | `RMX5004` | `android14-6.1` | A14: 6.1.75; A15: 6.1.75, 6.1.128; A16: 6.1.157 | none found |
| P2 PRO 5G | `RMX3987` | `android12-5.10` | A14: 5.10.198; A15: 5.10.226; A16: 5.10.246 | none found |
| P3 | `RMX5079` | `android14-6.1` | A16: 6.1.157 | none found |
| P3 5G | `RMX5070` | `android14-6.1` | A15: 6.1.75, 6.1.118; A16: 6.1.118, 6.1.157 | none found |
| P3 PRO 5G | `RMX5032` | `android14-6.1` | A15: 6.1.118; A16: 6.1.157 | none found |
| P3 ULTRA | `RMX5031` | `android14-6.1` | A15: 6.1.128 | none found |
| P3 ULTRA 5G | `RMX5030` | `android14-6.1` | A16: 6.1.157 | none found |
| P4 5G | `RMX5110` | `android14-6.1` | A15: 6.1.115; A16: 6.1.157; A17: 6.1.157 | none found |
| P4 POWER 5G | `RMX5107` | `android14-6.1` | A16: 6.1.157 | none found |
| P4 PRO 5G | `RMX5116` | `android15-6.6` | A15: 6.6.57; A16: 6.6.118; A17: 6.6.118 | none found |
| P4X 5G | `RMX5108` | `android14-6.1` | A15: 6.1.134; A16: 6.1.157; A17: 6.1.172 | none found |
| PAD 2 | `RMP2204` | `android12-5.10` | A14: 5.10.236 | none found |
| V50 | `RMX3783` | `android13-5.15` | A14: 5.15.123 | none found |
| V50S | `RMX3781` | `android13-5.15` | A14: 5.15.123 | none found |
| V60 | `RMX3995` | `android13-5.15` | A14: 5.15.149 | none found |
