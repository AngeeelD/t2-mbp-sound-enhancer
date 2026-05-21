# T2 16-inch MacBook Pro — EasyEffects Preset

> **💡 Recommended alternative**: For an even better, near-native audio experience, check out the [T2 Apple Audio DSP](https://github.com/lemmyg/t2-apple-audio-dsp) project — it uses PipeWire-native impulse response convolution with separate tweeter/woofer processing for the 16-inch MacBook Pro. If that project doesn't work for your setup, this EasyEffects preset is a solid fallback.

A carefully tuned [EasyEffects](https://github.com/wwmm/easyeffects) output preset for the **MacBook Pro 16-inch (2019, i9 — MacBookPro16,1)** running Linux via [t2linux](https://t2linux.org/).

This preset was developed through **7 rounds of ear-testing** plus **REW measurement analysis** against a macOS M1 Max reference. It serves as a fallback option if the native PipeWire DSP approach isn't available or compatible with your system.

## Quick Start

```bash
git clone https://github.com/angeeeld/t2-mbp-sound-enhancer
cd t2-mbp-sound-enhancer
./install.sh
```

Then open EasyEffects → Pipewire tab → verify autoloading is configured.

---

## Table of Contents

- [What This Preset Does](#what-this-preset-does)
- [DSP Processing Chain](#dsp-processing-chain)
- [Requirements](#requirements)
- [Installation](#installation)
- [Stereo Channel Fix](#stereo-channel-fix)
- [Manual Setup (Without EasyEffects)](#manual-setup-without-easyeffects)
- [How This Preset Was Developed](#how-this-preset-was-developed)
- [Tuning & Troubleshooting](#tuning--troubleshooting)
- [Known Limitations](#known-limitations)
- [License](#license)

---

## What This Preset Does

The 16-inch MacBook Pro has a **6-speaker system** (4 force-cancelling woofers + 2 tweeters) with a 6-channel ALSA interface. Apple's macOS DSP corrects and enhances these speakers — without it, the raw response is uneven, scooped in the midrange, and lacks clarity.

This preset applies a multi-stage DSP correction chain:

| Problem | Our Solution |
|---------|-------------|
| Sub-bass rumble below 50 Hz | **High-pass filter** at 50 Hz |
| Uneven bass/midrange balance | **Multiband compressor** with 5 active bands |
| Narrow stereo image | **Stereo tools** with base width 0.9 |
| Harsh transients | **Soft-knee limiter** at -0.5 dB threshold |
| Non-flat frequency response | **30-band parametric EQ** tuned from measurements |

### Key EQ Changes (vs. raw speakers)

| Frequency Region | Correction | What It Improves |
|-----------------|-----------|------------------|
| 65–82 Hz | +1.0 to +2.5 dB | Bass body and fullness |
| 460–571 Hz | -2.0 to -1.5 dB | Reduces boxiness |
| 708–1091 Hz | -1.0 to -1.5 dB | Reduces low-mid mud |
| 1354 Hz | +1.5 dB | Restores warmth |
| 1680–2085 Hz | +1.0 to +0.5 dB | Vocal presence |
| 2587–6136 Hz | Near-flat (scoop reduced 80% from original) | Clarity, instrument separation |
| 7615–14552 Hz | +1.0 to +3.0 dB | Air and shimmer |

### Stereo Width

The stereo base was tuned to **0.9** — the sweet spot between the original 0.3 (too narrow, mono-like) and 1.0 (no additional improvement). This dramatically improves room distribution and perceived soundstage.

---

## DSP Processing Chain

```
High-pass Filter (50 Hz, 6 dB/oct)
    ↓
Multiband Compressor (5 bands, modern mode)
    ↓
Stereo Tools (LR → LR, stereo base 0.9)
    ↓
Limiter (Herm Thin mode, threshold -0.5 dB, lookahead 4 ms)
    ↓
30-band Parametric Equalizer (LSP)
```

### Multiband Compressor Bands

| Band | Range | Ratio | Purpose |
|------|-------|-------|---------|
| 0 | 0–250 Hz | 4:1 | Control sub-bass excursion |
| 1 | 250–1250 Hz | 3:1 | Bass/mid-bass control |
| 2 | 1.25–3 kHz | 9.5:1 | Lower midrange compression |
| 3 | 3–5 kHz | 6:1 | Upper midrange compression |
| 4 | 5–8 kHz | 5:1 | Presence control with +8 dB makeup |

> **Note**: Bands 5–7 (8–20 kHz) are **disabled**. Excessive high-frequency compression created unnatural transients during testing.

---

## Requirements

- **EasyEffects** ≥ 7.x
- **LSP Plugins** (LV2) — for parametric EQ, compressor, limiter
- **CALF Studio Gear** (LV2) — for stereo tools, filter
- **PipeWire** audio server
- **t2linux** kernel/drivers installed and Apple T2 audio device recognized

### Supported Distros

The installer handles dependencies for:

| Distro | Package Manager |
|--------|----------------|
| Arch Linux | `pacman` |
| Fedora / RHEL | `dnf` |
| Debian / Ubuntu | `apt` |

---

## Installation

### Automatic (Recommended)

```bash
git clone https://github.com/angeeeld/t2-mbp-sound-enhancer
cd t2-mbp-sound-enhancer
./install.sh
```

The installer will:
1. Detect your Linux distribution
2. Install EasyEffects, LSP plugins, and CALF plugins
3. Copy the preset to EasyEffects' output directory
4. Configure autoloading so the preset loads automatically

### Installer Flags

| Flag | Effect |
|------|--------|
| `--no-deps` | Skip dependency installation (use if already installed) |
| `--no-autoload` | Skip autoloading configuration (set up manually) |

### Verification

After installation:

1. Open **EasyEffects**
2. Go to the **Pipewire** tab → **Presets Autoloading**
3. Verify an entry exists with `t2-16inch` as the preset name
4. Enable **Launch Service at System Startup** in Preferences

### Manual Copy

If the installer doesn't work for your setup, copy the preset manually:

```bash
mkdir -p ~/.config/easyeffects/output
cp t2-16inch.json ~/.config/easyeffects/output/
```

Then open EasyEffects, select `t2-16inch` from the Output preset dropdown, and configure autoloading in the Pipewire tab.

---

## Stereo Channel Fix

The 16-inch MacBook Pro exposes a 6-channel ALSA device (FL, SL, RL, FR, SR, RR) but **only channels 0 (FL) and 3 (FR) are physically wired** to the correct left/right speakers. Without this fix, PipeWire may route right-channel audio to a left-side driver, causing stereo imbalance and muffled sound.

Run the fix script to create a remapped **2-channel stereo sink** that uses only the correct physical channels:

```bash
./fix-t2-stereo.sh
```

This creates a virtual `t2-remapped` sink. In EasyEffects, select `t2-remapped` as your output device instead of the raw Apple Audio Device.

### Channel Configuration

The script supports alternative channel mappings for experimentation:

```bash
./fix-t2-stereo.sh               # 2-channel stereo (default, tested — THE fix)
./fix-t2-stereo.sh --channels 4   # 4-channel quad (experimental, untested)
./fix-t2-stereo.sh --channels 6   # 6-channel passthrough (raw ALSA — no fix, untested)
```

> ⚠️ **Important**: Only `--channels 2` is the actual stereo routing fix. The 4- and 6-channel modes are raw passthroughs of the ALSA device without remapping — they will **not** correct the channel routing. They are provided for users who want to experiment with multi-channel output, but have **not been tested** on this hardware and will likely produce incorrect stereo imaging.

> **What about the other 4 speakers?** The 6-speaker system in the 16-inch MBP uses force-cancelling woofers arranged in pairs. Under macOS, Apple's DSP handles the crossover and time-alignment for all 6 drivers. Under Linux, those drivers are still physically active but may not be correctly time-aligned or crossed over. The 2-channel fix routes a clean stereo signal to the primary left/right woofers, which produces the best tested result.

### How It Works

The script writes a persistent PipeWire-Pulse configuration (`~/.config/pipewire/pipewire-pulse.conf.d/51-t2-remap.conf`) that creates a `module-remap-sink`. This configuration survives reboots.

---

## Manual Setup (Without EasyEffects)

If you prefer to avoid EasyEffects entirely, you can achieve similar processing through **PipeWire filter-chain** or **PulseAudio LADSPA/LV2 wrappers**. However, EasyEffects provides the most straightforward interface and is recommended.

### Minimal Setup Steps

1. **Install EasyEffects** (even if you don't use the GUI, the processing engine is needed):
   ```bash
   # Arch
   sudo pacman -S easyeffects lsp-plugins calf

   # Fedora
   sudo dnf install easyeffects lsp-plugins calf

   # Debian/Ubuntu
   sudo apt install easyeffects lsp-plugins-lv2 calf-plugins
   ```

2. **Copy the preset**:
   ```bash
   mkdir -p ~/.config/easyeffects/output
   cp t2-16inch.json ~/.config/easyeffects/output/
   ```

3. **Enable the service**:
   ```bash
   systemctl --user enable --now easyeffects
   ```

4. **Configure autoloading** (via EasyEffects GUI or manually edit `~/.config/easyeffects/autoloading/output.json`)

---

## How This Preset Was Developed

### Phase 1: Quick Wins (Ear-Testing — 7 rounds)

Starting from the original `mbp.json` preset (designed for the 15-inch MacBookPro15,1 — from [angelobdev/t2-easyeffects-preset](https://github.com/angelobdev/t2-easyeffects-preset)), we ran iterative ear-testing rounds:

| Round | Variants Tested | Winner | Key Insight |
|-------|----------------|--------|-------------|
| R1 | v2 variants (bass, air, scoop) | v2-extreme | Less bass, more air, shallower scoop |
| R2 | v3 variants (boxiness, presence) | v3 | Bass enhancer removed, limiter relaxed |
| R3 | v4 multiband variants | v4-stereo-70 (+2) | Stereo widening works |
| R4 | v5 clean-multiband variants | none (all negative) | Clean-mb + stereo = harshness |
| R5 | v6 stereo width (0.5, 0.9) | v6-stereo-90 (+3) | 0.9 is the sweet spot |
| R6 | v7 full stereo (1.0) | no difference | Ceiling at 0.9 |

### Phase 2: Systematic Measurement (REW + M1 Max reference)

To break through the ear-testing ceiling, we used **Room EQ Wizard (REW)** to measure:

1. **T2 raw frequency response** (no processing)
2. **T2 with v6-stereo-90** (current best at the time)
3. **M1 Max MacBook Pro** running macOS (reference target)

Analysis revealed that macOS **boosts 2–4 kHz** (presence/clarity) while our ear-tuned preset was **cutting** those frequencies (the "mid-scoop"). This was the single biggest discrepancy.

| Round | Approach | Winner | Key Insight |
|-------|----------|--------|-------------|
| R8 | REW-driven EQ (50% correction) | v8-measurement (+2-3 over v6) | Reduced mid-scoop → dramatic improvement |
| R9 | Deep 1/6 octave analysis + multiband changes | rejected (-2) | Original multiband settings are essential for 16-inch speakers |
| R10 | Single minimal change (800 Hz cut on v8) | v10-final | Final refinement, imperceptible vs v8 |

### Key Lessons

1. **Mid-scoop is wrong for 16-inch speakers** — the 6-speaker system needs flat upper-mids, not scooped
2. **Multiband compression is essential** — the original ratios protect driver coherence. Gentler settings break the sound.
3. **Stereo base 0.9** is the optimal width for these speakers
4. **Measure, don't guess** — REW found the mid-scoop issue that 7 rounds of ear-testing missed

### Measurement Data

REW measurement files (`.mdat`) and exported text curves from the T2 and M1 Max measurements are available in the repository for independent analysis. See `measurements/` directory.

---

## Tuning & Troubleshooting

### If the Sound Needs Adjustment

Open EasyEffects → Equalizer and tune these bands:

| What You Hear | Which Band | How to Adjust |
|--------------|-----------|---------------|
| Too much / too little bass | Band 5 (66 Hz) or Band 6 (82 Hz) | ±1–2 dB |
| Boxy or muddy sound | Band 14 (460 Hz) or Band 15 (571 Hz) | Lower by 1–2 dB |
| Vocals too harsh or distant | Bands 20–24 (1.7–4 kHz) | Adjust in small steps (±1 dB) |
| Highs too dull or too bright | Bands 27–30 (7.6–14.5 kHz) | ±1 dB |
| Stereo too wide or too narrow | Stereo Tools → Stereo Base | Adjust 0.5–1.0 |

### Left-Right Balance

T2 MacBooks may have hardware channel imbalance. After applying the channel fix (`fix-t2-stereo.sh`), verify balance:

1. Play center-panned content (vocals or mono test tones)
2. Open EasyEffects → Stereo Tools → Balance In
3. Adjust slightly if the image leans left or right

### Volume Considerations

The T2 hardware defaults to 30% volume for safety. The channel fix script sets it to 60% (safe maximum before driver distortion). This gives a clean range of 0–100% system volume without clipping.

---

## Known Limitations

- **Not tested on 15-inch MacBook Pros** (MacBookPro15,1). The preset was tuned specifically for the 16-inch 6-speaker system.
- **Channel fix** only tested in 2-channel mode. 4- and 6-channel modes are experimental.
- **Volume-dependent EQ** (loudness compensation) is not implemented. macOS dynamically adjusts bass/treble based on volume — this preset is static.
- **Room acoustics** affect what you hear. The REW measurements were taken in a specific room. Your room may need subtle EQ adjustments.
- **PipeWire version** may affect stereo tools behavior. Tested on PipeWire ≥ 1.0.
- **Built-in microphone** may not work correctly if PipeWire is configured to route all audio through the remapped sink. Use `pavucontrol` to set the mic input device independently.

---

## License

This project is licensed under the [GNU General Public License v3.0](LICENSE.md).

---

## Credits

Developed through extensive ear-testing and REW measurement analysis on a MacBookPro16,1 running Arch Linux with t2linux kernel patches. The REW measurement reference was captured on an M1 Max MacBook Pro running macOS.

The original `mbp.json` preset that served as the starting point for this project came from [angelobdev/t2-easyeffects-preset](https://github.com/angelobdev/t2-easyeffects-preset) — a community-curated preset for T2 MacBook Pro 15-inch. This project adapts and significantly re-tunes that work specifically for the 16-inch 6-speaker system.
