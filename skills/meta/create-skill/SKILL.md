---
name: create-skill
description: Turn a video into a skill. Pull an Instagram reel or YouTube video, transcribe it, extract the repeatable method it teaches, then create a new skill or update an existing one in this library. Use when someone says "make a skill from this video", "watch this and write a skill", or a talk, tutorial or reel contains a workflow worth keeping.
---

# Create Skill From a Video

A video is a source, not the product. The deliverable is a skill that stands alone: someone who never watches the video should be able to run it. That means a real transcript, a named method, and the same shape as every other skill here — checks, evidence, fixes, and a definition of done.

## Ground rules

- Transcribe before writing. Never build a skill from a title, thumbnail, chapter list or comment-section summary.
- The video's claims stay the author's. Keep their numbers, thresholds and terminology, but do not name the video, its author or timestamps in the finished skill: it must read as a standalone method.
- Do not invent steps the video does not teach. A gap is a gap: mark it `[GAP: <what is not covered>]`.
- One skill, one job. If the video teaches three unrelated things, write three skills or drop the weakest one.
- Distil, do not dump. A 40-minute talk usually yields 6-12 checks, not a transcript with headers.
- Respect the source: distilled summaries are fine; do not republish a paid course as a skill.

## Step 0 - Install the tools (once)

`yt-dlp` pulls the media, `ffmpeg` extracts audio, `whisper.cpp` transcribes when there are no captions.

| OS | Install |
|----|---------|
| Windows | `scoop install yt-dlp ffmpeg whisper-cpp` |
| Windows | `winget install --id yt-dlp.yt-dlp -e` (yt-dlp only) |
| macOS | `brew install yt-dlp ffmpeg whisper-cpp` |
| Linux | `pipx install yt-dlp` then `apt install ffmpeg`; build `whisper.cpp` from source |

Verify with `yt-dlp --version` and `ffmpeg -version`. Keep it current: `scoop update yt-dlp`, `brew upgrade yt-dlp`, or `yt-dlp -U` for the pip install. Sites change weekly and an old build is the usual cause of a failed pull.

yt-dlp wants a JavaScript runtime for YouTube. It looks for `deno` by default; `node` works too, so pass `--js-runtimes node` if you see the "no supported JavaScript runtime" warning.

### yt-dlp usage you will actually need

```bash
# the whole video, best quality
yt-dlp -o "%(uploader)s/%(id)s.%(ext)s" "URL"

# audio only, ready for transcription
yt-dlp -x --audio-format mp3 "URL"

# metadata only, no download
yt-dlp --print "%(title)s | %(duration)s | %(uploader)s" "URL"

# several URLs at once
yt-dlp -a urls.txt
```

### Instagram specifics

Public posts and reels usually resolve without cookies. On `login required`, `rate-limit reached` or an empty media list, borrow a session with `--cookies-from-browser chrome` (or `edge`/`firefox`) or pass an exported `cookies.txt` with `--cookies`; close Chrome first, because app-bound cookie encryption (Chrome 127+) blocks yt-dlp, while Firefox usually works as-is. Carousels arrive as several entries, so add `%(playlist_index)s` to the output template so the parts do not collide. yt-dlp often reports `duration: NA` for Instagram, so read the real length from `ffprobe`. Pull only the post you were given; never crawl an account.

## Step 1 - Fetch the transcript

Try the cheapest route first and stop as soon as you have clean text.

| Route | When | Cost |
|-------|------|------|
| 1. Native captions | YouTube, most uploads, manual or auto | free, seconds |
| 2. Local whisper.cpp | Instagram, or YouTube with no usable captions | free, one model download |
| 3. Cloud ASR | No local setup, or non-English audio quality matters | a few cents per video, needs a key |

### Route 1 - captions

```bash
yt-dlp --skip-download --write-subs --write-auto-subs \
  --sub-langs "en" --sub-format "vtt/srt/best" \
  -o "%(id)s.%(ext)s" "URL"
```

- Ask for the exact language. A trailing wildcard (`en.*`) also matches translated tracks such as `en-de`, which is a good way to collect HTTP 429s.
- Auto-captions repeat the previous line on every cue. Collapse the `.vtt` into plain text before reading it: strip cue numbers and timestamps, drop consecutive duplicate lines, then join into paragraphs of 5-8 lines.
- If captions come back empty, treat the video as uncaptioned and go to Route 2.

### Route 2 - whisper.cpp locally

```bash
# one model, pick by accuracy vs. size
curl -L --continue-at - -o ggml-base.en.bin \
  https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.en.bin

ffmpeg -y -i source.mp4 -vn -ac 1 -ar 16000 -c:a pcm_s16le source.wav
whisper-cli -m ggml-base.en.bin -f source.wav -otxt -of transcript
```

- `ggml-base.en.bin` is ~148 MB and fine for English talking heads. Use `ggml-small.en.bin` (~466 MB) when the audio is noisy or has jargon; use the non-`.en` model for other languages.
- The binary is `whisper-cli` on recent builds and `main` on older ones. If the command is missing, check what the package installed with `Get-Command whisper*` (Windows) or `which whisper*`.
- Whisper invents punctuation and can hallucinate a sentence during silence. Skim for repeated filler loops at the end of the file and delete them.

### Route 3 - cloud ASR

```bash
curl https://api.openai.com/v1/audio/transcriptions \
  -H "Authorization: Bearer $OPENAI_API_KEY" \
  -F file=@source.mp3 -F model=whisper-1 -F response_format=verbose_json
```

Groq's `whisper-large-v3-turbo` is cheaper and faster at `https://api.groq.com/openai/v1/audio/transcriptions`; both cap uploads around 25 MB, so transcribe long videos in chunks.

Save the transcript next to the skill being produced (`transcripts/<id>.txt`) with the source URL and duration in the first line. Every claim you carry into the skill must be traceable back to it.

## Step 2 - Read it as an author, not a viewer

Mark up the transcript before drafting:

1. **The promise** - one sentence on what the video claims you will be able to do. If it cannot be tested, the skill cannot either.
2. **The method** - the numbered steps or rules, in the author's order. Keep timestamps in your notes for traceability; they do not go into the skill.
3. **Hard numbers** - thresholds, ratios, durations, sizes, counts. These are the most valuable part and the easiest to lose.
4. **Failure modes** - what the author says goes wrong, and what the fix is. These become the "Common failure" column.
5. **Code or config** - keep snippets that are portable; drop editor-specific or platform-specific trivia with no transferable rule.
6. **Opinion vs. claim** - label taste as taste. Do not promote "I like 300ms" into a rule.

If the video yields fewer than about four transferable checks, stop and report that it is too thin for a skill. A weak skill dilutes the library more than a missing one.

## Step 3 - New skill or update?

Run `./install.sh --list` (or `.\install.ps1 -List`) first. Read the closest existing `SKILL.md` before writing anything.

| Situation | Action |
|-----------|--------|
| Topic overlaps an existing skill | Update that skill: add the missing checks, sharpen a rule, extend its Verify section |
| Topic is adjacent but the workflow differs | New skill, and link the sibling in one line instead of restating it |
| Topic opens a new domain | New category folder, e.g. `skills/game-design/<name>/` |
| Same advice, newer wording | No change. Say so and stop |

Never fork a near-duplicate. Two skills that disagree on the same rule are worse than one that is slightly behind.

## Step 4 - Write the SKILL.md

Same shape as the rest of the library:

```markdown
---
name: <kebab-case>
description: <one line: what it audits or builds, the checks it covers, and when to use it>
---

# <Title>

<Why this matters, two or three sentences, no throat-clearing.>

## Ground rules
- <Non-negotiables and things to ask before changing>

## Step 1 - <Map the work>
## Step 2 - <The N checks>
| # | Check | Passing looks like | Common failure |

## Step 3 - Implement
<Code, patterns, and the reasoning behind each fix.>

## Step 4 - Verify
- <How to prove each check passes>

## Output
<A fixed report/result block, fenced.>

## Definition of done
<One paragraph: when this skill stops working.>
```

Rules that keep it shippable:

- The `description` is a single line. The installers parse it with a one-line regex and quote it into YAML, TOML, and prompt files; a line break silently truncates it.
- Body 100-220 lines. Aim for 6-12 checks; split the skill if it grows past that. The library runs 96-221 lines, so 220 is the ceiling, not a target.
- Every check needs observable evidence (a `file:line`, a URL plus status, a screenshot) and a concrete fix.
- Write imperative, second person. No "we believe", no vendor names in the rules. Use `[PLACEHOLDER: legal entity]` style tokens instead of inventing facts.
- Keep borrowed numbers and thresholds, but strip the video name, author and timestamps from the skill: a reader who never saw the source must still be able to run it.

## Step 5 - Register it

Skills live in a category folder: `skills/<category>/<name>/SKILL.md`. Use an existing category (`launch`, `ui-ux`, `game-design`, `meta`) when the topic fits; open a new one only for a genuinely new domain, and add it to the README tree.

| File | Change |
|------|--------|
| `skills/<category>/<name>/SKILL.md` | The new file |
| `skills.manifest` | One line: `<category>/<name>`, plus `requires=` or `status=draft` when they apply. Both installers read this file, locally and over `curl \| bash`, so no script edit is needed |
| `README.md` | Row in "Skills available today" with its category, entry in the `skills/` tree, prune "What's coming" if the topic landed |

## Step 6 - Verify

```bash
./install.sh --list                      # name and description render
./install.sh --tool all --dry-run        # every path resolves
```

```powershell
.\install.ps1 -List
.\install.ps1 -Tool all -DryRun
```

Then read the generated file for one tool (for example the Codex prompt or Cursor rule) and confirm the frontmatter was stripped and the body survived intact. Finally, ask the skill to run against a trivial target with no video context: if it cannot start without the transcript, the skill is not standalone yet.

## Output

```
## Skill from video - <title or URL> - <date>

Source    <url> (<duration>, <uploader>)
Transcript <captions | whisper.cpp <model> | cloud> -> <path>
Skills    created: <name>   updated: <name>

### Distilled
- <check/rule> (video 3:12)
- <number/threshold> (video 8:40)

### Dropped
- <what the video covered that is not transferable, and why>

### Gaps for a human
- [ ] <claim that needs a source or a test>
```

## Definition of done

The transcript is on disk with its source and duration. The skill is listed in `skills.manifest` and appears in `--list` with a `requires:` line if it shells out. Every number and rule in it traces to a timestamp in that transcript. `--tool all --dry-run` passes, and the generated prompt for one real tool reads correctly. No existing skill was forked to avoid a merge.
