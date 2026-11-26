# Wiring map from pixel.def

38 cells, 48 nets. Instance names are hierarchical: `pc0_apa0_acx6` = pixel_core `pc0` / preamp `pa0` / cell `x6`. The cell column is the full file name (`mag/generated/<cell>.mag`), e.g. `:getcell ../generated/<cell>`.

## By block

### pixel_core pc0 / aps ap0

| instance | cell | pin -> net |
|---|---|---|
| `pc0_aap0_acx0` | `_0_0cell_0_0n0_36_75_4` | `in[0]` -> `CRes`, `in[1]` -> `Vdd`, `out` -> `Vpd` |
| `pc0_aap0_acx1` | `_0_0cell_0_0n0_36_76_4` | `in[0]` -> `TX`, `in[1]` -> `Vpd`, `out` -> `pc0_aap0_aa` |
| `pc0_aap0_acx2` | `_0_0cell_0_0n0_380_75_4` | `in[0]` -> `pc0_aap0_aa`, `in[1]` -> `Vdd`, `out` -> `pc0_aap0_ab` |
| `pc0_aap0_acx3` | `_0_0cell_0_0n0_310_75_4` | `in[0]` -> `CSel`, `in[1]` -> `pc0_aap0_ab`, `out` -> `apsOut` |

**Port nets** (`<block pin name from pixel.spice>` = `<net in the DEF>`)

- `in_51_6` = `CRes` (cx0.in[0])
- `in_52_6` = `TX` (cx1.in[0])
- `in_53_6` = `CSel` (cx3.in[0])
- `in_50_6` = `Vpd` (cx0.out, cx1.in[1])
- `out` = `apsOut` (cx3.out)

### pixel_core pc0 / binning bi0

| instance | cell | pin -> net |
|---|---|---|
| `pc0_abi0_acx0` | `_0_0cell_0_0n1` | `in[0]` -> `enableBinning`, `in[1]` -> `Vpd__bin`, `out` -> `Vpd` |
| `pc0_abi0_acx1` | `_0_0cell_0_0ginvx0` | `in[0]` -> `enableBinning`, `out` -> `pc0_abi0_aa` |
| `pc0_abi0_acx2` | `_0_0cell_0_0p1` | `in[0]` -> `pc0_abi0_aa`, `in[1]` -> `Vpr__bin`, `out` -> `pc0_aVpr` |

**Port nets** (`<block pin name from pixel.spice>` = `<net in the DEF>`)

- `in_50_6` = `Vpd` (cx0.out)
- `in_52_6` = `enableBinning` (cx0.in[0], cx1.in[0])
- `in_51_6` = `pc0_aVpr` (cx2.out)

### pixel_core pc0 / champ ca0

| instance | cell | pin -> net |
|---|---|---|
| `pc0_aca0_acpx0` | `_0_0cell_0_0gpd1x0` | `in[0]` -> `Vidiff`, `out` -> `pc0_aVdiff` |
| `pc0_aca0_acx0` | `_0_0cell_0_0p1` | `in[0]` -> `nRstChAmp`, `in[1]` -> `pc0_aca0_aa`, `out` -> `pc0_aVdiff` |
| `pc0_aca0_acx1` | `_0_0cell_0_0p0_37_754_4` | `in[0]` -> `pc0_aca0_aa`, `in[1]` -> `Vdd`, `out` -> `pc0_aVdiff` |

**Port nets** (`<block pin name from pixel.spice>` = `<net in the DEF>`)

- `in_51_6` = `Vidiff` (cpx0.in[0])
- `in_52_6` = `nRstChAmp` (cx0.in[0])
- `out` = `pc0_aVdiff` (cx0.out, cpx0.out, cx1.out)

### pixel_core pc0 / comparators ch0

| instance | cell | pin -> net |
|---|---|---|
| `pc0_ach0_acx0` | `_0_0cell_0_0gffx0` | `in[0]` -> `pc0_aVdiff`, `in[1]` -> `VIon`, `out` -> `VON` |
| `pc0_ach0_acx1` | `_0_0cell_0_0gffx0` | `in[0]` -> `pc0_aVdiff`, `in[1]` -> `VIoff`, `out` -> `VnOFF` |

**Port nets** (`<block pin name from pixel.spice>` = `<net in the DEF>`)

- `in_51_6` = `VIon` (cx0.in[1])
- `in_52_6` = `VIoff` (cx1.in[1])
- `out_50_6` = `VON` (cx0.out)
- `out_51_6` = `VnOFF` (cx1.out)
- `in_50_6` = `pc0_aVdiff` (cx0.in[0], cx1.in[0])

### pixel_core pc0 / ota_buff ob0

| instance | cell | pin -> net |
|---|---|---|
| `pc0_aob0_acx0` | `_0_0cell_0_0p0_340_754_4` | `in[0]` -> `pc0_aob0_ab__l`, `in[1]` -> `pc0_aob0_ab__l`, `out` -> `Vdd` |
| `pc0_aob0_acx1` | `_0_0cell_0_0p0_340_754_4` | `in[0]` -> `pc0_aob0_ab__l`, `in[1]` -> `pc0_aVprBuff`, `out` -> `Vdd` |
| `pc0_aob0_acx2` | `_0_0cell_0_0n0_316_7107_4` | `in[0]` -> `pc0_aVprAmp`, `in[1]` -> `pc0_aob0_ab__l`, `out` -> `pc0_aob0_aa` |
| `pc0_aob0_acx3` | `_0_0cell_0_0n0_316_7107_4` | `in[0]` -> `pc0_aVprBuff`, `in[1]` -> `pc0_aVprBuff`, `out` -> `pc0_aob0_aa` |
| `pc0_aob0_acx4` | `_0_0cell_0_0n0_316_767_4` | `in[0]` -> `VIprBuff`, `in[1]` -> `GND`, `out` -> `pc0_aob0_aa` |

**Port nets** (`<block pin name from pixel.spice>` = `<net in the DEF>`)

- `in_51_6` = `VIprBuff` (cx4.in[0])
- `in_50_6` = `pc0_aVprAmp` (cx2.in[0])

### pixel_core pc0 / photoreceptor pr0

| instance | cell | pin -> net |
|---|---|---|
| `pc0_apr0_acx0` | `_0_0cell_0_0p0_36_74_4` | `in[0]` -> `Vg__fb`, `in[1]` -> `Vpd`, `out` -> `pc0_aVpr` |
| `pc0_apr0_acx1` | `_0_0cell_0_0g2n_01ax0` | `in[0]` -> `Vpd`, `in[1]` -> `Vcasc`, `in[2]` -> `Vipr`, `out` -> `pc0_aVpr` |

**Port nets** (`<block pin name from pixel.spice>` = `<net in the DEF>`)

- `in_50_6` = `Vpd` (cx0.in[1], cx1.in[0])
- `in_51_6` = `Vcasc` (cx1.in[1])
- `in_52_6` = `Vg__fb` (cx0.in[0])
- `in_53_6` = `Vipr` (cx1.in[2])
- `out` = `pc0_aVpr` (cx0.out, cx1.out)

### pixel_core pc0 / preamp pa0

| instance | cell | pin -> net |
|---|---|---|
| `pc0_apa0_acx0` | `_0_0cell_0_0ginvx0` | `in[0]` -> `byp`, `out` -> `pc0_apa0_anbyp` |
| `pc0_apa0_acx1` | `_0_0cell_0_0p1` | `in[0]` -> `pc0_apa0_anbyp`, `in[1]` -> `pc0_aVprAmp`, `out` -> `pc0_aVpr` |
| `pc0_apa0_acx2` | `_0_0cell_0_0p1` | `in[0]` -> `byp`, `in[1]` -> `pc0_aVprAmp`, `out` -> `pc0_apa0_aa` |
| `pc0_apa0_acx3` | `_0_0cell_0_0p0_314_727_4` | `in[0]` -> `pc0_apa0_aVmirr0`, `in[1]` -> `pc0_aVpr`, `out` -> `pc0_apa0_aVmirr0` |
| `pc0_apa0_acx4` | `_0_0cell_0_0n0_36_727_4` | `in[0]` -> `VIprMirr`, `in[1]` -> `GND`, `out` -> `pc0_apa0_aVmirr0` |
| `pc0_apa0_acx5` | `_0_0cell_0_0n0_36_74_4` | `in[0]` -> `rstMirrAmp`, `in[1]` -> `pc0_apa0_aVmirr0`, `out` -> `pc0_apa0_aVmirr1` |
| `pc0_apa0_acx6` | `_0_0cell_0_0p0_314_727_4` | `in[0]` -> `pc0_apa0_aVmirr1`, `in[1]` -> `pc0_aVpr`, `out` -> `pc0_apa0_aa` |
| `pc0_apa0_aprstack0` | `pr__stack_33_76_72_4` | `top` -> `pc0_apa0_aa` |

**Port nets** (`<block pin name from pixel.spice>` = `<net in the DEF>`)

- `in_51_6` = `VIprMirr` (cx4.in[0])
- `in_52_6` = `rstMirrAmp` (cx5.in[0])
- `in_53_6` = `byp` (cx2.in[0], cx0.in[0])
- `in_50_6` = `pc0_aVpr` (cx6.in[1], cx1.out, cx3.in[1])
- `out` = `pc0_aVprAmp` (cx1.in[1], cx2.in[1])

### pixel_logic pl0 / off_handler offh0

| instance | cell | pin -> net |
|---|---|---|
| `pl0_aoffh0_acpx0` | `_0_0cell_0_0gpd1x1` | `in[0]` -> `pl0_aoffh0_aa`, `out` -> `RR` |
| `pl0_aoffh0_acpx1` | `_0_0cell_0_0gpd2x0` | `in[0]` -> `RA`, `in[1]` -> `pl0_aoffh0_aa`, `out` -> `CROFF` |
| `pl0_aoffh0_acx0` | `_0_0cell_0_0gffx1` | `in[0]` -> `VnOFF`, `in[1]` -> `VIoffh`, `out` -> `pl0_aoffh0_aa` |

**Port nets** (`<block pin name from pixel.spice>` = `<net in the DEF>`)

- `VnOFF` = `VnOFF` (cx0.in[0])
- `VIoffh` = `VIoffh` (cx0.in[1])
- `RA` = `RA` (cpx1.in[0])
- `RR` = `RR` (cpx0.out)
- `CROFF` = `CROFF` (cpx1.out)

### pixel_logic pl0 / on_handler onh0

| instance | cell | pin -> net |
|---|---|---|
| `pl0_aonh0_acpx0` | `_0_0cell_0_0gpd1x1` | `in[0]` -> `VON`, `out` -> `RR` |
| `pl0_aonh0_acpx1` | `_0_0cell_0_0gpd2x1` | `in[0]` -> `RA`, `in[1]` -> `VON`, `out` -> `CRON` |

**Port nets** (`<block pin name from pixel.spice>` = `<net in the DEF>`)

- `VON` = `VON` (cpx1.in[1], cpx0.in[0])
- `RA` = `RA` (cpx1.in[0])
- `RR` = `RR` (cpx0.out)
- `CRON` = `CRON` (cpx1.out)

### pixel_logic pl0 / reset r0

| instance | cell | pin -> net |
|---|---|---|
| `pl0_ar0_acpx0` | `_0_0cell_0_0gpu1x0` | `in[0]` -> `Vref`, `out` -> `nRstChAmp` |
| `pl0_ar0_acx0` | `_0_0cell_0_0p0_36_730_4` | `in[0]` -> `nRstChAmp`, `in[1]` -> `Vdd`, `out` -> `rstMirrAmp` |
| `pl0_ar0_acx1` | `_0_0cell_0_0n0_330_72_4` | `in[0]` -> `nRstChAmp`, `in[1]` -> `GND`, `out` -> `rstMirrAmp` |
| `pl0_ar0_acx2` | `_0_0cell_0_0n0_36_78_4` | `in[0]` -> `RA`, `in[1]` -> `nRstChAmp`, `out` -> `pl0_ar0_ab` |
| `pl0_ar0_acx3` | `_0_0cell_0_0n0_36_78_4` | `in[0]` -> `CA`, `in[1]` -> `pl0_ar0_ab`, `out` -> `rGND` |
| `pl0_ar0_acx4` | `_0_0cell_0_0n0_36_78_4` | `in[0]` -> `reset`, `in[1]` -> `nRstChAmp`, `out` -> `rGND` |

**Port nets** (`<block pin name from pixel.spice>` = `<net in the DEF>`)

- `rstMirrAmp` = `rstMirrAmp` (cx1.out, cx0.out)
- `nRstChAmp` = `nRstChAmp` (cpx0.out, cx1.in[0], cx4.in[1], cx2.in[1], cx0.in[0])
- `forceReset` = `reset` (cx4.in[0])
- `Vref` = `Vref` (cpx0.in[0])
- `RA` = `RA` (cx2.in[0])
- `CA` = `CA` (cx3.in[0])
- `rGND` = `rGND` (cx4.out, cx3.out)

## By net

`*` = the net connects more than one block (needs a wire between them).

| net | connects |
|---|---|
| `CRes`* | **port CRes**; aps ap0:cx0.in[0] |
| `TX`* | **port TX**; aps ap0:cx1.in[0] |
| `CSel`* | **port CSel**; aps ap0:cx3.in[0] |
| `Vpd`* | **port Vpd**; aps ap0:cx0.out; aps ap0:cx1.in[1]; binning bi0:cx0.out; photoreceptor pr0:cx0.in[1]; photoreceptor pr0:cx1.in[0] |
| `Vcasc`* | **port Vcasc**; photoreceptor pr0:cx1.in[1] |
| `Vg__fb`* | **port Vg_fb**; photoreceptor pr0:cx0.in[0] |
| `Vipr`* | **port Vipr**; photoreceptor pr0:cx1.in[2] |
| `enableBinning`* | **port enableBinning**; binning bi0:cx0.in[0]; binning bi0:cx1.in[0] |
| `VIprMirr`* | **port VIprMirr**; preamp pa0:cx4.in[0] |
| `rstMirrAmp`* | preamp pa0:cx5.in[0]; reset r0:cx1.out; reset r0:cx0.out |
| `byp`* | **port byp**; preamp pa0:cx2.in[0]; preamp pa0:cx0.in[0] |
| `VIprBuff`* | **port VIprBuff**; ota_buff ob0:cx4.in[0] |
| `Vidiff`* | **port Vidiff**; champ ca0:cpx0.in[0] |
| `nRstChAmp`* | champ ca0:cx0.in[0]; reset r0:cpx0.out; reset r0:cx1.in[0]; reset r0:cx4.in[1]; reset r0:cx2.in[1]; reset r0:cx0.in[0] |
| `VIon`* | **port VIon**; comparators ch0:cx0.in[1] |
| `VIoff`* | **port VIoff**; comparators ch0:cx1.in[1] |
| `apsOut`* | **port apsOut**; aps ap0:cx3.out |
| `Vpd__bin` | binning bi0:cx0.in[1] |
| `Vpr__bin` | binning bi0:cx2.in[1] |
| `VON`* | comparators ch0:cx0.out; on_handler onh0:cpx1.in[1]; on_handler onh0:cpx0.in[0] |
| `VnOFF`* | comparators ch0:cx1.out; off_handler offh0:cx0.in[0] |
| `GND`* | preamp pa0:cx4.in[1]; ota_buff ob0:cx4.in[1]; reset r0:cx1.in[1] |
| `Vdd`* | champ ca0:cx1.in[1]; aps ap0:cx2.in[1]; aps ap0:cx0.in[1]; ota_buff ob0:cx0.out; ota_buff ob0:cx1.out; reset r0:cx0.in[1] |
| `reset`* | **port reset**; reset r0:cx4.in[0] |
| `Vref`* | **port Vref**; reset r0:cpx0.in[0] |
| `VIoffh`* | **port VIoffh**; off_handler offh0:cx0.in[1] |
| `RA`* | **port RA**; off_handler offh0:cpx1.in[0]; on_handler onh0:cpx1.in[0]; reset r0:cx2.in[0] |
| `CA`* | **port CA**; reset r0:cx3.in[0] |
| `rGND`* | **port rGND**; reset r0:cx4.out; reset r0:cx3.out |
| `RR`* | **port RR**; off_handler offh0:cpx0.out; on_handler onh0:cpx0.out |
| `CRON`* | **port CRON**; on_handler onh0:cpx1.out |
| `CROFF`* | **port CROFF**; off_handler offh0:cpx1.out |
| `pc0_aVpr`* | preamp pa0:cx6.in[1]; preamp pa0:cx1.out; preamp pa0:cx3.in[1]; binning bi0:cx2.out; photoreceptor pr0:cx0.out; photoreceptor pr0:cx1.out |
| `pc0_aVprAmp`* | preamp pa0:cx1.in[1]; preamp pa0:cx2.in[1]; ota_buff ob0:cx2.in[0] |
| `pc0_aVdiff`* | champ ca0:cx0.out; champ ca0:cpx0.out; champ ca0:cx1.out; comparators ch0:cx0.in[0]; comparators ch0:cx1.in[0] |
| `pc0_aVprBuff` | ota_buff ob0:cx3.in[0]; ota_buff ob0:cx3.in[1]; ota_buff ob0:cx1.in[1] |
| `pc0_apa0_aVmirr1` | preamp pa0:cx6.in[0]; preamp pa0:cx5.out |
| `pc0_apa0_aa` | preamp pa0:cx6.out; preamp pa0:cx2.out; preamp pa0:prstack0.top |
| `pc0_apa0_aVmirr0` | preamp pa0:cx5.in[1]; preamp pa0:cx4.out; preamp pa0:cx3.in[0]; preamp pa0:cx3.out |
| `pc0_apa0_anbyp` | preamp pa0:cx1.in[0]; preamp pa0:cx0.out |
| `pc0_aca0_aa` | champ ca0:cx0.in[1]; champ ca0:cx1.in[0] |
| `pc0_aap0_aa` | aps ap0:cx2.in[0]; aps ap0:cx1.out |
| `pc0_aap0_ab` | aps ap0:cx2.out; aps ap0:cx3.in[1] |
| `pc0_abi0_aa` | binning bi0:cx2.in[0]; binning bi0:cx1.out |
| `pc0_aob0_aa` | ota_buff ob0:cx4.out; ota_buff ob0:cx2.out; ota_buff ob0:cx3.out |
| `pc0_aob0_ab__l` | ota_buff ob0:cx2.in[1]; ota_buff ob0:cx0.in[0]; ota_buff ob0:cx0.in[1]; ota_buff ob0:cx1.in[0] |
| `pl0_aoffh0_aa` | off_handler offh0:cx0.out; off_handler offh0:cpx0.in[0]; off_handler offh0:cpx1.in[1] |
| `pl0_ar0_ab` | reset r0:cx2.out; reset r0:cx3.in[1] |
