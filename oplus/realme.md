# realme models

[Back to the lineup page](./README.md)

A realme phone takes a [generic GKI kernel](./README.md#generic-gki-files). `adb shell uname -r` prints the kernel the phone runs, for example `6.6.89-android15-8-o-g…-4k`, and the kernel for it is the one with that version and that `androidNN`: `GKI-android15-6.6.89`.

The table lists the 90 models (117 model codes) whose firmware runs a GKI kernel, with the kernel versions under each Android version. It is taken from [oem-kernel-build-version](https://github.com/luigimak/oem-kernel-build-version) as it was on 2026-12-19 and uses the model names of that database. Where the codes of one name run different kernel lines, they are different phones and are listed apart. `*` marks a version that has no kernel here: 6.1.25 and 6.18.21.

14 more models in the database only have firmware with a 4.19 or 5.4 kernel. Those are not GKI kernels, and there is no kernel for them here.

The bootloader has to be unlocked before a custom kernel can be flashed. None of these kernels was booted on a phone.

| Model | Codes | Kernel line | Kernel versions by Android version |
| --- | --- | --- | --- |
| 10 | `RMX3630` | `android12-5.10` | A14: 5.10.198, 5.10.226, 5.10.236 |
| 10 PRO+ | `RMX3686` `RMX3687` | `android15-6.6` | A15: 6.6.30, 6.6.82 |
| 11 4G | `RMX3636` | `android12-5.10` | A15: 5.10.226, 5.10.236 |
| 11 5G | `RMX3780` | `android13-5.15` | A14: 5.15.104, 5.15.123, 5.15.149; A15: 5.15.149, 5.15.180, 5.15.197 |
| 11 PRO 5G | `RMX3770` `RMX3771` | `android15-6.6` | A15: 6.6.118 |
| 11 PRO+ 5G | `RMX3740` `RMX3741` | `android15-6.6` | A15: 6.6.30, 6.6.118 |
| 11X 5G | `RMX3785` | `android13-5.15` | A14: 5.15.149; A15: 5.15.180, 5.15.197 |
| 12 | `RMX3999` | `android13-5.15` | A14: 5.15.123, 5.15.149; A15: 5.15.167; A16: 5.15.180, 5.15.197 |
| 12 4G | `RMX3871` | `android13-5.15` | A15: 5.15.149, 5.15.167 |
| 12 5G | `RMX3992` | `android13-5.15` | A14: 5.15.123; A15: 5.15.167; A16: 5.15.197 |
| 12 PRO | `RMX3842` `RMX3843` | `android12-5.10` | A14: 5.10.198; A15: 5.10.226; A16: 5.10.246 |
| 12 PRO+ 5G | `RMX3840` `RMX3841` | `android12-5.10` | A14: 5.10.198; A15: 5.10.209, 5.10.226; A16: 5.10.246 |
| 12+ 5G | `RMX3867` | `android15-6.6` | A15: 6.6.82; A16: 6.6.89, 6.6.118 |
| 12X | `RMX3993` `RMX3998` | `android13-5.15` | A14: 5.15.123, 5.15.149; A15: 5.15.167; A16: 5.15.197 |
| 13 | `RMX3951` `RMX3952` | `android13-5.15` | A14: 5.15.149; A15: 5.15.167; A16: 5.15.180, 5.15.197 |
| 13 PRO | `RMX3988` `RMX3989` `RMX3990` `RMX5002` | `android12-5.10`, `android14-6.1` | `RMX3988` `RMX3989` `RMX3990`: A14: 5.10.198, 5.10.209; A15: 5.10.226; A16: 5.10.246<br>`RMX5002`: A14: 6.1.57 |
| 13 PRO+ 5G | `RMX3920` `RMX3921` | `android12-5.10` | A14: 5.10.198, 5.10.209; A15: 5.10.226; A16: 5.10.246 |
| 13+ 5G | `RMX5000` | `android14-6.1` | A14: 6.1.75; A15: 6.1.128; A16: 6.1.157 |
| 14 PRO | `RMX5055` `RMX5056` `RMX5057` | `android14-6.1` | A15: 6.1.128; A16: 6.1.157 |
| 14 PRO+ 5G | `RMX5050` `RMX5051` `RMX5054` | `android14-6.1` | A15: 6.1.75, 6.1.118; A16: 6.1.157 |
| 14/P3 | `RMX5075` | `android14-6.1` | A15: 6.1.118; A16: 6.1.157 |
| 14T | `RMX5074` `RMX5078` | `android13-5.15` | A15: 5.15.149, 5.15.167; A16: 5.15.197 |
| 14X | `RMX3943` | `android13-5.15`, `android17-6.18` | A16: 5.15.197; A17: 6.18.21* |
| 14X 5G | `RMX3940` | `android13-5.15` | A14: 5.15.149; A15: 5.15.167; A16: 5.15.197 |
| 15 | `RMX5106` | `android14-6.1` | A15: 6.1.115; A16: 6.1.157; A17: 6.1.157 |
| 15 5G | `RMX5105` | `android14-6.1` | A15: 6.1.115; A16: 6.1.157 |
| 15 PRO | `RMX5100` `RMX5101` | `android15-6.6` | A15: 6.6.57; A16: 6.6.118; A17: 6.6.118 |
| 15T | `RMX5111` `RMX5112` | `android13-5.15` | A15: 5.15.180; A16: 5.15.197 |
| 15X 5G | `RMX5250` | `android13-5.15`, `android17-6.18` | A15: 5.15.180; A16: 5.15.197; A17: 6.18.21* |
| 16 5G | `RMX5171` | `android13-5.15` | A16: 5.15.197 |
| 16 PRO | `RMX5120` | `android14-6.1` | A16: 6.1.134, 6.1.157; A17: 6.1.157 |
| 16 PRO+ | `RMX5131` | `android15-6.6` | A16: 6.6.89, 6.6.118; A17: 6.6.118 |
| 16T | `RMX5268` | `android13-5.15` | A16: 5.15.197 |
| C63 5G | `RMX3950` | `android13-5.15` | A14: 5.15.149; A15: 5.15.167; A16: 5.15.197 |
| C67 5G | `RMX3782` | `android13-5.15` | A14: 5.15.149; A15: 5.15.180, 5.15.197 |
| C73 5G | `RMX3945` | `android13-5.15` | A15: 5.15.167; A16: 5.15.197 |
| C75 4G | `RMX3941` | `android12-5.10`, `android15-6.6` | A14: 5.10.209; A15: 6.6.30 |
| C75X | `RMX5020` | `android15-6.6` | A16: 6.6.118 |
| GT2 | `RMX3551` | `android12-5.10` | A14: 5.10.209 |
| GT3/NEO5 | `RMX3706` `RMX3709` | `android12-5.10` | A14: 5.10.198, 5.10.209; A15: 5.10.209, 5.10.226; A16: 5.10.236, 5.10.246 |
| GT5 150W | `RMX3820` | `android13-5.15` | A14: 5.15.123; A15: 5.15.167; A16: 5.15.180, 5.15.197 |
| GT5 240W | `RMX3823` | `android13-5.15` | A14: 5.15.94, 5.15.123; A15: 5.15.149, 5.15.167; A16: 5.15.180, 5.15.197 |
| GT5 PRO | `RMX3888` | `android14-6.1` | A14: 6.1.25*, 6.1.57; A15: 6.1.75, 6.1.118; A16: 6.1.118, 6.1.141; A17: 6.1.157 |
| GT6 | `RMX3800` `RMX3851` | `android14-6.1` | A14: 6.1.57; A15: 6.1.75, 6.1.118; A16: 6.1.118, 6.1.141, 6.1.157; A17: 6.1.157 |
| GT6T/6SE | `RMX3853` | `android14-6.1` | A14: 6.1.57; A15: 6.1.118; A16: 6.1.141, 6.1.157 |
| GT7 | `RMX5061` `RMX6688` | `android14-6.1`, `android15-6.6` | `RMX5061`: A15: 6.1.115; A16: 6.1.134, 6.1.157; A17: 6.1.157, 6.1.172<br>`RMX6688`: A15: 6.6.30, 6.6.66; A16: 6.6.66, 6.6.89, 6.6.118; A17: 6.6.118 |
| GT7 PRO | `RMX5010` `RMX5011` `RMX5090` | `android15-6.6` | A15: 6.6.30, 6.6.66, 6.6.89; A16: 6.6.66, 6.6.89, 6.6.118; A17: 6.6.118 |
| GT7T | `RMX5085` | `android15-6.6` | A15: 6.6.50; A16: 6.6.118; A17: 6.6.118 |
| GT8 | `RMX6699` | `android15-6.6` | A16: 6.6.66, 6.6.89, 6.6.118; A17: 6.6.118 |
| GT8 PRO | `RMX5200` `RMX5210` | `android16-6.12` | A16: 6.12.23, 6.12.58; A17: 6.12.69 |
| GT 2 PRO | `RMX3300` `RMX3301` | `android12-5.10` | A14: 5.10.168, 5.10.198, 5.10.209; A15: 5.10.209, 5.10.226 |
| GT NEO3 150W | `RMX3562` | `android12-5.10` | A14: 5.10.168, 5.10.209 |
| GT NEO5 240W | `RMX3708` | `android12-5.10` | A14: 5.10.198; A15: 5.10.209, 5.10.226; A16: 5.10.236, 5.10.246 |
| GT NEO6 | `RMX3852` | `android14-6.1` | A14: 6.1.57; A15: 6.1.118; A16: 6.1.118, 6.1.141, 6.1.157; A17: 6.1.157 |
| GT NEO6 SE | `RMX3850` | `android14-6.1` | A14: 6.1.57; A15: 6.1.118; A16: 6.1.118, 6.1.141, 6.1.157; A17: 6.1.157 |
| GT NEO7 | `RMX5060` | `android14-6.1` | A15: 6.1.75, 6.1.128; A16: 6.1.134, 6.1.157; A17: 6.1.157 |
| GT NEO7 SE | `RMX5080` | `android15-6.6` | A15: 6.6.50; A16: 6.6.66, 6.6.89, 6.6.118; A17: 6.6.118 |
| GT NEO7 TURBO | `RMX5062` | `android14-6.1` | A15: 6.1.115; A16: 6.1.134, 6.1.157; A17: 6.1.157 |
| GT NEO7X | `RMX5071` | `android14-6.1` | A15: 6.1.75, 6.1.118; A16: 6.1.118, 6.1.141, 6.1.157 |
| GT NEO 3 80W | `RMX3560` `RMX3561` | `android12-5.10` | A14: 5.10.168, 5.10.209 |
| GT NEO 3 150W | `RMX3563` | `android12-5.10` | A14: 5.10.168, 5.10.209 |
| GT NEO 5 SE | `RMX3700` `RMX3701` | `android12-5.10` | A14: 5.10.168, 5.10.198, 5.10.209; A15: 5.10.226; A16: 5.10.236, 5.10.246 |
| NARZO 60 | `RMX3750` | `android15-6.6` | A15: 6.6.118 |
| NARZO 70 5G | `RMX3869` | `android15-6.6` | A15: 6.6.82; A16: 6.6.118 |
| NARZO 70 PRO | `RMX3868` | `android15-6.6` | A15: 6.6.82; A16: 6.6.118 |
| NARZO 70 TURBO 5G | `RMX5003` | `android14-6.1` | A14: 6.1.75; A15: 6.1.128; A16: 6.1.157 |
| NARZO 80 PRO 5G | `RMX5033` | `android14-6.1` | A15: 6.1.128; A16: 6.1.157 |
| NARZO 80X 5G | `RMX3944` | `android13-5.15` | A15: 5.15.167; A16: 5.15.197 |
| NARZO 90X | `RMX5264` | `android13-5.15`, `android17-6.18` | A16: 5.15.197; A17: 6.18.21* |
| NARZO 100 LITE 5G | `RMX5261` | `android13-5.15` | A16: 5.15.197 |
| NARZO N55 | `RMX3710` | `android15-6.6` | A15: 6.6.118 |
| NARZO N65 5G | `RMX3997` | `android13-5.15` | A14: 5.15.149; A15: 5.15.167; A16: 5.15.197 |
| NEO 8 | `RMX8899` | `android16-6.12` | A16: 6.12.38; A17: 6.12.69 |
| P1 5G | `RMX3870` | `android15-6.6` | A15: 6.6.82; A16: 6.6.118 |
| P1 PRO 5G | `RMX3844` | `android12-5.10` | A14: 5.10.198; A15: 5.10.209, 5.10.226; A16: 5.10.246 |
| P1 SPEED 5G | `RMX5004` | `android14-6.1` | A14: 6.1.75; A15: 6.1.75, 6.1.128; A16: 6.1.157 |
| P2 PRO 5G | `RMX3987` | `android12-5.10` | A14: 5.10.198; A15: 5.10.226; A16: 5.10.246 |
| P3 | `RMX5079` | `android14-6.1` | A16: 6.1.157 |
| P3 5G | `RMX5070` | `android14-6.1` | A15: 6.1.75, 6.1.118; A16: 6.1.118, 6.1.157 |
| P3 PRO 5G | `RMX5032` | `android14-6.1` | A15: 6.1.118; A16: 6.1.157 |
| P3 ULTRA | `RMX5031` | `android14-6.1` | A15: 6.1.128 |
| P3 ULTRA 5G | `RMX5030` | `android14-6.1` | A16: 6.1.157 |
| P4 5G | `RMX5110` | `android14-6.1` | A15: 6.1.115; A16: 6.1.157; A17: 6.1.157 |
| P4 POWER 5G | `RMX5107` | `android14-6.1` | A16: 6.1.157 |
| P4 PRO 5G | `RMX5116` | `android15-6.6` | A15: 6.6.57; A16: 6.6.118; A17: 6.6.118 |
| P4X 5G | `RMX5108` | `android14-6.1` | A15: 6.1.134; A16: 6.1.157; A17: 6.1.172 |
| PAD 2 | `RMP2204` | `android12-5.10` | A14: 5.10.236 |
| V50 | `RMX3783` | `android13-5.15` | A14: 5.15.123 |
| V50S | `RMX3781` | `android13-5.15` | A14: 5.15.123 |
| V60 | `RMX3995` | `android13-5.15` | A14: 5.15.149 |
