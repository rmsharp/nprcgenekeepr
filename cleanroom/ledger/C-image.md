# The image for batch C's container session

- image: nprc-cleanroom (Mark's tag; the tests use nprc-cleanroom:test)
- id: sha256:d6af93ca33e5517e551fee6cac99e4ae4c0cc84f94d50598217a10329dd4cd11
- tagged: 2026-11-07, session S1138, at Mark's word, with
  `docker build -t nprc-cleanroom cleanroom/container`; every build step came
  from Docker's cache, so its layers are those of nprc-cleanroom:test,
  created 2026-11-06T22:41:19Z from cleanroom/container as it is since
  e49c6cfff (Mark's ruling C17)
- replaces: sha256:529e1491fe17... (Z-image.md), the image of batches Z, A
  and B, whose /opt/cleanroom/name-hashes.txt still held bitSize's hash
- what differs from it: /opt/cleanroom/name-hashes.txt, SHA-256
  c14273b655da8777992598e25199a287d5f87d987dc731c5f82fe7e528981ace, the
  same as cleanroom/container/name-hashes.txt, without bitSize (C17)
- base and architecture: as Z-image.md
- Claude Code: 2.1.318 (Claude Code)
- R packages: /opt/cleanroom/packages.txt, 66 lines, identical to the list in
  Z-image.md
- self-check with this image, on a copy of ~/cleanroom-work/C as exported
  (bundle b55e54d7...): 5 PASS
