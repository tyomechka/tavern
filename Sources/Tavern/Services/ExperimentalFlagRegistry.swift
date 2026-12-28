import Foundation

struct ExperimentalFlagSpec: Identifiable, Hashable {
    enum Risk: String {
        case safe = "Safe"
        case experimental = "Experimental"
        case caution = "Caution"
    }

    enum ValueKind: Hashable {
        case boolSwitch(onValue: String, offValue: String)
        case choices([String])
        case text(placeholder: String)
    }

    let id: String // env var name
    let label: String
    let category: String
    let risk: Risk
    let description: String
    let kind: ValueKind
}

enum ExperimentalFlagRegistry {
    static let all: [ExperimentalFlagSpec] = [
        // Shader & Compiler
        ExperimentalFlagSpec(id: "LARP_MACOS_NATIVE_F16", label: "Native Metal FP16 Lowering", category: "Shader & Compiler", risk: .experimental, description: "Enables native 16-bit float lowering (`color` or `1`). May alter precision or visuals on some shaders.", kind: .choices(["0", "color", "1"])),
        ExperimentalFlagSpec(id: "LARP_HALVES_LOCAL_FOR", label: "Wave32 Local Halves Scope", category: "Shader & Compiler", risk: .experimental, description: "Controls which Wave64 shaders lower to local Wave32 (`0`, `known`, or `1` for all).", kind: .choices(["0", "known", "1"])),
        ExperimentalFlagSpec(id: "LARP_CHARGRAPH_FUSE", label: "Character Graph Fusion", category: "Shader & Compiler", risk: .caution, description: "Experimental shader fusion. Known to cause pre-world-load startup hangs on some setups — keep 0 unless testing.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_LDS_WAITS", label: "LDS Barrier Elision", category: "Shader & Compiler", risk: .safe, description: "Removes redundant split-wave LDS barriers between commutative atomics.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_GUARDED_SELECTS", label: "Guarded Select Elimination", category: "Shader & Compiler", risk: .safe, description: "Simplifies redundant guarded selects in translated DXIL bitcode.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_RAY_BIN_OPT", label: "Wave32 Ray-Bin Pass 30", category: "Shader & Compiler", risk: .safe, description: "Optimizes ray-binning waterfall loops with Wave32 waveMatch.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_MACOS_AGX_FAST_VALU", label: "Apple AGX Fast VALU", category: "Shader & Compiler", risk: .safe, description: "Apple GPU Family 7–10 DAZ/FTZ float lowering.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_MACOS_DEAD_BARRIERS", label: "Dead LDS Exchange Barriers", category: "Shader & Compiler", risk: .safe, description: "Drops dead split-wave LDS exchange barriers via dedicated slot arrays.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_INLINE_COMPUTE_V2", label: "Inline Compute Root Binding v2", category: "Shader & Compiler", risk: .safe, description: "Fast inline compute descriptor root binding.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_INLINE_GRAPHICS_BIND", label: "Inline Graphics Root Binding", category: "Shader & Compiler", risk: .safe, description: "Fast inline graphics descriptor root binding.", kind: .boolSwitch(onValue: "1", offValue: "0")),

        // Ray Tracing & Reflections
        ExperimentalFlagSpec(id: "LARP_MACOS_TLAS_REFIT", label: "TLAS In-Place Refit Interval", category: "Ray Tracing", risk: .caution, description: "Refits TLAS in-place (`0` = full rebuild every frame). Setting >0 causes overhead/bridge water reflection flicker on camera pan.", kind: .choices(["0", "4", "8", "16"])),
        ExperimentalFlagSpec(id: "LARP_TEMPO_REFLECT_RAYS", label: "Tempo Glass & Grazing RT Rays", category: "Ray Tracing", risk: .experimental, description: "Lifts 0.2 glass ray ceiling to trace 1 ray per 4 pixels on glass/grazing surfaces (heavier GPU cost).", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_RT_SCOPED_BARRIERS", label: "RT Scoped Barriers", category: "Ray Tracing", risk: .safe, description: "Tightens ray-tracing UAV barrier scopes on Metal.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_MACOS_RT_REUSE", label: "RT Scratch & BLAS Reuse", category: "Ray Tracing", risk: .safe, description: "Reuses RT build scratch buffers across frames.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_MACOS_RT_SPECIALIZE", label: "RT Pipeline Specialization", category: "Ray Tracing", risk: .safe, description: "Specializes ray-tracing pipelines for Apple Silicon.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_RT_FAST_TRACE", label: "RT Fast Trace", category: "Ray Tracing", risk: .experimental, description: "Experimental faster BVH traversal flag (may affect edge hit precision).", kind: .boolSwitch(onValue: "1", offValue: "0")),

        // GPU Queue, Memory & Streaming
        ExperimentalFlagSpec(id: "LARP_SWAPCHAIN_BUFFERS", label: "Swapchain Buffer Count", category: "GPU & Memory", risk: .experimental, description: "Number of D3D12 backbuffers (`2` = lower latency, `3` = smoother pacing).", kind: .choices(["2", "3"])),
        ExperimentalFlagSpec(id: "LARP_MACOS_FRAME_LEAD", label: "Max Frame Lead", category: "GPU & Memory", risk: .experimental, description: "How many frames CPU can queue ahead (`2`, `3`, `4`). Higher helps throughput; Anti-Lag keeps latency low.", kind: .choices(["2", "3", "4"])),
        ExperimentalFlagSpec(id: "LARP_DSTORAGE_STAGING_MB", label: "DirectStorage Staging (MB)", category: "GPU & Memory", risk: .experimental, description: "Streaming staging ring buffer size (`128` for 16 GB Macs, `256` for 24+ GB Macs).", kind: .choices(["128", "256", "512"])),
        ExperimentalFlagSpec(id: "LARP_INFLATE_CACHE_MB", label: "Decompression Inflate Cache (MB)", category: "GPU & Memory", risk: .experimental, description: "RAM cache for decompressed streaming assets (`1024` on 16 GB, `2048` on 32+ GB).", kind: .choices(["512", "1024", "1536", "2048", "4096"])),
        ExperimentalFlagSpec(id: "LARP_ASYNC_COMPUTE", label: "Async Compute Queue", category: "GPU & Memory", risk: .experimental, description: "Routes async compute onto a separate queue (`0` is generally steadier on D3DMetal).", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_HEAP_DIRECT", label: "Direct Heap Upload Mode", category: "GPU & Memory", risk: .experimental, description: "Controls unified-memory direct heap uploads (`0`, `1`, `parallel`).", kind: .choices(["0", "1", "parallel"])),
        ExperimentalFlagSpec(id: "LARP_MACOS_TBDR_DISCARD", label: "Apple TBDR Tile Discard", category: "GPU & Memory", risk: .safe, description: "Discards unused transient render-target tiles on Apple tile-based GPUs.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_MACOS_SHARED_PSO", label: "Shared PSO Compilation", category: "GPU & Memory", risk: .experimental, description: "Experimental shared PSO reuse across identical state descriptors.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_PIPELINE_WORKERS", label: "Pipeline Compiler Worker Threads", category: "GPU & Memory", risk: .experimental, description: "Override number of background shader/PSO compile threads (blank = auto).", kind: .text(placeholder: "e.g. 6")),

        // Frame Gen & Simulation
        ExperimentalFlagSpec(id: "FSR4_ANR_PACING", label: "Redstone Frame Pacing (Hz)", category: "Frame Gen & Sim", risk: .experimental, description: "Target display refresh rate for Redstone frame pacing (`60`, `120`, `auto`).", kind: .choices(["auto", "60", "120"])),
        ExperimentalFlagSpec(id: "FSR4_REDSTONE3X_HAIR_GUARD", label: "Redstone 3× Silhouette Hair Guard", category: "Frame Gen & Sim", risk: .safe, description: "Clamps background leak around hair/head silhouettes during fast camera pans.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_ANTI_LAG", label: "Anti-Lag Mode", category: "Frame Gen & Sim", risk: .safe, description: "`0` = off, `1` = active pre-input hold, `2` = measure-only telemetry in logs.", kind: .choices(["0", "1", "2"])),
        ExperimentalFlagSpec(id: "LARP_FAST_SIMULATION", label: "Distant Simulation Throttling", category: "Frame Gen & Sim", risk: .caution, description: "Throttles distant simulation ticks. Known to freeze NPC vehicle wheel spinning / suspension — keep 0 unless testing.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_HAIR_SUN_SHADOWS", label: "Hair Sun Shadows", category: "Frame Gen & Sim", risk: .experimental, description: "Toggles extra hair sun-shadow pass.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_WEATHER_RAIN", label: "Force Weather / Rain Override", category: "Frame Gen & Sim", risk: .experimental, description: "Optional weather rain override for testing (leave empty for normal dynamic weather).", kind: .text(placeholder: "blank = dynamic")),
        ExperimentalFlagSpec(id: "LARP_NO_MODS", label: "Disable Native Mods (Safe Boot)", category: "Frame Gen & Sim", risk: .safe, description: "Temporarily skips loading native mods on next launch without removing files.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_EXIT_GAME", label: "Pause Menu 'Exit Game' Button", category: "Frame Gen & Sim", risk: .safe, description: "Shows 'Exit Game' inside the in-game Pause → Game menu (ON by default; set 0 for stock console pause menu).", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_NO_LETTERBOX", label: "Ultrawide Cutscene No-Letterbox", category: "Frame Gen & Sim", risk: .safe, description: "Removes black pillarbox/letterbox bars during cutscenes on ultrawide displays.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_MACOS_STEREO", label: "Force macOS Stereo Audio", category: "Frame Gen & Sim", risk: .safe, description: "Forces stereo mixdown on macOS audio endpoints (useful if surround channels sound quiet on headphones/DACs).", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "VODKA_KEEP_AWAKE", label: "Prevent Mac Sleep While Playing", category: "Frame Gen & Sim", risk: .safe, description: "Keeps display awake during controller-only sessions and shader prewarming.", kind: .boolSwitch(onValue: "1", offValue: "0")),
        ExperimentalFlagSpec(id: "LARP_OWNED", label: "Owned Add-On Store IDs", category: "Frame Gen & Sim", risk: .safe, description: "Comma-separated console store product IDs for add-ons owned on your account (leave blank if none).", kind: .text(placeholder: "ID1,ID2"))
    ]
}
