// SPDX-License-Identifier: GPL-3.0-or-later
//
// Legacy performance tuning (docs/legacy-build.md, docs/performance.md):
// Older LG webOS TVs (webOS 3.x–4.x, ARMv7, Mali-G51/G71 GPUs) have tight memory budgets
// (~256–512 MB free RAM), slower CPUs (dual-core 1.0–1.2 GHz) and limited GPU fill-rate.
// These constants reduce thread counts, heap size and frame-rate pressure for the legacy package.
//
// The main package (aarch64, webOS 5.3.1+) is unaffected; it uses its own defaults in main.cpp
// and the theme. Including this header in main-package code is harmless — the #else branch
// defines the same names with the main-package values so a single call site compiles in both.
#pragma once

#ifdef CSWEB_LEGACY

// Fewer worker threads: old TVs have 2–4 slow cores; 4 threads just thrash the scheduler.
// 2 threads keeps the UI responsive while background work (HTTP, plugin I/O) still overlaps.
inline constexpr int kLegacyWorkerThreads = 2;

// ART heap: the main package uses 256 MB, but a 32-bit process has ~3 GB of address space and
// old TVs have much less free RAM. 128 MB keeps the runtime inside budget for most plugins
// (the performance docs show peak RSS of ~111 MB for a single plugin operation on aarch64;
// armv7 is typically lower because of smaller pointer sizes and fewer concurrent allocations).
// If ART cannot reserve this, lower further to 96 MB.
inline constexpr int kLegacyHeapMb = 128;

// Cap the render loop at 30 fps on legacy. Old Mali GPUs cannot fill 1080p at 60 fps with
// translucent glass surfaces, and the TV's own compositor runs at 30 fps for most apps anyway.
// This halves the GPU load and leaves thermal headroom for the decoder.
// 0 means uncapped (the main-package default, vsync-driven).
inline constexpr float kLegacyMaxFrameTimeSec = 1.0f / 30.0f;

// Reduce the number of concurrent plugin loads. The main package loads 3 plugins in parallel;
// on a 32-bit TV with limited RAM that risks OOM during class initialization.
inline constexpr int kLegacyMaxParallelLoads = 1;

// Limit the plugin data blob size (SharedPreferences snapshot to DB8). Main uses 2 MiB;
// legacy caps at 1 MiB to stay within the 32-bit process's writable memory budget.
inline constexpr int kLegacyPluginDataLimitBytes = 1 * 1024 * 1024;

// Reduce HTTP connection pool. Old firmware's TCP stack and limited RAM benefit from fewer
// concurrent connections to each host.
inline constexpr int kLegacyHttpMaxConnsPerHost = 2;

#else

// Main package defaults (aarch64, webOS 5.3.1+). These match the values already used
// throughout the code; they are gathered here for comparison with the legacy values above
// and so that code can reference them without #ifdef everywhere.
inline constexpr int kLegacyWorkerThreads = 4;
inline constexpr int kLegacyHeapMb = 256;
inline constexpr float kLegacyMaxFrameTimeSec = 0.0f;  // uncapped (vsync)
inline constexpr int kLegacyMaxParallelLoads = 3;
inline constexpr int kLegacyPluginDataLimitBytes = 2 * 1024 * 1024;
inline constexpr int kLegacyHttpMaxConnsPerHost = 4;

#endif
