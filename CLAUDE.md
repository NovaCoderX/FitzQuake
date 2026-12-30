# FitzQuake (Amiga 68k) — notes for Claude

FitzQuake 0.80 (John Fitzgibbons, SDL port by Kristian Duske) ported to Amiga
68k RTG on top of the owner's AmiQuake SDL port. It renders through NovaMesa
(software OpenGL, Mesa 4.1, statically linked) and SDL 1.2. The practical
target is a PiStorm 4 (Emu68) at 320x240, 32-bit colour.

The three repositories belong together:

- `NovaCoderX/FitzQuake` — this one. All game source is in `src/`, flat.
- `NovaCoderX/NovaMesa` — the GL library. Its `CLAUDE.md` explains which GL
  state selects which rasteriser path; read it before touching any GL state
  here.
- `NovaCoderX/SDL-NovaMesa` — SDL 1.2 for Amiga 68k (AHI audio, Picasso96
  video, `SDL_GL_SwapBuffers` -> `amesa_swap_buffers`).

The owner cross-compiles with gcc 13 from Eclipse CDT. There is no Makefile.
The compiler flags are the ones listed in NovaMesa's `CLAUDE.md`
(`-O2 -DNDEBUG -m68060 -mhard-float -noixemul -fno-strict-aliasing ...`, and
`-noixemul -m68060 -mhard-float` for the linker). **An FPU build since the end of
December 2026**, the owner's decision: NovaMesa no longer supports anything else,
and everything linked has to be built the same way, SDL and SDL_mixer included.
NovaMesa's "Building for the FPU" says how to check that.

The owner's PiStorm ran FitzQuake at about 10 fps at 320x240 in December 2026,
as a software float build and before all of that. Nothing since has been timed on
it: `timedemo demo1` there is what is missing.

## Ground rules

- Changes are marked with a `NOVA:` (or `//NOVA --`) comment saying why. Older
  port changes are marked `NOVA_CODER`.
- Line endings are mixed. Most of `src/` is CRLF (`host.c`, `common.c`,
  `gl_rmain.c`, `r_world.c`, `gl_draw.c`, `sys_sdl.c`, nearly all headers,
  ...). These are LF: `amiga_main.c cd_sdl.c cl_parse.c console.c gl_mesh.c
  gl_model.c gl_refrag.c gl_rmisc.c gl_screen.c gl_sky.c gl_texmgr.c
  gl_vidsdl.c r_alias.c r_brush.c r_part.c sbar.c snd_dma.c snd_mix.c
  snd_sdl.c view.c gl_warp_sin.h glquake.h quakedef.h render.h sound.h`.
  Preserve what a file uses: check with `grep -c $'\r' file` before editing,
  and edit CRLF files in binary mode. A script that reads in text mode
  converts the whole file silently.
- The code assumes 32-bit pointers (pointers are stored in `int`/`unsigned`
  in the texture manager and the QuakeC VM). Byte order is detected at run
  time in `COM_Init`, so the same source runs on little-endian hosts.
- **Measure before optimising, and measure the whole frame.** The profile
  below shows the engine's own code is about 1% of a frame. A change to
  FitzQuake only matters if it changes which NovaMesa path is used or how many
  pixels are drawn. Use `test/hostbench/`.
- The owner's bar is "no drop in visual quality". Say explicitly whether a
  change is pixel-identical, and if not, by how much.

## Layout

Platform layer:

- `amiga_main.c` — entry point, stack check, Workbench tooltypes -> argv.
- `sys_sdl.c`, `sys_file_amiga.c` — timing (`SDL_GetTicks`), event pump, file
  access, log file.
- `gl_vidsdl.c` — mode setting, GL initial state (`GL_SetupState`), swap. 32bpp
  only; video settings live in `<gamedir>/video_config.cfg`, not `config.cfg`.
- `in_sdl.c`, `keys.c` — input. `snd_sdl.c`, `cd_sdl.c` — sound effects and
  music through SDL_mixer (music is `<gamedir>/music/trackNN.ogg`).

Renderer:

- `gl_rmain.c` — frame setup, entity loop, `R_EntityMatrix` (NOVA).
- `r_world.c` — PVS marking, texture chains, world passes.
- `r_brush.c` — brush entities, lightmap building and upload.
- `r_alias.c` — alias (MDL) models. `gl_sky.c`, `gl_warp.c`, `r_part.c`,
  `gl_rlight.c`, `r_sprite.c`, `gl_fog.c` — as named.
- `gl_texmgr.c` — FitzQuake's texture manager, `GL_Bind`, texture unit
  switching, `gl_texturemode`.
- `gl_draw.c`, `gl_screen.c`, `sbar.c`, `view.c` — 2D, screen update, status
  bar, view blends (`V_PolyBlend`).

Settings this port changes from stock FitzQuake: `gl_texturemode` defaults to
`GL_NEAREST_MIPMAP_NEAREST`, `r_oldwater 1`, `gl_subdivide_size 256`, default
mode 320x240, the 72 fps cap is removed, `sndspeed 22050`. (`gl_flashblend 1`
and the `GL_FASTEST` hint used to be on this list; both are back to stock,
see "Changes applied".)

## Which NovaMesa path each pass uses (default settings)

| Pass | GL state | NovaMesa triangle function |
|---|---|---|
| World, brush entities | unit 0 REPLACE (RGB, mipmapped nearest) + unit 1 lightmap (RGB, LINEAR), COMBINE modulate x2 | `dualtex_triangle` — integer fast path; the lightmap is stepped, not filtered per pixel |
| Sky, flat pre-pass | untextured, flat | driver direct fill |
| Sky, cloud layers | unit 0 REPLACE + unit 1 DECAL (RGBA), depth GEQUAL | `dualtex_triangle`, decal mode |
| Alias model, no fullbright pixels | one texture, COMBINE modulate x2 | `persp_textured_triangle` (scaled modulate) |
| Alias model with fullbright mask | unit 0 COMBINE x2 + unit 1 DECAL, blend on | `dualtex_triangle`, decal mode with vertex colour |
| World fullbright ("glow") pass | one RGBA texture, blend | `persp_textured_triangle` + one-pass blend |
| Water (`r_oldwater 1`), particles, sprites, 2D | one texture, not mipmapped | `persp_textured_triangle`, which uses its affine loop wherever that is within half a pixel (all 2D) |
| View blend (`V_PolyBlend`) | untextured, flat, blend | driver `flat_blend_transparency_triangle` |
| Dlight blobs with `gl_flashblend 1` | untextured, smooth, blend | `smooth_rgba_triangle` through the generic span code |

Since NovaMesa's fifth round nothing FitzQuake draws by default is on the
general float paths (`general_textured_triangle`, `multitextured_triangle`).
If a change here puts something back on them, that is a regression: check
with a `-DDEBUG` NovaMesa build, or look for those two names in a profile.

## Where the time goes (measured)

These measurements were taken on commit `fc9432e` against the NovaMesa of that
time: before the fixes listed under "Changes applied" (the defaults then were
`gl_flashblend 1` and `GL_FASTEST`) and before NovaMesa's fifth round. They
are kept because they are what both were derived from. Where things stand
now, same method:

| | then | after the FitzQuake changes | after NovaMesa's fifth round |
|---|---|---|---|
| `timedemo demo1` | 30.87 G | 29.77 G | 23.93 G |
| `timedemo demo2` | | 33.46 G | 26.45 G |

That is -22% on demo1 from the start. The current demo1 profile is
`dualtex_triangle` 64% (texturing loops and their per-16-pixel setup), its
triangle setup 10%, the driver's combined depth-test-and-write loop 9%.

Method: the engine built for the host as a 32-bit program against NovaMesa,
with a stub SDL (`test/hostbench/`, below), `timedemo` on the shareware demos
at 320x240 with default settings, counted with callgrind. Instruction counts
are deterministic; they are x86 counts, not 68k, so trust proportions and
direction rather than absolute numbers. Float-heavy paths cost relatively more
on a 68k than these numbers show, and far more under a software FPU (FS-UAE,
qemu).

`timedemo demo1`: 969 frames, 30.87 G instructions, about 32 M per frame.

Self cost by component:

| Component | Share |
|---|---|
| NovaMesa | 96.5% |
| FitzQuake (of which 1.2% is level loading) | 2.3% |
| libc | 1.2% |

By pass (inclusive, demo1 / demo2 / demo3):

| Pass | demo1 | demo2 | demo3 |
|---|---|---|---|
| World (`R_DrawWorld`) | 72.4% | 75.6% | 74.4% |
| View blend (`V_PolyBlend`) | 6.1% | 7.9% | 3.3% |
| Brush entities | 5.6% | 3.9% | 7.3% |
| View model (weapon) | 5.2% | 3.2% | 5.9% |
| Other alias models | 4.6% | 3.5% | 4.5% |
| Status bar | 1.1% | 0.8% | 0.6% |
| Dlight blobs | 0.8% | 0.8% | 1.2% |
| Water, particles | under 1% | | |

Inside NovaMesa, one loop dominates: the `DUALTEX_LOOP(NEAREST, LINEAR)` inner
loop in `dualtex_span` (world texture nearest + bilinear lightmap + modulate)
is **41% of all instructions**, and `dualtex_triangle` as a whole is 63%. After
it, the generic span code that every dualtex span still goes through
(`write_rgba_span`, `depth_test_span`, `_mesa_write_rgba_span`,
`_mesa_span_interpolate_z`) is about 13.5%.

World overdraw, counted by instrumenting `dualtex_span` over demo1: 85.3 M
pixels rasterised; 15.5% thrown away by the existing whole-span depth reject;
of the 72.1 M that were textured only 3.7% were hidden when drawn. The view is
61.4 K pixels (320x192 with the status bar), so the world textures about 1.2
pixels per visible pixel.

Not covered by these numbers, because the harness stubs them out or demos do
not run them: the server and QuakeC VM during real play, sound mixing and OGG
decoding (both run in SDL's audio task), and the swap (`p96WritePixelArray`
of the whole window every frame). Measure those on the PiStorm itself:
compare `timedemo` with and without `-nosound` and `-nocdaudio`.

### Experiments, demo1 unless noted

Change in total instructions against the default configuration:

| Change | Result | Visual effect |
|---|---|---|
| `r_fullbright 1` (world with one texture) | -47.6% | no lighting; shows what the lightmap unit costs in total |
| lightmaps sampled `GL_NEAREST` (scratch patch) | -22.3% | blocky lighting; this is the ceiling for any lightmap-filter optimisation |
| NovaMesa prototype: filter lightmap every 4th pixel, see below | -6.4% | max difference 3/255 |
| same, wider threshold | -8.6% | max difference 5/255 |
| `gl_polyblend 0` | -6.1% | no damage/pickup/underwater tint |
| `gl_flashblend 0` | -2.9% | better: real dynamic lights instead of orange blobs |
| `gl_fullbrights 0` | -1.8% | fullbright pixels become lit |
| `gl_overbright_models 0` | -1.4% | models lose overbright |
| drop the no-op `glEnable(GL_BLEND)` on fullbright-mask models | -0.13% | none |
| perspective hint `GL_NICEST` instead of `GL_FASTEST` | +0.2% | better: no affine warping |
| `r_drawviewmodel 0` | -5.2% | no weapon |
| `viewsize 120` (no status bar, 25% more 3D pixels) | +25% wall clock | |
| `-nomtex` (two-pass world) | +12% wall clock | none |
| `gl_texturemode GL_LINEAR_MIPMAP_NEAREST` | +24% wall clock | filtered textures |
| `gl_texturemode GL_LINEAR_MIPMAP_LINEAR` | 5.2x slower wall clock | trilinear |

Sky, `map e1m5` looking straight up (`+lookup`), sky about 45% of the view,
137 frames:

| Variant | `Sky_DrawSky` | Whole render | Output |
|---|---|---|---|
| as is | 17.3 M per frame, 61% of the render | | |
| state set once, one `glBegin`, no blend | -6.8% | -4.2% | byte-identical |
| two passes (solid, then blended alpha layer) | -25% | -15.4% | 6.9% of pixels differ slightly (affine) |

A sky pixel currently costs about 2.6 times what a world pixel costs.

## Conclusions

(From before NovaMesa's sixth round, in x86 instructions, which say little about
calls and branches; "GL calls, and the engine itself", below, has what the model
of the PiStorm found later.)

1. **There is no silly performance bug in FitzQuake.** Its own code is 1% of a
   frame. Culling, chain building, alias setup, lightmap updates: each is under
   0.5%. Rewriting any of it will not show up in the frame rate.
2. **The frame is fill-rate bound in one NovaMesa loop**, and the expensive part
   of that loop is the second texture: the bilinear lightmap and the modulate
   are about half of the whole frame (`r_fullbright 1` is 48% cheaper).
3. **Overdraw is already low**, so re-ordering the world front to back is not
   worth doing (see "Measured and not worth doing").
4. What there was on the FitzQuake side added up to a few percent and has been
   applied (below). Beyond that there are only knobs that trade appearance for
   speed. The larger gains were in NovaMesa and have since been made there
   (see "What was done in NovaMesa from this profile").

## Changes applied

All of these are in the tree, marked `NOVA`. "Verified" means checked with the
host harness: screenshots every 60 frames of demo1 and every 100 of demo2,
and three sky configurations, compared against the build before the change.

Bug fixes:

1. **`+map`, `+timedemo` and other `+commands` were ignored with shareware
   data.** `COM_CheckRegistered` (`common.c`) only set the `cmdline` cvar on
   the registered path. It is now set before the test. Verified: `+map e1m2`
   used to start the demo loop and now loads the map.
2. **The first map loaded from the command line or `autoexec.cfg` was never
   freed, and config.cfg overwrote cvar defaults.** `Host_Init` (`host.c`) ran
   `quake.rc` before taking `host_hunklevel` and before setting
   `host_initialized`. The mark and the flag are now set first, as in stock
   Quake. Verified with gdb: the mark used to end up at 4.77 MB after
   `map e1m1` and now stays at 0.73 MB across map changes.
3. **`vis_changed` was never cleared** (`R_MarkSurfaces`, `r_world.c`), so one
   change of `r_novis` or `r_oldskyleaf` rebuilt the surface chains every
   frame from then on.
4. **`-nosound` lost the saved sound settings.** `S_Init` (`snd_dma.c`)
   returned before registering `volume`, `bgmvolume`, `sndspeed` and the rest,
   so they were dropped from the next `config.cfg`. They are registered first
   now.
5. **`Sys_Printf` and `Sys_Error` could overflow their 2048-byte buffers**
   (`sys_sdl.c`); both use `vsnprintf` now. The console log (`logfile`, on by
   default) is buffered with an 8 K buffer instead of unbuffered, because
   disk writes are slow on a 68k: over demo1 it goes from 298 writes to 3.
   It is flushed at the start of `Sys_Quit` and `Sys_Error`; only a hard
   crash loses what is still in the buffer. Keep it that way: do not add a
   flush per line.
6. **Sound mixing** (`snd_sdl.c`, `snd_dma.c`, `snd_mix.c`):
   - `paint_audio` paints into a ring of 8192 frames, the way Quake uses a DMA
     buffer, and copies out whatever length SDL asks for. It used to assume
     every callback asked for exactly 4096 bytes and overran its buffer
     otherwise. The ring is allocated before the callback is installed, so
     `shm->buffer` is never NULL.
   - `S_Update_` no longer mixes from the main task (only `-simsound` uses it).
     It used to race the callback for the first 2000 samples.
   - `SNDDMA_Lock`/`SNDDMA_Unlock` (SDL's audio lock) are held while
     `S_StartSound`, `S_StopSound`, `S_StopAllSounds`, `S_StaticSound` and the
     spatialisation loop in `S_Update` change `channels[]`. Never hold it
     across `S_LoadSound`; `S_StartSound` drops it around the load.
   - The mixer no longer calls `S_LoadSound`. It reads `sfx->cache.data`
     directly, and `S_Update` touches (and if needed reloads) the cache entry
     of every active channel from the main task. `Cache_Check` relinks the
     cache's LRU list, which the main task relinks too whenever it draws an
     alias model, so doing it from the audio task could corrupt the list.
   - `SND_PaintChannelFrom8/16` take the offset in `paintbuffer` to start at.
     They always started at 0, so the part of a looping sound after its loop
     point was mixed on top of the start of the block (an old id bug, fixed
     the same way in later engines).

   Verified with the harness's simulated audio device over all of demo1: the
   mixer's output is byte-identical to the old code at the usual block size
   apart from the 22 blocks (of 979) where the loop fix applies; the output
   is identical however the same amount of audio is split into callbacks; and
   AddressSanitizer is clean for block sizes from 4 to 40000 bytes. Not
   tested: real AHI output, and the locking against a real second task.
7. **The dlight view blend had the wrong colour** (`AddLightBlend`,
   `gl_rlight.c`): red was computed from the green channel, a typo inherited
   from GLQuake. Only visible with `gl_flashblend 1`, where the tint is now
   orange instead of yellow-green.
8. `gl_affinemodels 1` used to leave the hint at `GL_NICEST` while the rest of
   the port used `GL_FASTEST`. Fixed by change 3 below; no code change in
   `r_alias.c`.
9. **`COM_FileBase` read in front of its string and could overflow a buffer**
   (`common.c`, an old id bug). For a name without a path, such as `progs.dat`,
   it went back until it met a `/` or a 0. The m68k-linux linker stores that
   string as the tail of "PR_LoadProgs: couldn't load progs.dat", so starting any
   map crashed the 68k test build; demos do not get there. The Amiga's linker
   does not merge strings like that, but what is in front of one is luck there
   too.

Not changed: `-sndspeed` still writes `sndspeed.value` directly. Going
through `Cvar_Set` would save a command-line override into `config.cfg`.

Rendering changes, none of which lowers quality:

1. **`gl_flashblend` defaults to 0** (`gl_rmain.c`), as in stock FitzQuake.
   Dynamic lights light the walls instead of being drawn as blended spheres
   with a full-screen tint. -2.9% on demo1.
2. **Sky state is set once per pass** (`Sky_DrawSkyLayers`, `gl_sky.c`), all
   quads go into one `glBegin`, and the no-op `GL_BLEND` in the multitexture
   branch is gone. Verified byte-identical in all three branches (default,
   `-nomtex`, `r_skyalpha 0.5`). -7% sky cost, -4.2% of a sky-heavy frame.
3. **The global hint is `GL_NICEST`** (`gl_vidsdl.c`). +0.2%. Over demo2 it
   changes 2.5% of pixels, all on water surfaces (now perspective-correct);
   the status bar and other 2D are byte-identical.

4. **`vid.numpages` is 1** (`gl_vidsdl.c`). NovaMesa's back buffer is copied
   to the window, never flipped, so the status bar and tile border are redrawn
   once after a change, not twice. This needed one companion fix:
   `SCR_DrawConsole` (`gl_screen.c`) now invalidates the tile border after
   drawing the console, as every other overlay does. It only did so before
   drawing, which left a strip of console in the border once it closed, and
   the second redraw had been hiding that. Verified by hashing every frame of
   eight runs (about 8,200 frames: three demos, view sizes 70 to 110, console
   opened and closed, menus, fps and clock overlays, `r_oldwater 0`): all
   identical to `numpages = 2`. About 0.5%.
5. **`Con_Printf` forces a screen refresh at most every 0.1 s**
   (`CON_REFRESH_INTERVAL`, `console.c`). While not in a game it used to
   redraw and swap the whole screen for every line printed: about ten times
   during start-up, and a few hundred for `cvarlist` typed at the console. A
   skipped line appears with the next refresh or the next normal frame.
   Demo frames are unchanged.

Together: demo1 30.87 G -> 30.02 G instructions (measured before 4 and 5).

If something is drawn over the tile border or the status bar outside the 3D
view, it must set `scr_tileclear_updates = 0` or call `Sbar_Changed ()` *after*
drawing. With `numpages` at 1 there is no second redraw to cover for it.

Still open, noticed while doing this:

- **NovaMesa**, `src/tnl/t_imm_fixup.c:477`: `is_fan_like[]` has `GL_POLYGON+1`
  entries and is indexed with `ctx->Driver.CurrentExecPrimitive`, which is
  `PRIM_OUTSIDE_BEGIN_END` (`GL_POLYGON+1`) outside `glBegin`. It reads one
  byte past the table on every flush outside a primitive. An old Mesa 4.1
  bug, found by AddressSanitizer; the table needs three more `GL_FALSE`
  entries.
- **SDL-NovaMesa**, `src/audio/SDL_audio.c:71`: `if (!audio->opened)` treats
  `AHI_OpenAudio`'s failure value of -1 as success.
- **SDL-NovaMesa**, `src/timer/amigaos/SDL_systimer.c:117`: `SDL_GetTicks()` is
  libnix's `clock()`. That reads `timer.device`'s EClock and is good to the
  millisecond, but takes a difference without the borrow, so it jumps 101 minutes
  ahead at some time within the first 101 minutes, and back later. Found in
  DOSBox, whose `CLAUDE.md` has the details and a clock of its own
  (`src/misc/amiga_clock.cpp`); not looked into for FitzQuake.

## GL calls, and the engine itself (December 2026)

With NovaMesa's eleventh round in, the engine's own functions were 0.5 to 1.9 ms
of a modelled frame of 11 to 21 ms, but what it made NovaMesa do for each
vertex was as much again. Nothing of this changes how anything looks: compared
frame by frame over demo1 to 3 (3047 frames), seven other settings and four maps
with the game running, only 5 frames of demo2 differ, by 1 to 5 pixels on a
model. Those come from Mesa cutting a long strip in two where its buffer of 216
vertices was full; with a larger buffer the old code draws what the new one does.

- **Models are drawn with one `glDrawRangeElements`** (`GL_DrawAliasFrame_Arrays`,
  `r_alias.c`) instead of three or four calls per vertex. The triangles are the
  same, in the same order (`GL_MakeAliasModelArrays`, `gl_mesh.c`, at load time);
  a vertex that is in several strips is transformed once, and colours stay bytes
  where `glColor3ubv` makes floats of them that the library turns back. The
  command list is still there for `r_drawflat`, `r_lightmap`, shadows and
  `r_showtris`.
- **World surfaces in batches** of up to 256 vertices per texture and lightmap
  (`R_BatchPoly`, `r_world.c`). A changed lightmap ends a batch, so each surface
  still sees the lightmap as it was.
- **`R_UploadLightmap`** uploads the changed rectangle, not whole rows.
- `R_CullBox` without a switch, and after `R_BackFaceCull`; lightmaps under white
  dynamic lights without floats (`R_AddDynamicLights`); clamps without branches.

Modelled, ms a frame, in brackets with a dear FPU (see NovaMesa's
`test/emu68model/README.md`):

| | before NovaMesa's 11th round | after it | and this |
|---|---|---|---|
| demo1, frames 60 to 62 (models close by, status bar) | 26.1 (27.6) | 18.1 (22.6) | **15.1 (19.2)** |
| demo1, frames 300 to 305 | 15.3 (15.6) | 11.0 (13.2) | **10.7 (12.8)** |
| demo3, frames 300 to 305 (moving lights) | 28.1 (29.6) | 20.6 (25.3) | **18.1 (22.5)** |
| all of demo1 | 19.0 (19.9) | 13.7 (16.6) | **12.4 (15.2)** |

Left: brush entities (doors, lifts) still set their texture state anew for every
surface (`R_DrawSequentialPoly`); the fullbright pass draws surface by surface.
Both are small in the demos.

Vertex arrays are switched on only around those calls. After a model the current
colour is set to that of its last vertex, as the calls per vertex left it.

`cl_enemy_dlights` as in AmiQuake (no light from monsters' shots) would save more
in a fight but changes the look; the owner's call.

## Settings that trade appearance for speed

For the owner to decide; none is applied.

- **`viewsize`.** Cost is proportional to 3D pixels. `viewsize 90` is 19% fewer.
- **`gl_polyblend 0`.** 6% on average, about 19% of every frame in which a
  flash is active, and continuously while underwater or holding a powerup.
- **Sky.** `r_fastsky 1` removes most of the 61% the sky costs in an open view.
  Drawing the two cloud layers as two passes instead of multitextured is -15%
  of such a frame for slightly different pixels. `r_sky_quality` (default 12)
  sets the quad count.
- `gl_overbright_models 0` and `gl_fullbrights 0`: 1.4% and 1.8%. Not worth
  the loss on a PiStorm; more under a software FPU.
- Keep `gl_texturemode` at its default, `GL_NEAREST_MIPMAP_NEAREST`.
  `GL_LINEAR_MIPMAP_NEAREST` is +24% and `GL_LINEAR_MIPMAP_LINEAR` (trilinear)
  is 5 times slower. A leftover `gl_texturemode` line in an `autoexec.cfg` is
  the first thing to rule out if a setup is unexpectedly slow. (The command
  takes names or 1-based numbers; the variable in `gl_texmgr.c` is 0-based.)

## What was done in NovaMesa from this profile

The leads this section used to list were taken up in NovaMesa's fifth round
(its `CLAUDE.md` has the details, the measurements and the variants that were
rejected). Instruction counts are demo1 on x86; none of it has been run as
68k code or on a PiStorm yet.

| Change | demo1 | Image |
|---|---|---|
| Lightmap stepped per texel instead of filtered per pixel | -9.0% | rounding only, at most 2/255 |
| Direct flat blended triangles (`V_PolyBlend`) | -2.8% | identical |
| Single-unit combine as scaled modulate (overbright models) | -0.8% | texel choice on models, 0.5% of pixels |
| `GL_DECAL` second unit (masked models, sky) | -1.6%; a half-sky view -10% | texel choice at edges, 0.1% of pixels |
| Depth test and write in one driver loop | -6.9% | identical |

The lightmap prototype measured earlier in this file (filter every 4th pixel)
was not what went in: over more frames it was wrong by up to 25/255 under
dynamic lights. The exact per-texel version replaced it.

NovaMesa's sixth round (its `CLAUDE.md`):

| Change | demo1 | Image |
|---|---|---|
| Perspective runs shortened where they misplaced texels (the warping the owner saw) | +3.0% x86 and modelled; both together -20% for the whole demo in the model | texels within 1/4 pixel of exact; they were off by up to about 4 pixels on walls close up at a glancing angle |
| Branches the PiStorm's JIT guesses wrong taken out of the world loop | -1.1% x86; -22% in the Emu68 model | identical |

The second one came from running FitzQuake itself as 68k code under a model
of Emu68 (`MODEL=1`, below), which showed the world loop paying for about
five wrongly guessed branches a pixel. Nothing of it has been timed on a
PiStorm yet: `timedemo demo1` there, before and after, is the check.

What the model says is left is mostly in that same loop (gcc's code for it,
a candidate for assembler) and in per-span set-up; see NovaMesa's "Ideas not
done yet". The sky is still expensive for its size because it is several
hundred small quads a frame; `r_sky_quality` controls how many.

## Measured and not worth doing

- **Drawing the world front to back.** With perfect ordering and per-pixel
  rejection the world would texture 61 K pixels a frame instead of 74 K, at
  most 10% of the frame, and it would bind a texture and a lightmap per
  surface instead of per chain. The existing whole-span reject already gets
  most of what there is.
- **Removing the no-op blend on fullbright-mask alias models**
  (`r_alias.c`, cases 1 and 5). 0.13%.
- **`-nomtex`.** The two-pass world is 12% slower than multitexture.
- **More of the engine logic.** `R_MarkSurfaces`, `R_CullSurfaces`,
  `R_SetupAliasLighting` and the like: about 0.1 ms each in the model.

Already done by the owner (marked `NOVA`), all sound: sin/cos tables and a
single matrix per entity (`R_EntityMatrix`), per-model vertex colour table for
alias models, texture chains bucketed by lightmap so `GL_Bind` de-duplicates
binds.

## Details of how the FitzQuake state maps to NovaMesa

- Its world pass is unit 0 REPLACE plus unit 1 lightmap, MODULATE or
  COMBINE x2 when `gl_overbright` is on — the dualtex case.
- `gl_texturemode` 0, 1, 3 and 4 stay on fast paths; 2 and 5 are trilinear.
- It now sets `GL_PERSPECTIVE_CORRECTION_HINT` to `GL_NICEST` (it used to be
  `GL_FASTEST`, which warped large non-mipmapped polygons for no measurable
  gain, since the perspective front end already goes affine when it can).
- Sky is drawn flat and then again as two cloud layers, unit 0 REPLACE plus
  unit 1 DECAL with depth func GEQUAL (dualtex decal mode), unless
  `r_fastsky 1`.
- Alias models with `gl_overbright_models 1` use `GL_COMBINE` modulate x2:
  alone (the scaled-modulate case on the single-texture paths), or with a
  fullbright mask as a DECAL second unit (dualtex decal mode).
- Its full-screen tints are one flat blended quad (the driver's flat blend
  triangles).

## Host profiling harness

`test/hostbench/` builds the engine for the host with no window, input or
sound, against the NovaMesa checkout next to this one. Nothing in it is used
by the Amiga build.

    cd test/hostbench
    ./build.sh                                    # -> out/fq  (needs gcc -m32: gcc-multilib)
    mkdir -p run/id1 && cp /path/to/pak0.pak run/id1/   # shareware pak0 is enough
    ./run.sh "timedemo demo1"                     # wall clock
    PROFILE=1 ./run.sh "timedemo demo1"           # callgrind instruction count
    PROFILE=1 ./run.sh "gl_polyblend 0\ntimedemo demo1"
    QUITFRAMES=150 PROFILE=1 ./run.sh "map e1m5\n+lookup"    # sky-heavy view
    DUMPEVERY=60 DUMPPREFIX=before ./run.sh "timedemo demo1" # PPM screenshots
    SOUND=1 AUDIODUMP=/tmp/a.raw ./run.sh "timedemo demo1"   # run the sound mixer too
    FRAMEHASH=/tmp/a.txt ./run.sh "timedemo demo1"           # one hash per frame, to diff two builds

- `sdl_stub.c` stands in for SDL and SDL_mixer and creates the NovaMesa
  context; `host_main.c` replaces `amiga_main.c` and `sys_file_amiga.c`;
  `stub/SDL/` has the few declarations the source needs.
- `FAKECLOCK` (default 50 ms per frame in `run.sh`) replaces the real clock,
  which makes a run deterministic: two runs of the same binary produce
  identical screenshots and instruction counts.
- To compare engine variants, copy `src/` somewhere, patch it, and build with
  `FQSRC=... TAG=name ./build.sh`. For NovaMesa variants use
  `NOVAMESA=... TAG=name`. Use `BIN=out/fq_name DIR=name ./run.sh ...` so runs
  can go in parallel.
- Wall-clock differences under about 5% are lost in noise on a shared
  machine; use `PROFILE=1`. One profiled demo takes about five minutes.
- Comparing two builds frame by frame: `FRAMEHASH=file` writes a hash of the
  back buffer for every frame, so `diff` on two such files checks a whole run
  without storing screenshots. That is the test to use for anything that
  touches 2D, the status bar or the tile border, where a sampled screenshot
  easily misses the one stale frame. `__TIME__` and `__DATE__` are pinned in
  `build.sh` because the engine prints them on the console.
- Two builds only line up if they swap the same number of times before the
  demo starts. Forced console refreshes during start-up are swaps
  (`Con_Printf`; with `FAKECLOCK` the clock stands still during start-up, so
  there are none). If the counts differ, `DUMPOFFSET=n` shifts one run's frame
  numbering. Even then a few frames can differ: `rand()` is called once per
  frame, which moves particles, and console notify lines expire on `realtime`,
  which can round to a neighbouring frame.
- Scripted input: put `wait` lines in the command string to let frames pass,
  e.g. `"timedemo demo1\nwait\nwait\ntoggleconsole"`. Each `wait` is one
  frame. Build long runs of them with `printf 'wait\\n%.0s' $(seq 60)`; a
  plain `'wait\n'` loses its last newline in `$(...)` and glues onto the next
  command.
- With `SOUND=1 AUDIODUMP=file` the stub pretends the audio device opened and
  calls the engine's mixer callback from the frame loop, writing its 16-bit
  stereo output to the file. `AUDIOLEN=a,b,...` sets the block sizes asked for
  each frame. Two builds can be compared byte for byte, and any split of the
  same total must give the same output. The stub also reports an audio lock
  left held across a frame. `CC="gcc -m32 -fsanitize=address"` works for the
  engine; NovaMesa trips it at start-up (see "Still open"), so reuse
  uninstrumented Mesa objects.
- Commands go through `id1/autoexec.cfg`, which works with any data. (`+cmd`
  on the command line works too since bug fix 1.)
- It is a little-endian x86 build. It says nothing about big-endian
  correctness; NovaMesa's own m68k/qemu benchmark covers that for the library.
- **68k build under the Emu68 model.** With the m68k cross compiler
  (`gcc-13-m68k-linux-gnu`; see NovaMesa's `test/emu68model/README.md` for
  installing it next to `gcc-multilib`):

      CC="m68k-linux-gnu-gcc -m68060 -fno-optimize-sibling-calls" LDFLAGS=-static TAG=m060 ./build.sh
      MODEL=1 BIN=out/fq_m060 MODELFROM=100 QUITFRAMES=200 ./run.sh "timedemo demo1"   # about a minute
      MODEL=1 BIN=out/fq_m060 MODELFROM=2 ./run.sh "timedemo demo1"                    # whole demo, ~15 min

  `MODELFROM`/`MODELTO` pick the swaps counted (`sdl_stub.c`). The report
  gives modelled PiStorm time, instructions, wrongly guessed branches,
  float work and the costliest functions; `PCHIST=file` plus NovaMesa's
  `test/emu68model/pclines.py out/fq_m060 file` breaks it down by source
  line. Frames come out byte for byte as under `qemu-m68k`, so `FRAMEHASH`
  and `DUMPEVERY` work as usual. Whole demos and maps (`"map e1m5\n+lookup"`) run
  too, the latter since bug fix 9. The model has no caches or memory timing, so
  treat its times as a ranking, not a
  frame rate, until a PiStorm `timedemo` confirms them.
