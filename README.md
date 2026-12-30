# Slideshow Video Tool

A portable Windows 11 tool for turning a folder of images and a voiceover into a 1920x1080, 24 FPS YouTube video. The voiceover may be an M4A, MP3, WAV, AAC, FLAC, OGG or OPUS file; it is re-encoded to AAC either way.

## What it does

- Randomly shuffles the selected images, then reshuffles each repeated cycle.
- Prevents adjacent duplicate images.
- Assigns exact randomized timings within the selected 0.1-second duration range.
- Ends the video with the voiceover.
- Normalises the finished audio to -14 LUFS, the level YouTube plays back at. YouTube
  only turns loud uploads down and never raises a quiet one, so an unnormalised video
  sounds quieter than everything beside it. The final render measures the whole
  voiceover first and then applies one constant gain, which avoids the audible
  breathing a single adaptive pass produces on speech.
- Keeps each complete foreground image visible over a darkened, blurred full-frame copy.
- Randomly applies zoom-in or zoom-out motion, combined with a slow pan drift in a
  random direction. Both move at a constant rate for the whole image, so the
  motion never decelerates into a visible stutter before the next cut.
- Crops on real numbers rather than whole pixels, so a slow zoom moves by a
  fraction of a pixel per frame instead of holding still and then jumping. On a
  frame-to-frame motion measurement this is the difference between 16 percent
  variation and under 3; on screen it is the difference between a zoom that
  shimmers and one that glides. Scored against a reference frame built at four
  times the delivery resolution, the picture also holds slightly more detail
  than the renderer it replaces.
- Optionally cross-dissolves between images instead of cutting. It is off by
  default; on the processor renderer it costs about three percent.
- Offers **Fast**, **Balanced** and **Best** motion quality. The motion is a
  sub-pixel crop out of a working canvas, and the size of that canvas is the
  whole trade: a larger one holds more detail and takes longer. Measured on
  one 30-second segment, and on a day of forty ten-minute videos:

  | Setting | Detail | Motion variance | Speed | A day's rendering |
  |---|---:|---:|---:|---:|
  | Fast | 0.789 | 0.6% | 2.34x | 2.8 h |
  | Balanced | 0.799 | 1.0% | 2.04x | 3.3 h |
  | Best | 0.832 | 2.6% | 1.12x | 6.0 h |
  | *(the old renderer)* | *0.828* | *16.1%* | *3.07x* | *2.2 h* |

  Those speeds were measured at 30 FPS; at the 24 FPS this delivers they are
  about a fifth quicker again.

  Detail is structural similarity to the same frame built at four times the
  delivery resolution. Balanced is the default: the crop at maximum zoom is
  exactly one delivery frame, so nothing is ever enlarged.
- Applies the supplied full-frame MOV/MP4 watermark with Screen blending for the entire video.
- Creates automatic SRT captions locally from the voiceover; captions can also be burned into the video.
- Groups settings into five sections — Media and Audio, Motion, Captions, Blanking Fill
  and Export — and shows one at a time. The left rail switches between them, so no
  setting is buried below a scroll or folded inside a collapsed panel.
- Includes a live caption editor for correcting text and timestamps, search-and-replace, adding/removing/splitting/merging rows, and previewing a selected caption.
- Updates caption text and styling over the embedded player instantly, without regenerating the video preview. Captions can be dragged to reposition and resized with the cyan corner handle or mouse wheel.
- Provides complete global caption controls for font, size, bold, text/outline/background colors, outline, shadow, box opacity, alignment, X/Y position, maximum width, words per line, and line height.
- Generates a required 60-second 1080p preview with an embedded player.
- Uses the exact previewed timeline, so the final video matches what was approved.
  The rendered preview file itself is only dropped straight into the final video
  when a render segment happens to be exactly as long as the preview; otherwise
  that stretch is re-rendered, because cutting an encoded clip to a shorter
  segment cannot be done accurately without re-encoding it anyway.
- Renders the final video in resumable 30-second segments, several at a time - as many as the machine's cores, memory and graphics encoder allow, up to six.
- Opens on the batch queue, which is the main page of the window: a table of the
  day's videos with each one's name, channel, photographs, voiceover length and
  status, the channels to filter it by, and an estimate of how long the batch will
  take and how much space it needs. **Single video** is the other half of the same
  switch at the top of the window.
- Scans a folder of channel folders and queues a whole day of videos in one click.
- Shows each video's own progress while a batch renders, with the render speed,
  the time spent, and a frame from the latest finished stretch of the video in
  progress. Pause keeps everything finished; Resume carries on from there.
- Batch-renders saved project files sequentially too.
- Keeps persistent render history with completed, failed, paused, and resumable final and batch jobs.
- Uses NVIDIA NVENC for H.264 encoding where the graphics card provides it.
- Renders motion effects, crossfades, the watermark's RGB Screen blend and burned captions on whichever graphics chip each computer was measured to run fastest: NVIDIA, AMD or Intel, integrated or not. On the RTX A4000 laptop a 20-minute video takes about 1.7 minutes instead of 6.7. Where no GPU helps, the processor produces the same frames.
- Skips caption rendering entirely when **SRT only** is selected.
- Supports **Burned only** output when captions should be embedded without creating a separate SRT file.
- Includes ten reference-matched caption presets covering bold outlined YouTube,
  newsroom, minimal, boxed, colored, documentary, upper-safe, and compact styles.
- Automatically falls back to Intel Quick Sync, NVIDIA Vulkan, and finally CPU encoding. Quick Sync comes first: the Vulkan encoder takes one encode at a time and only the processor graph's frames, and on a Quadro P1000 laptop it rendered at 0.9x realtime.
- Saves and reopens projects, including the generated timeline.

## One-time setup

No separate FFmpeg installation is required. The tool includes a compatible
FFmpeg 7.1.1 portable runtime for the Quadro P620. Keep the `Tools` and
`Shaders` folders beside the scripts.

## Start the tool

Double-click **Start Tool.bat**.

The folder is portable. Keep these files and folders together:

- `Start Tool.bat`
- `SlideshowVideoTool.ps1`
- `SlideshowEngine.psm1`
- `SlideshowAnalysis.psm1`
- `CaptionWorker.ps1`
- `SlideshowRenderWorker.ps1`
- `SlideshowBatchWorker.ps1`
- `Shaders`
- `Tools\FFmpeg-7.1.1`

## Workflow

The window opens on **Batch**, the queue of the day's videos. **Single video**, at
the top of the window beside it, makes one video at a time.

### Single video

1. Select a folder containing JPG, JPEG, PNG, or WEBP images. Only files directly inside that folder are used.
2. Select the voiceover.
3. Select the full-frame MOV or MP4 animated watermark.
4. Choose the final MP4 filename using **Save As**.
5. Adjust image timing, zoom, captions, blur, brightness, and quality if needed. Use the
   left rail to move between the five settings sections.
6. Click **Preview 60s**.
7. Review the preview in the built-in player. Until there is a preview, the space
   the player takes shows the three sources and what is still missing, and the
   most recent single videos, instead of an empty black frame.
8. Click **Render final**.

The first caption run downloads an offline multilingual speech model (about 465 MB). Interrupted downloads resume, and the model and generated captions are cached for later runs.

After captions are generated, use **Edit Captions** to correct the SRT before rendering. The editor remains open beside the main player, so text and timestamp edits can be checked while seeking or playing. Caption changes never require regenerating the 60-second preview; a burned-caption final export applies the current style and SRT during rendering.

### Batch

**Scan channels folder** queues the day's videos (below), and **+ Add video** adds
one by hand: pick its image folder, and a voiceover of the same name beside the
folder is found automatically. Type each video's name in the table, then click
**Render all**; the tool builds the projects and renders them one at a time so the
laptop is not overloaded. A video added by mistake is dropped with its **x**.

The status column says what each video still needs - a name, a folder to save in,
a voiceover or watermark that is missing, or a name another video already uses -
and the bottom of the window sums it up, so nothing is found out halfway through a
batch. The left rail lists the channels in the queue; picking one narrows the
table to it.

Selecting a video shows its own files in the panel on the right: its name, the
folder it is saved in, its photographs, voiceover and watermark, each with
**Browse**. From there **Preview 60s** opens it in Single video with the player,
the storyboard and the caption handles, and renders its first minute; the batch
then renders exactly the timeline that preview was made with. **Edit captions**
opens that video's captions in the caption editor, generating them first if they
do not exist yet, and the batch uses the corrected text.

Motion, captions, backdrop and export quality are set once, under **Applies to
every video** in the left rail, and apply to the whole queue.

Each video carries its own watermark, so one batch can mix videos that do not share
one. A scanned video takes its channel's watermark; the **Watermark for videos
added by hand** box fills in the watermark of each video added with **+ Add video**,
which keeps a batch that does share one watermark to a single browse. Every video
must end up with a watermark, and what renders is always the video's own.

While the batch renders, the table shows each video as queued, rendering (with its
own progress) or done, with **Open** beside every finished one. The panel on the
right shows the video being rendered, a frame from its latest finished stretch, the
render speed and the time spent, and the bottom of the window says when the whole
batch will finish, weighed by the length of each video. **Pause** stops it keeping
everything finished; **Resume** carries on from there. Finished videos stay in the
queue marked Done until **Clear finished**.

The queue is kept between sessions, so closing the tool does not lose the names
already typed.

The estimate before **Render all** starts from the speeds measured in this README
and settles on this computer's own speed once a batch of a few minutes or more has
finished here.

### Scanning a channels folder

**Scan channels folder** queues a day of videos across several
channels without pointing at each folder by hand. Pick the folder that holds the
channel folders; the shape it expects inside each one is:

```
Youtube Channels\
  1. Channel One\
    watermark.mov           <- one watermark video for this channel
    videos data\
      1\                    <- the images for video 1
      2\
      1.mp3                 <- the voiceover for video 1
      2.mp3
  2. Channel Two\
    ...
```

Every numbered folder that has a voiceover of the same name beside it becomes a
queued video, already carrying its channel's watermark. It is saved in that
channel's `videos data` folder, beside the day's data, so only its name is typed in
the table. The panel on the right shows the file it will write as the name is
typed. A name typed with a folder in front of it is saved there instead, and a
title's colons and question marks are turned into something Windows accepts.
Because only the contents change from day to day, tomorrow is the same scan of the
same folder; scanning again later only adds the videos not already queued.

#### Naming the videos with titles.txt

Put a `titles.txt` in the channels folder itself, beside the channel folders, and
the scan types the names in for you. One heading per channel in square brackets,
then one line per video: the number of its folder, `=`, and the title.

```
[1. Star Scope Report]
1 = Kylie Jenner's FIRST MAJOR ROLE Is Heading to Hulu... But Why?
2 = Second video's title

[2. K-Entertainment Pulse]
1 = ...
2 = ...
```

The heading may be the channel folder's full name, its number alone (`[1]`), or
its name alone (`[Star Scope Report]`); case, spaces and punctuation do not
matter. A heading may also start with `#` instead of brackets, and a title line
may use `1.`, `1)`, `1:` or `1 -` instead of `1 =`. Blank lines are ignored, and so
is a line like `2 =` with no title yet: that video is left for you to type. Save
it as UTF-8 (Notepad's default) so non-English titles come through.

Every name can still be edited before Render all. A video the file does not name
is left for you to type, and the caret waits in the first one. Whatever in the file could not be used - a heading that matches no
channel, a title for a video that was not queued, a line that is neither a
heading nor a title - is listed with the skipped items under the scan summary.
Replace the titles each day along with the rest of the day's files.

A channel that keeps its numbered folders directly in the channel folder saves
into a `Renders` folder there instead, created when the render starts - a
finished MP4 standing next to the watermark would leave the next scan unable to
tell which of the two is the watermark.

The folder may be called `videos data`, `Videos_Data` or `videos-data`; a channel
that keeps its numbered folders directly in the channel folder scans too. A
channel folder holding several videos needs `watermark` in the name of the one to
use, otherwise the choice is ambiguous and the channel is skipped. Anything that
cannot be paired - a folder with no voiceover, a voiceover with no folder, a
folder with no images - is counted in the line above the table and named in full
by the **skipped - why?** button beside it, rather than being queued
half-configured.

**Saved projects**, beside the scan button, renders existing `.svp.json` projects
as a batch.

Use **Render History** from the left navigation to inspect jobs, open outputs, remove history entries, or resume a paused final/batch render. Jobs that were active when the application closed are marked Paused on the next launch.

If a setting that affects the video changes, the final-render button is disabled until a new preview is generated.

## Quality modes

| Mode | Approximate video bitrate | Intended use |
|---|---:|---|
| Compact | 2,000 kbps | Small files with improved 1080p detail |
| Balanced | 4,000 kbps | Cleaner photographs at a moderate size |
| High | 7,000 kbps | High-quality local master |
| YouTube | 10,000 kbps | Recommended upload master with YouTube-friendly GOP settings |

All modes use H.264 video in an MP4 container. YouTube mode uses 384 kbps AAC stereo audio; the other modes use 160 kbps.

YouTube mode places a key frame every two seconds. It previously used YouTube's
"GOP of half the frame rate" note, which puts one on screen twice a second; on
slideshow content that spent roughly 60 percent of the bitrate on key frames
instead of picture detail, produced a much larger file for no visible gain, and
forced playback to decode a full 1920x1080 intra frame twice a second, which
stutters on modest laptops.

The renderer prepares each source photograph directly at the zoom working
resolution with Lanczos scaling instead of enlarging an already-created 1080p
frame. NVENC uses its P4 quality preset with spatial adaptive quantization.
Images that are too small for their fitted 1080p area are reported before the
preview: scaling can reduce additional damage, but it cannot recreate detail
that is absent from the original image.

## Installing, and keeping every computer up to date

CreatorFlow installs per user, updates itself from GitHub Releases, and appears in
Add/Remove Programs. No administrator rights are needed at any point.

### One-time setup, on the computer where the code is edited

1. Create a public GitHub repository named `creatorflow`.
2. Open `SlideshowUpdate.psm1` and set your account name:

   ```powershell
   $script:UpdateOwner = 'your-github-username'
   ```

   Until that is filled in, update checking stays completely silent — no checks,
   no errors, no prompts — so the tool is perfectly usable without it.
3. Create a token at <https://github.com/settings/tokens> with **Contents: read and
   write** on that repository, then, in the PowerShell window you publish from:

   ```powershell
   $env:GITHUB_TOKEN = 'ghp_yourtokenhere'
   ```

### Publishing the runtime, once

Before any computer can be set up over the internet, publish FFmpeg once:

```powershell
.\Publish-Release.ps1 -Version 1.0.0 -IncludeRuntime
```

That packs `Tools` to about 116 MB and uploads it under its own permanent tag,
`runtime-7.1.1`. It has its own tag rather than riding along with the newest
release because pointing installers at "latest" would break every fresh install
the moment an application-only release was published. Repeat it only when FFmpeg
itself is replaced.

### Installing on a computer

**On a computer with nothing on it**, copy `Setup.bat` across — it is about three
kilobytes — or download it from the repository, and double-click it. It fetches the
application and the runtime from GitHub and installs both. Nothing else needs to be
carried between machines.

**When the whole folder is already there**, double-click `Install.bat` instead. It
uses the local `Tools` folder and never downloads anything.

Either way the application lands in `%LOCALAPPDATA%\Programs\CreatorFlow` with Start
Menu and desktop shortcuts and an Add/Remove Programs entry. The runtime is handled
cheapest-first: an already-installed copy is kept, otherwise one sitting beside the
installer is copied, otherwise the published one is downloaded. Reinstalling is
therefore quick and never disturbs an existing FFmpeg.

### Publishing an update

Edit the code, then from the source folder:

```powershell
.\Publish-Release.ps1 -Version 1.1.0 -Notes "Fixed the audio level."
```

This stamps `VERSION`, packages the application, records its SHA-256, creates the
GitHub release, and uploads both the archive and the manifest that installed copies
read. Without a token, `-ArtifactsOnly` builds the same files in `dist\` for uploading
by hand.

### What each installation does

On start it checks for a newer release on a background thread, so a slow or absent
network never delays the window. If one exists it offers to install it, and choosing
yes downloads the archive, checks it against the published SHA-256, and hands it to a
separate updater process. **Check for Updates** in the left rail asks on demand.

The updater exists as its own process because an application cannot replace files it
currently has open. It waits for the tool to close, moves the previous version aside,
copies the new one in, and starts the tool again. If anything fails at any point the
previous version is put back, so a bad download can never leave a half-updated
installation. Failures are recorded in `%LOCALAPPDATA%\SlideshowVideoTool\update.log`.

Updates carry only the application, around 80 KB, because the 283 MB FFmpeg runtime
does not change between releases and is deliberately excluded. Settings, render
history, and the downloaded speech model live outside the installation folder and
survive both updates and uninstalls.

## Running it on another computer

Copy the whole folder and double-click **Start Tool.bat**. Nothing is installed, no
paths are hard-coded to one machine, and FFmpeg travels inside the `Tools` folder, so
the same copy runs on any Windows 10 or 11 PC with Windows PowerShell 5.1 — which is
every one of them by default.

The tool measures the machine it finds itself on rather than assuming:

| It checks | What it does with the answer |
|---|---|
| Video encoder | Probes NVIDIA NVENC, then AMD AMF, then Intel Quick Sync, then NVIDIA Vulkan, and finally falls back to CPU encoding. A refused encoder's reason is written to the diagnostic log (for NVENC, usually a driver older than FFmpeg's NVENC API). Each probe encodes a real 1920x1080 frame, because hardware encoders reject frames below a minimum size and would otherwise report themselves as missing. The chosen one is named in the top-right of the window. |
| Motion-effects processor | Measured on each machine: the processor or any OpenCL graphics chip (NVIDIA, AMD, Intel, integrated or not), whichever is fastest and draws the same picture. See **Measured per machine** below. |
| Processor cores and installed memory | Picks how many 30-second segments render at once — 1 lane on a small laptop, up to 6 on a workstation. |
| OpenCL device and lane count | Chosen by that measurement and saved per machine. Without a usable device everything runs on the processor, and its frames differ from the GPU's by about 48 dB, which no one can see. |

So it runs anywhere; what changes is how long a render takes. A machine with no
supported GPU encoder still produces the same video through `libx264`, just slower.
Roughly 8 GB of memory is the practical floor, and it will render with a single lane.

### When a render feels too slow

The stage costs were measured, not estimated, on a 10-second segment pinned to two
cores so the numbers reflect a modest laptop:

| Stage | Cost |
|---|---:|
| Watermark RGB Screen blend | **38%** |
| Animated crop and photo preparation | 29% |
| Background blur | ~0% — it runs once per photograph, not once per frame |
| Encoding, all of it | **3%** |

Encoding is the part a faster graphics card speeds up, and it is 3% of the work.
That is worth knowing before buying hardware to make renders finish sooner: this
renderer is limited by its filters, and a machine that encodes one 30-second
segment's worth of 1080p in two seconds still spends half a minute filtering it.

An earlier version offered shutter motion blur, which generated the camera move
at 48 FPS and blended three frames into each delivered one. It was measured at
47% of the entire render - more than every other stage combined - and was
removed. Camera motion is now generated once per delivered frame.

Two things that sound like they should help do not, and were measured rather than
assumed:

- **More parallel lanes on a small machine.** On a simulated dual-core laptop, two
  lanes finished 6% *slower* than one, because the lanes contend for the same two
  cores. The lane formula's conservative answer for an 8 GB laptop is correct.
- **Blurring the background more cheaply.** Blurring at a quarter resolution and
  scaling back up is three times faster at that stage, but the stage runs once per
  photograph rather than once per frame, so it saves about one second across an
  entire render.

Two things do not travel with the folder by default:

- The caption speech engine and its models, about 535 MB, live in
  `%LOCALAPPDATA%\SlideshowVideoTool\caption-engine`. A new computer downloads them once,
  so its first caption run needs an internet connection. To avoid that, copy that
  `caption-engine` folder into `Tools\caption-engine` beside the scripts before copying
  the tool — the tool prefers that location when it exists, and then captions work
  offline on any machine. Everything else already works offline immediately.
- Settings, caption caches, and paused renders live in `%LOCALAPPDATA%\SlideshowVideoTool`,
  which is per-machine. Do not copy a half-finished render to another PC and resume it
  there — start it again instead.

Saved `.svp.json` projects store full paths to the images, voiceover, and watermark. If
those sit somewhere else on the other computer, the tool asks you to point at each
missing file rather than failing.

## GPU acceleration

Current FFmpeg 8.x builds require a newer NVENC API than the final supported
Quadro P620 driver provides. The included FFmpeg 7.1.1 build uses a compatible
NVENC API, so H.264 encoding works on the P620 without downgrading the NVIDIA
driver.

On an NVIDIA card with NVENC, motion effects run on the graphics card through
OpenCL. Each photograph is prepared once on the processor (blurred background,
centred photo), uploaded once, and from then on every frame is generated on the
card: the Ken Burns crop, the joins and crossfades, the Screen blend with the
watermark, burned captions, and the conversion to BT.709 YUV. Only the finished
YUV planes come back to be encoded, packed into one gray frame. That is 3.1 MB
per frame instead of 8.3 MB of RGBA, and the processor does no colour
conversion.

The watermark is measured once per video. Get-WatermarkFootprint finds the
rectangle it ever lights up; on every channel's watermark nothing outside that
rectangle is ever non-black. It also counts the frames in one cycle. Each
segment uploads that rectangle for a single cycle and replays it from video
memory. Streaming the full 1080p watermark through every frame had cost more
than all the motion put together.

The voiceover's loudness pass and AAC encode run alongside the video segments,
so the final join only copies streams. Run after the segments, they had added
51 seconds to a 20-minute video.

Measured on an RTX A4000 laptop with real channel photographs:

| | Processor | OpenCL |
|---|---|---|
| One 30-second segment | 3.5x realtime (8 lanes) | 13x realtime (4 lanes) |
| A whole 20.3-minute video, worker end to end | 6.7 minutes (3.0x) | 1.8 minutes (11.3x) |
| Lossless difference from the processor render | | 48.3 dB PSNR, SSIM 0.997 |
| The same segment rendered 16 times under full load, with crossfades | | 16 identical videos, 720/720 frames, no repeats |

The GPU path uses at most four lanes, and one per 2 GB of video memory. Four
lanes peaked at 4.9 GB on the 8 GB card. Eight lanes overflowed it, and the
render dropped to a quarter of its speed.

NVENC can take RGB input, but it converts with BT.601, which shifts every
colour of a BT.709 video (a test red of C8 1E 1E came back as D5 2C 1A). That
is why the YUV conversion happens in the kernel.

The OpenCL kernel copies the processor graph's motion exactly, including its
cubic (a = -0.60) and its frame numbering, so a video that falls back to the
processor halfway through a batch looks the same as the rest. If a GPU render
fails partway, the render worker starts that video again on the processor by
itself, in a separate folder, so the two renderers' segments are never joined
into one video. The machine's profile then switches to the processor too.

### How fast would a Mac be?

CreatorFlow runs on Windows only. `Mac/mac-speed-test.sh` runs the same OpenCL
kernels and filter graphs on a Mac, with Apple's VideoToolbox encoder, and
prints the speeds beside the RTX A4000 laptop's. On the Mac, in Terminal:
`bash mac-speed-test.sh`. The first run compiles a small FFmpeg, because the
ready-made Mac builds checked had no OpenCL. The script holds a copy of the
graphs, so it has to be regenerated when the render pipeline changes.

### Measured per machine

The tool runs on different computers: NVIDIA, AMD or Intel graphics,
integrated or not, and four cores or sixteen. The fastest setup on each cannot
be read off a spec sheet, so each computer is measured once. Before the first
render after an update, a driver change or a hardware change, the render worker
spends about a minute on the first ten seconds of the real video (status:
"Optimizing for this PC (one time)"):

1. It renders on the processor with its usual lane count. That is the speed to
   beat and the picture to match.
2. For every OpenCL device (NVIDIA, AMD, Intel or Ryzen integrated):
   - a two-second motion test, where every frame must be present and none
     repeated;
   - a render compared with the processor's, rejected under 32 dB average or
     25 dB on any frame;
   - then 1, 2 and 4 lanes at once (1 to 4 on NVIDIA). It stops when another
     lane adds under 8 percent. On NVIDIA the card's memory is watched during
     each step, and a lane count that peaks above 80 percent of it is not used.
     A lane took about 780 MB on the A4000. On a 4 GB Quadro P1000 the old
     fixed limit of one lane per 2 GB had held it at 2 lanes, while going from
     1 to 2 had nearly doubled its speed (2.55x to 4.36x).
3. It keeps the fastest. A GPU must beat the processor by 5 percent.

The result is saved as `render-profile.json` beside the settings, tied to the
processor, every graphics adapter and its driver version, the encoder, the
FFmpeg build and the pipeline version. Each video records the setup it started
on in its resume folder, so Resume never switches renderer mid-video.
**Optimize for this PC** in the sidebar forgets the profile, and the next render
measures again.

On the RTX A4000 laptop the calibration recorded:

| | NVENC | Quick Sync |
|---|---|---|
| Processor, 8 lanes | 3.41x | 2.76x |
| Intel UHD (integrated), 1 / 2 / 4 lanes | 2.82 / 3.68 / 4.23x | 2.10 / 2.69 / 2.94x |
| RTX A4000, 1 / 2 / 4 lanes | 5.76 / 8.94 / **10.71x** | 3.56 / 4.94 / **5.59x** |

On this i7 even the integrated GPU beats the processor graph, and it does so
at a seventh of the processor time. A machine with a weaker processor gains
more. The preview follows the saved profile; until the first render has
measured the machine it uses the processor.

Two FFmpeg pitfalls this design avoids. `program_opencl` produces a frame for
every distinct timestamp across its inputs, so every input to a multi-input
kernel is first put on the same integer clock (`settb=1/fps,setpts=N`). An
earlier OpenCL compositor skipped that step, and its inputs' timestamps differed
by a rounding error, so every frame came out twice. That gave 103 repeated
frames in 382 and motion at about 17 FPS. Second, `xfade_opencl` skips ahead
when chained, so crossfades use their own kernel.

The engine also contains a Vulkan/libplacebo graph that performs the animated crop on the
graphics card, and it is not used.

It does not reproduce itself. Rendering one 30-second segment repeatedly from
identical inputs on an RTX A4000 produced a different video each time, differing by
14 to 19 dB: whole clips landed on the wrong photograph and some came out nearly
black. The processor graph rendered the same segment identically on every run, at
six lanes as well as one. A renderer that is usually right is worse than a slower
one that is always right, because nothing downstream can tell the difference until
somebody watches the finished video.

When it was set aside it measured 33.7 seconds against the processor's 34.3 on the
same photographs and lane count, two percent. That comparison was made against
the old whole-pixel `zoompan` processor graph, one day before the far heavier
sub-pixel `perspective` warp replaced it, so it no longer describes the processor
graph's cost. That is why the OpenCL path above was worth building.

Vulkan's own H.264 encoder uses the processor graph too. It only accepts frames
that are already on the graphics card, so the graph uploads each finished frame as
its last step. It is reached only when NVENC and AMF have been ruled out.

Several independent 30-second segments render simultaneously on a machine with
enough CPU and memory, up to six. An 8 GB laptop remains at one lane to avoid paging. Selecting
**SRT only** is the fastest caption mode because no caption pixels are rendered into
the video. GPU utilization still need not read 100 percent: decode, static photo
preparation, RGB Screen blending, captions, and encoding use different CPU/GPU
engines. The top-right status names both the encoder and where motion effects run.

The bundled FFmpeg build retains its original `LICENSE` and `README.txt`; FFmpeg
is free software distributed under its applicable LGPL/GPL terms.

## Files created outside the tool folder

The tool stores remembered settings, temporary previews, and the most recent error log under:

```text
%LOCALAPPDATA%\SlideshowVideoTool
```

Completed 30-second segments from a cancelled or failed final render are retained under the data folder and reused when the same job is started again. An existing final output is not replaced until the new render has completed successfully.

## Troubleshooting

If the tool reports that FFmpeg is missing, confirm that
`Tools\FFmpeg-7.1.1\ffmpeg-7.1.1-full_build\bin\ffmpeg.exe` is still present.

If rendering fails, the latest detailed FFmpeg error is saved as:

```text
%LOCALAPPDATA%\SlideshowVideoTool\last-error.log
```

The test suite can be run from PowerShell with:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Test-SlideshowEngine.ps1
```
