# WCNSS Connectivity Investigation — Ground Truth Analysis

## Summary

Deep reconnaissance of the djb77 stock kernel (`drivers/net/wireless/wcnss/wcnss_wlan.c`)
versus mainline `drivers/soc/qcom/wcnss_ctrl.c`, performed to determine the root cause of
the Samsung WCN3620 firmware silently rejecting the NV blob.

---

## Part 1: The 29KB NV Blob — Full TLV Stack

**File:** `WCNSS_qcom_wlan_nv.bin` (source: `djb77_port/`)
**Size:** 29,816 bytes (29.1 KB)
**Non-zero bytes:** 22,356 (75%)

**Verdict: Dense, legitimate RF calibration data. Not padding.**

The blob contains continuous data from offset `0x0000` to `0x7478`:
- Begins with `0xFFFFFFFF` — the standard Qualcomm NV header magic
- Followed by RF power tables, channel frequency configs, and hardware-specific parameters
- No "zero sea" padding, no `SEC_NV`/`SAMSUNG` ASCII wrapper
- The entire 29KB is meaningful Type-Length-Value (TLV) encoded firmware configuration

The firmware needs every byte. The open-source fallback (withholding the blob entirely) will
not work because the firmware has no generic defaults for Samsung's RF front-end.

---

## Part 2: Struct Alignment — NOT the Problem

Byte-for-byte comparison of the NV download request structure:

| Field             | djb77 (`nvbin_dnld_req_params`) | Mainline (`wcnss_download_nv_req`) | Size |
|-------------------|---------------------------------|------------------------------------|------|
| `hdr.msg_type`    | `u32`                           | `u32 type`                         | 4B   |
| `hdr.msg_len`     | `u32`                           | `u32 len`                          | 4B   |
| `frag_number`     | `u16`                           | `u16 seq`                          | 2B   |
| **`msg_flags`**   | **`u16`** (flags bitmap)        | **`u16 last`** (plain 0/1)         | 2B   |
| `nvbin_buffer_size` | `u32`                         | `u32 frag_size`                    | 4B   |
| data              | variable                        | `u8 fragment[]`                    | —    |

**No struct misalignment.** The payload lands exactly where the firmware expects it. This is
not the root cause of the silent rejection.

---

## Part 3: The Smoking Gun — `CAN_RECEIVE_CALDATA` (bit 15) Missing

### djb77 behaviour on the last NV fragment:

```c
#define LAST_FRAGMENT       (1 << 0)   /* = 0x0001 */
#define CAN_RECEIVE_CALDATA (1 << 15)  /* = 0x8000 */

/* On final fragment only: */
msg_flags |= LAST_FRAGMENT;        /* bit 0 */
msg_flags |= CAN_RECEIVE_CALDATA;  /* bit 15 */
/* Wire value: 0x8001 */
```

### Mainline behaviour:

```c
req->last = 1;  /* Wire value: 0x0001 — bit 15 never set */
```

**The Samsung firmware interprets bit 15 as:** *"this driver is capable of receiving
calibration data back after cold boot."*

Without bit 15, the firmware likely refuses to complete cold boot. Instead of signalling
`WCNSS_CBC_COMPLETE_IND`, it may:
- Send `WCNSS_UPLOAD_CAL_REQ` (type `0x01000004`) expecting the driver to handle it
- Silently abort because the driver declared it cannot receive calibrated data
- Stall indefinitely, causing the 30s timeout we observe

Mainline's message handler also has **no case for `WCNSS_UPLOAD_CAL_REQ`**, so even if the
firmware sends it as a probe, mainline logs "unknown message type" and ignores it.

---

## Part 4: Secondary Missing Piece — `WCNSS_BUILD_VERSION_REQ`

In djb77, **immediately after receiving `VERSION_RSP`** for PRONTO hardware (which the
WCN3620 is), the driver sends a `WCNSS_BUILD_VER_REQ` (type `0x01000009`) fire-and-forget
before scheduling the NV download:

```c
case WCNSS_PRONTO_HW:
    smd_msg.msg_type = WCNSS_BUILD_VER_REQ;
    smd_msg.msg_len  = sizeof(smd_msg);
    wcnss_smd_tx(&smd_msg, smd_msg.msg_len);   /* fire-and-forget */
    schedule_work(&penv->wcnssctrl_nvbin_dnld_work);
    break;
```

Mainline defines `WCNSS_BUILD_VERSION_REQ = 0x01000009` in the enum but **never transmits
it**. The Samsung firmware may expect this exchange as a PRONTO handshake before it begins
processing the NV payload.

---

## The Fix (wcnss_ctrl.c — no full fork required)

### Patch 1 — Set `CAN_RECEIVE_CALDATA` on final fragment (PRIMARY FIX)

```c
/* Before: */
req->last = 1;

/* After: */
#define WCNSS_NV_LAST_FRAGMENT       BIT(0)
#define WCNSS_NV_CAN_RECEIVE_CALDATA BIT(15)

req->last = WCNSS_NV_LAST_FRAGMENT | WCNSS_NV_CAN_RECEIVE_CALDATA;
/* Wire value: 0x8001 — matches djb77 exactly */
```

### Patch 2 — Send `WCNSS_BUILD_VERSION_REQ` after version handshake

Add a fire-and-forget `WCNSS_BUILD_VERSION_REQ` transmission in `wcnss_async_probe()`
between `wcnss_request_version()` and `wcnss_download_nv()`. Also add a handler in
the callback for `WCNSS_BUILD_VERSION_RESP` (log only) and `WCNSS_UPLOAD_CAL_REQ`
(log for diagnostics — full implementation deferred).

---

---

## Part 5: SNOC Bus Clock — Third Missing Piece

### Symptom

Build #75 WCNSS-PHASE-21 output confirms the SMD transport works and the NV blob is delivered
with `0x8001` on the final fragment. However, cold boot completion still fails **exactly 30
seconds** after NV download — a hard firmware timeout.

### Root Cause: `clk_snoc_wcnss_a_clk` never enabled in mainline

In the djb77 stock driver, the WCNSS subsystem acquires **three clocks**, not one:

```
clock-names = "xo", "rf_clk", "measure", "wcnss_debug", "snoc_wcnss";
```

The critical one is `snoc_wcnss`. In the djb77 GCC clock driver (`clock-gcc-8952.c`):

```c
/* snoc_wcnss is a voter on the system NOC active-state bus */
static DEFINE_CLK_VOTER(snoc_wcnss_a_clk, &snoc_a_clk.c, LONG_MAX);
```

And in `wcnss_wlan.c`:
```c
penv->snoc_wcnss = devm_clk_get(&penv->pdev->dev, "snoc_wcnss");
/* ... */
clk_set_rate(penv->snoc_wcnss, penv->snoc_wcnss_clock_freq);  /* 200 MHz */
clk_prepare_enable(penv->snoc_wcnss);
```

The stock DTS (`stock_rev05.dts`) declares:
```dts
clock-names = "xo", "rf_clk", "measure", "wcnss_debug", "snoc_wcnss";
qcom,snoc-wcnss-clock-freq = <0xbebc200>;  /* 200,000,000 Hz = 200 MHz */
```

**Without this clock:** The PRONTO firmware loads from memory and begins its cold boot
initialization sequence (writing internal state, loading calibration data from DDR). This DDR
access is routed through the System NOC. If the SNOC is unclocked, the DDR access stalls
silently and the firmware cold boot loop hits its internal watchdog at ~30 seconds.

Mainline `qcom_wcnss.c` has **zero clock management** — not even `linux/clk.h` beyond the
initial `#include`. There is no `snoc_wcnss` clock acquired or enabled anywhere.

### Mainline mapping

The stock `snoc_wcnss_a_clk` is a voter on `snoc_a_clk`, which in the djb77 RPM framework
maps to `RPM_BUS_CLK_TYPE / SNOC_CLK_ID`. In mainline RPM clock bindings:

```
RPM_SMD_SNOC_CLK   = 4   (active)
RPM_SMD_SNOC_A_CLK = 5   (always-on proxy)
```

Both are exposed by the `rpmcc` node. The correct DT binding for the wcnss node is:

```dts
clocks = <&rpmcc RPM_SMD_SNOC_A_CLK>;
clock-names = "snoc";
```

Using `SNOC_A_CLK` (the always-on proxy) matches the stock driver's use of `snoc_wcnss_a_clk`
(which is itself a voter on `snoc_a_clk` — the active/always-on variant).

### The Fix (Build #76)

**A. `gta2swifi_pmos_manual.dts` — add SNOC clock to wcnss node**

```dts
&wcnss {
    clocks = <&rpmcc RPM_SMD_SNOC_A_CLK>;
    clock-names = "snoc";
    /* ... existing properties ... */
};
```

**B. `qcom_wcnss.c` — graft snoc_clk into remoteproc lifecycle**

1. Add `struct clk *snoc_clk;` to `struct qcom_wcnss`
2. In probe: `wcnss->snoc_clk = devm_clk_get_optional(&pdev->dev, "snoc");`
3. In start: `clk_prepare_enable(wcnss->snoc_clk)` before firmware release
4. In stop: `clk_disable_unprepare(wcnss->snoc_clk)`

Set rate to 200 MHz before enabling (matching stock).

---

## Part 6: Full WCNSS Clock Audit — djb77 Ground Truth

Systematic audit of every clock used by the WCNSS/PRONTO/IRIS subsystem in the djb77 stock
kernel, cross-referenced against mainline MSM8917 availability.

### 6.1 Complete Clock Inventory (djb77)

#### WCNSS Node Clocks (runtime wireless operation)

| Clock name (DT) | String in `clk_get` | Rate | Stock type | Purpose |
|---|---|---|---|---|
| `clk_xo_wlan_clk` | `"xo"` | 19.2 MHz | Branch voter on `xo_clk_src` | XO reference for IRIS config sequence |
| `clk_rf_clk2` | `"rf_clk"` | 19.2 MHz | RPM XO buffer | RF I/Q clock for WCN3620 transceiver |
| `clk_snoc_wcnss_a_clk` | `"snoc_wcnss"` | **200 MHz** | Voter on `snoc_a_clk` | SNOC bus — PRONTO→DDR path |
| `clk_wcnss_m_clk` | `"wcnss_debug"` | 0 Hz | DUMMY | Debug mux placeholder (not boot-critical) |
| `clk_gcc_debug_mux` | `"measure"` | variable | Debug mux | Freq measurement (not boot-critical) |

DT property: `qcom,snoc-wcnss-clock-freq = <0xbebc200>` → `200,000,000 Hz`

#### Pronto PIL Node Clocks (firmware loading only — proxy clocks)

| Clock name (DT) | String | Purpose |
|---|---|---|
| `clk_xo_pil_pronto_clk` | `"xo"` | XO hold during SCM/TZ firmware auth |
| `clk_gcc_crypto_clk` | `"scm_core_clk"` | Crypto engine clock for TZ auth |
| `clk_gcc_crypto_ahb_clk` | `"scm_iface_clk"` | Crypto AHB interface |
| `clk_gcc_crypto_axi_clk` | `"scm_bus_clk"` | Crypto AXI bus |
| `clk_crypto_clk_src` | `"scm_core_clk_src"` | Crypto source @ 80 MHz |

These are **proxy clocks** — held during PIL auth, released after firmware authenticated.
In mainline, `qcom_scm_pas_auth_and_reset()` drives TZ firmware loading; SCM handles its own
clock gating internally. These are **not required** in `qcom_wcnss.c`.

#### Internal Stock GCC Voters (clock-gcc-8952.c)

| Stock clock | Rate | Purpose | Mainline status |
|---|---|---|---|
| `snoc_wcnss_a_clk` | 200 MHz | Voter on `snoc_a_clk` — SNOC bus | **Gap** — fixed in Build #77 (added to msm8917_clks[]) |
| `bimc_wcnss_a_clk` | variable | Voter on `bimc_a_clk` — DDR controller | **Not a gap** — BIMC managed by ICC (`bimc_pcnoc_snoc_smmnoc_icc_clks`), always active |
| `xo_pil_pronto_clk` | 19.2 MHz | XO voter during PIL | Handled by SCM/remoteproc |
| `xo_wlan_clk` | 19.2 MHz | XO voter for WLAN | In iris subnode (already present) |

### 6.2 `wcnss_snoc_vote()` — How SNOC is actually gated

The stock driver does **not** enable SNOC once at probe. It exports `wcnss_snoc_vote()` which
is called by the PRIMA WLAN driver at runtime:

```c
/* called by prima wlan driver on enable: */
wcnss_snoc_vote(true);   /* clk_set_rate(200MHz) + clk_prepare_enable */

/* called on disable: */
wcnss_snoc_vote(false);  /* clk_disable_unprepare */
```

Our mainline implementation enables SNOC in `wcnss_start()` before `qcom_scm_pas_auth_and_reset`
and disables in `wcnss_stop()` — this matches the intent (SNOC held for full firmware lifetime).

### 6.3 BIMC — Why It Is Not a Gap

`bimc_wcnss_a_clk` in the stock driver is a voter on `bimc_a_clk` (the DDR memory controller
clock). In mainline MSM8917, BIMC is managed exclusively through the ICC framework —
`bimc_pcnoc_snoc_smmnoc_icc_clks[]` in `clk-smd-rpm.c` includes `clk_smd_rpm_bimc_clk`. The
entire system (CPU, display, modem) depends on BIMC being active; it is always on by the time
PRONTO loads. No explicit voter needed from `qcom_wcnss.c`.

### 6.4 Clocks Already Correct in Mainline DTS

| Clock | Location in our DTS | Status |
|---|---|---|
| `xo` (19.2 MHz XO for IRIS config) | `&wcnss > iris { clocks = <&rpmcc RPM_SMD_RF_CLK2> }` | ✅ Present |
| `rf_clk` (RF buffer) | Same iris subnode | ✅ Present |
| `snoc_wcnss` (200 MHz SNOC voter) | `&wcnss { clocks = <&rpmcc RPM_SMD_SNOC_A_CLK> }` | ✅ Added (Part 5) |

### 6.5 `measure` / `wcnss_debug` — Not Boot Critical

Both are used exclusively during SSR (Subsystem Restart) debug logging — they measure the
actual frequency of WCNSS clocks after a watchdog bite to log state. They are not in the boot
or start path. The `wcnss_m_clk` is a `DEFINE_CLK_DUMMY` (0 Hz) in the stock GCC driver.
Mainline has no equivalent debug mux exposed for WCNSS, but this is non-critical for bring-up.

### 6.6 Build #77 Fix Summary

Two files modified to complete the SNOC clock path:

**`linux-msm89x7/drivers/clk/qcom/clk-smd-rpm.c`**
```c
/* Added to msm8917_clks[] — was missing, causing devm_clk_get to return NULL */
[RPM_SMD_SNOC_CLK]   = &clk_smd_rpm_bus_1_snoc_clk,
[RPM_SMD_SNOC_A_CLK] = &clk_smd_rpm_bus_1_snoc_a_clk,
```

**`linux-msm89x7/drivers/remoteproc/qcom_wcnss.c`**
- `struct clk *snoc_clk` in struct
- `devm_clk_get_optional("snoc")` in probe, with NULL/acquired/error logging
- `clk_set_rate(200MHz)` + `clk_prepare_enable` in start, with ENABLED/NULL logging
- `clk_disable_unprepare` in stop

**`gta2swifi_pmos_manual.dts`**
```dts
&wcnss {
    clocks = <&rpmcc RPM_SMD_SNOC_A_CLK>;
    clock-names = "snoc";
};
```

---

## Build Tracking

| Build | Change | Result |
|-------|--------|--------|
| #74   | Withheld NV blobs (open-source fallback test) | Silent failure — firmware needs blob |
| #75   | `CAN_RECEIVE_CALDATA` (0x8001) + `BUILD_VERSION_REQ` | 30s timeout — transport confirmed working |
| #76   | SNOC clock added to DTS + wcnss.c — `RPM_SMD_SNOC_A_CLK` not in msm8917_clks[] | Clock NULL — bus still unclocked |
| #77   | Added `RPM_SMD_SNOC_CLK`/`_A_CLK` to `msm8917_clks[]` in `clk-smd-rpm.c` | SNOC ENABLED @ 200MHz — but 30s timeout persists (bus not the blocker) |
| #78   | Withheld NV blob entirely | `dog.c:1569` startup timeout — firmware REQUIRES blob, ROM fallback confirmed non-viable |
| #79   | **Skip 4-byte Samsung validity header** in `wcnss_ctrl.c` + NV blob restored | Pending |

---

## Part 7: The Samsung NV Blob 4-Byte Header (Root Cause — Build #79)

### The Behavioral Matrix (Established Builds #77–#78)
- **No blob** → `dog.c:1569` (startup timeout) — firmware waits indefinitely for calibration data
- **Full 29KB blob from offset 0** → `dog.c:1684` (task starvation) — NV received, validation fails internally, firmware spins

### Root Cause Identified
Comparison of `samsung-kernel-djb77/drivers/net/wireless/wcnss/wcnss_wlan.c` `wcnss_nvbin_dnld()` vs mainline `wcnss_download_nv()` reveals a critical 4-byte skip:

**djb77 (stock) — `wcnss_nvbin_dnld()` lines ~2419–2422:**
```c
/* First 4 bytes in nv blob is validity bitmap.
 * We cannot validate nv, so skip those 4 bytes.
 */
nv_blob_addr = nv->data + 4;
nv_blob_size = nv->size - 4;
```

**Mainline (before fix):**
```c
data = fw->data;   // starts at offset 0 — includes the 0xFFFFFFFF magic field
left = fw->size;
```

### Why This Causes dog.c:1684

The NV binary (`sHalNv` struct) is prefixed by a 4-byte Samsung-proprietary "validity/magic" field (`0xFFFFFFFF`). The Samsung WCN3620 firmware parser expects the NV payload to begin at byte 5 of the file. When mainline sends the full 29816 bytes starting at offset 0, the entire struct is shifted 4 bytes forward. Every TLV/field is at the wrong offset — the firmware's parser sees "garbage", fails calibration silently, and enters the idle-spin that triggers the watchdog.

### Fix Applied (`wcnss_ctrl.c` Build #79)
```c
/* The djb77 stock driver skips the first 4 bytes of the NV blob
 * (the 0xFFFFFFFF validity/magic field) before sending to firmware.
 * Without this skip the Samsung WCN3620 firmware rejects the payload
 * and watchdog-crashes at dog.c:1684 (task starvation).
 */
data += 4;
left -= 4;
```

This results in 29812 bytes sent across 10 fragments (9×3072 + 1×2164), matching the djb77 fragment count exactly.

---

## Files Modified

- `linux-msm89x7/drivers/soc/qcom/wcnss_ctrl.c` — Phase 21 patches (Build #75)
- `linux-msm89x7/drivers/remoteproc/qcom_wcnss.c` — SNOC clock lifecycle + diagnostics
- `linux-msm89x7/drivers/clk/qcom/clk-smd-rpm.c` — SNOC_CLK/SNOC_A_CLK added to msm8917_clks[]
- `gta2swifi_pmos_manual.dts` — SNOC clock DT binding

## Reference

- Stock driver: `samsung-kernel-djb77/drivers/net/wireless/wcnss/wcnss_wlan.c`
- Stock vreg: `samsung-kernel-djb77/drivers/net/wireless/wcnss/wcnss_vreg.c`
- Stock GCC clocks: `samsung-kernel-djb77/drivers/clk/msm/clock-gcc-8952.c`
- Stock DTS (MSM8917): `samsung-kernel-djb77/arch/arm/boot/dts/qcom/msm8917.dtsi`
- NV blob source: `djb77_port/WCNSS_qcom_wlan_nv.bin`

---

## Part 8: The Calibration Data Handshake (Build #80 — Path A)

### Background

After the 4-byte NV skip (Build #79), the firmware accepts the blob and responds with `WCNSS_DOWNLOAD_NV_RESP` (status = cold boot). However `CBC_COMPLETE_IND` never arrives — 30-second stall.

**Two competing theories:**

| | Path A (Build #80) | Path B (Build #81) |
|---|---|---|
| What `CAN_RECEIVE_CALDATA` means | "Host is ready to receive cal data FROM firmware" | "Host has cal data to SEND to firmware" |
| Why firmware stalls | No `WCNSS_DOWNLOAD_CAL_RESP` sent back to firmware after cal transfer | Firmware waits for second upload that never comes |
| Fix | Add `WCNSS_DOWNLOAD_CAL_REQ` handler, send `WCNSS_DOWNLOAD_CAL_RESP` | Drop 0x8000 bit — send only `0x0001` (LAST_FRAGMENT) |
| Test order | Second | **First (isolated, 1-variable test)** |

Path B is tested first to isolate the variable. If Path B fails, restore Path A code below.

---

### Path A Code — RESTORE IF PATH B FAILS

#### 1. New structs (add after `struct wcnss_download_nv_resp` in `wcnss_ctrl.c`)

```c
/**
 * struct wcnss_download_cal_req - calibration data fragment from firmware
 *
 * The Samsung WCN3620 firmware sends calibration data to the host after cold
 * boot, in fragments, before it will emit CBC_COMPLETE_IND.  Each fragment
 * carries this header followed by frag_size bytes of data.  Layout matches
 * djb77 cal_data_msg / cal_data_params exactly.
 *
 * @hdr:           common packet header
 * @total_size:    total size of all calibration data across all fragments
 * @frag_number:   zero-based fragment sequence number
 * @msg_flags:     bit 0 = last fragment (same bit as WCNSS_NV_LAST_FRAGMENT)
 * @frag_size:     byte count of the data payload in this fragment
 * @data:          fragment payload
 */
struct wcnss_download_cal_req {
struct wcnss_msg_hdr hdr;
u32 total_size;
u16 frag_number;
u16 msg_flags;
u32 frag_size;
u8 data[];
} __packed;

/**
 * struct wcnss_download_cal_resp - host acknowledgement to cal data transfer
 * @hdr:    common packet header
 * @status: 1 = success, 0 = failure
 */
struct wcnss_download_cal_resp {
struct wcnss_msg_hdr hdr;
u8 status;
} __packed;
```

#### 2. Handler in `wcnss_ctrl_smd_callback()` switch (add after `WCNSS_UPLOAD_CAL_REQ` case)

```c
case WCNSS_DOWNLOAD_CAL_REQ: {
g WCN3620 firmware sends calibration data to the host
V processing, in one or more fragments.  It waits
SS_DOWNLOAD_CAL_RESP before it will emit CBC_COMPLETE_IND.
dler the driver stalls for the full 30-second CBC
 every cold boot.
owledge each last-fragment with a success response.  The cal
now (proper persistent storage can be
warm boots).
st struct wcnss_download_cal_req *calreq = data;

t < sizeof(*calreq)) {
ss->dev, "WCNSS cal req too short (%d)\n", count);
ss->dev, "WCNSS cal frag %d flags 0x%x size %d total %d\n",
umber, calreq->msg_flags,
->total_size);

->msg_flags & WCNSS_NV_LAST_FRAGMENT) {
ss_download_cal_resp resp = {
SS_DOWNLOAD_CAL_RESP,
  = sizeof(resp),
fo(wcnss->dev,
SS-PHASE-21: cal data complete (%d bytes), sending ACK\n",
->total_size);
d(wcnss->channel, &resp, sizeof(resp));
 the NV fragment loop — restore `CAN_RECEIVE_CALDATA` on final fragment

```c
V_FRAGMENT_SIZE) {
T) AND bit 15 (CAN_RECEIVE_CALDATA).
als firmware to send cal data back.
->last = WCNSS_NV_LAST_FRAGMENT | WCNSS_NV_CAN_RECEIVE_CALDATA;
->hdr.len = sizeof(*req) + left;
ce: `cal_data_params` struct layout

```c
struct cal_data_params {
unsigned int total_size;   // 4 bytes
unsigned short frag_number; // 2 bytes
unsigned short msg_flags;  // 2 bytes — bit 0 = LAST_FRAGMENT
unsigned int frag_size;    // 4 bytes
// frag_size bytes of data follow
};

struct cal_data_msg {
struct smd_msg_hdr hdr;        // msg_type (4) + msg_len (4) = 8 bytes
struct cal_data_params cal_params;
};
```

Message type values (both djb77 and mainline, base = 0x01000000):
- `WCNSS_DOWNLOAD_CAL_REQ`  = 0x01000006
- `WCNSS_DOWNLOAD_CAL_RESP` = 0x01000007

---

## Part 9: CBC Deadlock Analysis & Build #84 Architecture (moved from wcnss_ctrl.c)

### The Architectural Deadlock (root cause identified Build #83)

**Problem**: mainline blocked `of_platform_populate` on `CBC_COMPLETE_IND`.
The Samsung WCN3620 firmware requires `wcn36xx` to open its `WLAN_CTRL` rpmsg channel before it will complete internal RF calibration and emit `CBC_COMPLETE_IND`. Keeping `of_platform_populate` after the CBC wait creates an unsolvable deadlock: firmware waits for wcn36xx, but wcn36xx can't probe until CBC, which never fires.

**djb77 comparison**: The stock driver has no blocking CBC wait at all. CBC_COMPLETE_IND is merely logged. `wcn36xx` probes in parallel with NV upload, opens WLAN_CTRL during firmware boot.

**Build #84 Fix**: `of_platform_populate` moved to BEFORE `wait_for_completion_timeout(&wcnss->cbc)`. `wcn36xx` now probes and opens `WLAN_CTRL` in parallel with firmware calibration.

**Build #84 Result (Scenario C — Silent failure)**: Providing an open WLAN_CTRL channel did NOT unblock calibration. Firmware still sent zero messages on WCNSS_CTRL for 30 seconds. Deadlock theory disproved. The firmware is gated on something else entirely.

### Build #85 Root Cause: Missing VBATT_LEVEL_IND & Wrong Cal Handler

**Root Cause Analysis**:

1. **WCNSS_VBAT_LEVEL_IND (0x01000008) missing** — RF power calibration physically requires a baseline voltage reading to set PA bias curves. djb77's `wcnss_setup_vbat_monitoring()` + QPNP ADC sends this immediately after NV_RESP. Mainline has no QPNP ADC, so the message was never sent. The firmware waits indefinitely.

2. **Cal handler on wrong message type** — The full fragment handler was on `WCNSS_DOWNLOAD_CAL_REQ` (0x01000006) which is a HOST→FIRMWARE warm-boot message. The cold-boot cal upload from firmware→host is `WCNSS_UPLOAD_CAL_REQ` (0x01000004). djb77 ref: `case WCNSS_CALDATA_UPLD_REQ: extract_cal_data(len)`.

3. **WCNSS_USR_HAS_CAL_DATA (0x00000002) was NOT a valid fix** — this is a userspace→kernel char device protocol message (namespace 0x00000000), not a firmware SMD message (namespace 0x01000000).

### VBATT Message Structure (djb77 vbatt_message, 16 bytes)

```c
struct wcnss_vbatt_ind {
    struct wcnss_msg_hdr hdr;  // type=0x01000008, len=16
    u32 curr_volt;             // 3700000 µV (WCNSS_VBATT_HIGH, "safe charged")
    u32 threshold;             // 3500000 µV (WCNSS_VBATT_THRESHOLD)
} __packed;
```

djb77 values: `WCNSS_VBATT_HIGH=3700000`, `WCNSS_VBATT_THRESHOLD=3500000`, `WCNSS_VBATT_LOW=3300000`.

### Cal Upload Protocol (cold boot, firmware→host)

Firmware sends `WCNSS_UPLOAD_CAL_REQ` (0x01000004) fragments:
```c
struct wcnss_download_cal_req {  // reused for UPLOAD direction
    struct wcnss_msg_hdr hdr;
    u32 total_size;
    u16 frag_number;
    u16 msg_flags;  // bit 0 = LAST_FRAGMENT
    u32 frag_size;
    u8 data[];
} __packed;
```

Host responds with `WCNSS_UPLOAD_CAL_RESP` (0x01000005) after last fragment:
```c
struct wcnss_download_cal_resp {  // reused
    struct wcnss_msg_hdr hdr;
    u8 status;  // 1 = WCNSS_RESP_SUCCESS
} __packed;
```
djb77 ref: `wcnss_send_cal_rsp(WCNSS_RESP_SUCCESS)` — just header + 1 byte, no seq/frag mirroring.

After host ACKs last cal fragment → firmware emits `CBC_COMPLETE_IND` (0x0100000c).

---

## Part 10: Root Cause — Iris Lifetime Bug in qcom_wcnss.c

### The Bug

`wcnss_start()` in mainline `qcom_wcnss.c` uses this goto-label pattern:

```c
ret = 0;

disable_iris:           // <-- success path falls here!
    qcom_iris_disable(iris);      // kills XO clock + all 4 regulators
disable_regulators:
    regulator_bulk_disable(...);
disable_pds:
    pm_runtime_put(...);
```

**On success**, `ret = 0` is set and execution **falls through** to `disable_iris`.
This kills the Iris RF chip immediately after Pronto's "ready" IRQ fires (~27.97s in log).

### The Timeline of Death

```
[26.09]  SNOC clock acquired
[27.41]  SNOC clock ENABLED @ 200MHz
[27.97]  "remote processor now up" → ready IRQ → qcom_iris_disable() called
         ↑ XO clock DEAD, Iris regulators DEAD
[28.44]  WCNSS Version 1.5 1.2
[28.75]  NV_RESP (cold boot)
[28.78]  VBATT injection
[28.78+] Firmware starts RF calibration — but Iris XO clock is OFF
[59.35]  30s timeout
[90.47]  dog.c:1684 watchdog starvation
```

### Why It Worked on Other Devices

On MSM8916/standard Qualcomm firmware: Pronto independently votes for `RF_CLK2` via RPM
hardware, so the RPM refuses to disable it even if Linux calls `clk_disable_unprepare`.
Samsung MSM8917 firmware relies on the host to hold the clock, no internal RPM vote.

### The Fix (Build #86)

In `wcnss_start()`, replace `ret = 0; disable_iris:` with:
```c
// Success: iris/regs/PDs stay live — wcnss_stop() tears down
mutex_unlock(&wcnss->iris_lock);
return 0;
```

In `wcnss_stop()`, add the paired teardown:
```c
qcom_iris_disable(wcnss->iris);
regulator_bulk_disable(...);
pm_runtime_put all PDs;
```

---

## Part 11: djb77 Hardware Init Alignment (Build #87)

### Background

After exhaustive software protocol alignment (Parts 1–10), the WCN3620 firmware still never
sends CALDATA_UPLD_REQ.  The user identified the same pattern seen in touch and display:
Samsung firmware is built against djb77's exact hardware init sequence, not mainline's generic
sequence.  Deviations at the hardware level cause silent failure.

### Key Finding: Double Iris Reset

Comparing `wcnss_vreg.c:configure_iris_xo()` (djb77) vs `qcom_wcnss.c:wcnss_configure_iris()`
(mainline) reveals the critical structural difference:

**djb77 sequence (Pronto V3, 19.2MHz)**:
1. Write 0 to PMU; set GC_BUS_MUX_SEL_TOP | IRIS_XO_EN
2. Raw read `iris_id_reg` (mmio+0x1134) — hardware present check
3. **FIRST iris reset** (line 348)
4. Write chip ID request; IRIS_XO_READ SSBI transaction; read chip ID
5. Clear XO_MODE bits, set 19.2MHz; write to PMU
6. **SECOND iris reset** (line 413 — `xo_configure:` label)  ← **MAINLINE MISSED THIS**
7. IRIS_XO_CFG, wait for completion, clear

**Mainline sequence (before Build #87)**:
1. Write 0 to PMU; set GC_BUS_MUX_SEL_TOP | IRIS_XO_EN
2. Set XO mode bits (**wrong order: before first reset!**)
3. **FIRST iris reset** (only one)
4. IRIS_XO_CFG, wait, clear

Two gaps: (a) XO mode written before reset, (b) second reset missing entirely.

### Fix Applied

`wcnss_configure_iris()` restructured to match djb77:
- XO mode written AFTER first reset (corrected order)
- IRIS_XO_READ chip ID diagnostic added after first reset
- **Second iris reset added** after XO mode write, before IRIS_XO_CFG

### Alignment Strategy Note

Samsung WCNSS, GT917S touch, and S6D7AA0 display all have Samsung-specific hardware init
sequences that deviate from mainline Qualcomm defaults.  When debugging Samsung hardware, the
djb77 kernel (samsung-kernel-djb77/) is the authoritative reference.  If mainline fails
silently (no error, just no response), compare the hardware init sequence step-by-step against
djb77 before diving into software protocol debugging.

---

## Part 12: BB_CLK1 Root Cause — Build #88

### Why Build #87 Still Failed

Build #87 returned chip ID `0x0400` (not the expected `0x5111` for WCN3620).  Analysis shows
`0x0400` = WCN3660B in djb77's table — but the SM-T380 physically contains WCN3620.  This
means the SSBI transaction never actually executed.

**Why 0x0400?**  
In Build #87 the iris_id write was:
```c
iris_id = (iris_id & 0xffff0000) | WCNSS_IRIS_ID_REQ;  // BUG: preserves upper 16 bits
```
If upper 16 bits were 0x0400 (residual hardware state), the write does nothing meaningful to
the high half.  The SSBI read-back still returns 0x04000004 → `chip_id = 0x0400`.  The SSBI
bus never moved because it lacked a reference clock.

### The Missing XO Clock (clk_xo_wlan_clk = RPM_SMD_BB_CLK1)

djb77's `configure_iris_xo()` calls `clk_prepare_enable(clk)` where `clk = clk_get(dev, "xo")`
**before** any PMU register writes, and `clk_disable_unprepare(clk)` **after** the configure
sequence.  This `"xo"` clock is `clk_xo_wlan_clk` — a branch voter on the 19.2 MHz TCXO
(`DEFINE_CLK_BRANCH_VOTER(xo_wlan_clk, &xo_clk_src.c)` in `clock-gcc-8952.c`).

This clock provides the **SSBI bus reference clock** between Pronto and the Iris chip.  Without
it active, all SSBI transactions silently fail — the hardware bus has no timing reference.

**Mainline equivalent**: `RPM_SMD_BB_CLK1` (the 19.2 MHz XO buffer for subsystems).  Confirmed
by `msm8917.dtsi` line 2095: the ADSP remoteproc uses `<&rpmcc RPM_SMD_BB_CLK1>` with
`clock-names = "xo"`.

**Critical distinction**: BB_CLK1 ≠ RF_CLK2.
- `RPM_SMD_BB_CLK1` = TCXO XO buffer → SSBI bus timing reference (transient, during PMU init)
- `RPM_SMD_RF_CLK2` = 19.2 MHz RF reference to Iris WCN3620 (permanent, via qcom_iris_enable)

The iris subnode's `xo` clock (RF_CLK2) is NOT the SSBI bus clock — it's the RF carrier ref.
A completely separate BB_CLK1 clock is required for SSBI to function during configure_iris.

### Build #88 Implementation

**DTS** (`msm8917-samsung-gta2swifi.dts`, `&wcnss` node):
```dts
clocks = <&rpmcc RPM_SMD_SNOC_A_CLK>, <&rpmcc RPM_SMD_BB_CLK1>;
clock-names = "snoc", "xo";
```

**`qcom_wcnss.c`**:
- Struct: `struct clk *xo_clk` added
- Probe: `devm_clk_get_optional(&pdev->dev, "xo")` 
- `wcnss_start()`: `clk_prepare_enable(xo_clk)` → `wcnss_configure_iris()` → `clk_disable_unprepare(xo_clk)`
- `wcnss_configure_iris()`: iris_id write fixed to `(iris_id & 0x0000ffff) | WCNSS_IRIS_ID_REQ`

### Expected Outcomes

| dmesg signal | Meaning |
|---|---|
| `WCNSS-IRIS: chip ID 0x5111 (WCN3620 19.2MHz confirmed)` | **SSBI now works** → proceed to CBC |
| `chip ID 0x0400` again | BB_CLK1 has no effect — different SSBI root cause |
| `0xbaadbaad` | Iris hardware physically not responding (power/GPIO issue) |
| `CBC_COMPLETE_IND received` | Full cold boot success — WiFi should work |
| 30s silence + dog.c:1684 (chip ID 0x5111) | Iris configured but firmware stalled elsewhere |
