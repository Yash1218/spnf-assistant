# Video learning library

Learn now has Articles and Videos tabs. Videos and JPEG previews are bundled in
`app/assets/videos/`, so playback needs no server, account or connection. This
adds about 49 MB to the app before packaging. The original uploads remain in
`assets/videos/`.

The catalogue is `app/lib/models/video_lesson.dart`. Titles and descriptions
are available in Marathi and English; changing the UI language does not dub or
translate the original video audio. Descriptions identify the visible topic;
they do not add preparation quantities or claim independent verification.

| Original WhatsApp filename | Bundled lesson |
| --- | --- |
| 2026-09-24 at 08.09.39.mp4 | jeevamrut-intro |
| 2026-09-24 at 08.09.40.mp4 | beejamrut-intro |
| 2026-09-26 at 17.09.01.mp4 | beejamrut-preparation |
| 2026-09-26 at 17.09.02.mp4 | mulching |
| 2026-09-26 at 17.09.03 (1).mp4 | wafsa |
| 2026-09-26 at 17.09.03.mp4 | jeevamrut-preparation |

The Wafsa-labelled clip includes other input-preparation visuals. Its intended
topic needs confirmation before renaming it Ghanajeevamrut. No separate clearly
identified Ghanajeevamrut video was found among the six supplied files.

The player uses Flutter's video_player package. It initializes only on opening
a lesson, preserves aspect ratio, provides play/pause, replay, 10-second jumps
and scrubbing, pauses on backgrounding and when opening a related article, and
disposes its controller on exit. Errors offer retry. Source-backed related
articles remain available separately. Original video frames/audio are unchanged;
only preview JPEGs have black letterboxing trimmed.

Validation: Flutter analysis and tests plus a release APK build. Playback and
audio still need an Android device check; widget tests do not emulate the codec.

## v0.3.1

Removed the silent 46-second Jeevamrut intro and 51-second Beejamrut intro
from the catalogue and app bundle at the user's request. Four videos remain.
Original uploads are retained in the root assets folder.

## v0.3.2

The four retained videos have a landscape picture inside a portrait frame.
The player now defaults to a 16:9 zoom that fills the view with that picture;
users can switch to the original frame. Fullscreen requests landscape, preserves
the same controller and playback position, and restores system UI/orientation
on exit. Tap the fullscreen picture to show/hide overlaid controls. Controls
include play/pause/replay, seeking, ten-second jumps, mute and a volume slider.
