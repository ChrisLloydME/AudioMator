# AudioMator Test Fixtures

These files are intentionally committed for TagLib read/write integration tests.

- `Audio/` contains small audio samples used as immutable source fixtures: mp3, m4a, flac, aac, ogg, and wav. Integration tests cover structured reads, raw metadata inspection, metadata/track-disc round trips, and erase behavior across these files. The committed fixture set does not currently include aiff or opus samples.
- `Artwork/testCover.jpg` is a metadata-stripped JPEG generated from the local test cover with `jpegtran -copy none`.
- `MetadataExchange/` contains TXT/CSV metadata import fixtures and duplicated FLAC files used to verify row-to-file matching.

Tests must copy audio files to a temporary directory before writing tags. Do not mutate these fixture files in place.


The `unknownSampleCountOneSecond.flac` fixture is one second of a 997 Hz,
44.1 kHz mono sine wave generated with FFmpeg's `sine` source. The FLAC
muxer wrote to stdout, leaving the STREAMINFO count at zero. The
`unknownSampleCountOneSecond.oga` fixture remuxes the same frames with
`-map 0:a -c:a copy -f ogg`. Both decode to 44,100 samples.
