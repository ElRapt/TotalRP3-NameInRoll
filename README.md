# Total RP 3: RP Name in Roll

## About

An unofficial module for [Total RP 3](https://github.com/Total-RP/Total-RP-3), designed to enhance immersion by replacing out-of-character (OOC) names in `/roll` messages with the character's in-character (IC) roleplay name and profile color. This makes roll outcomes easier to read and better integrated into the roleplay context.

## Features

This addon hooks into the `/roll` system and:

- Detects roll messages (e.g. `Zinnieth rolls 42 (1-100)`) in chat.
- Matches the name in the message with the unit in your group or raid.
- Queries Total RP 3 for the IC name from the unit’s currently active profile.
- Replaces the original OOC name with the IC name.
- Applies the character's TRP3 display color to the name for added readability and immersion.

## Contributing

If you'd like to contribute, report issues, or suggest improvements, feel free to fork the project and submit a pull request on the GitHub repository. Make sure to test your changes thoroughly.

## License

This project is provided as-is under the [MIT License](https://opensource.org/licenses/MIT).

## Development and packaging

Run the chat-filter regression tests with Lua 5.1:

    lua5.1 tests/roll_filter.lua

Build an installable ZIP under `dist/` with `bash scripts/package.sh`.
GitHub Actions runs the same tests and uploads the ZIP on pull requests, pushes
to main, manual runs and version tags such as `v0.1.4`. A version tag must match the
version declared in the TOC.

## Publishing to CurseForge

1. Generate a [CurseForge Authors upload token](https://support.curseforge.com/support/solutions/articles/9000197321)
   with access to Name in Roll (project `1292114`). Save it directly as
   `CURSEFORGE_API_TOKEN` under **Settings → Secrets and variables → Actions**
   in this repository. Do not commit the token.
2. Update the TOC version, merge to `main`, then create and push a new matching
   `vX.Y.Z` tag. Use an annotated tag to supply the CurseForge changelog:

       git tag -a v0.1.4 -m "Fix roll routing across chat tabs."
       git push origin refs/tags/v0.1.4

The tag build runs the regular tests, packages the ZIP, and submits that exact
file to CurseForge with the Retail version from the TOC and Total RP 3 as a
required dependency. A successful upload is a submission, not confirmation that
CurseForge review is complete. Pull requests, branch pushes and manual runs
never publish. Existing-tag updates do not publish either. Without the secret the tag run still produces a ZIP but skips
publishing. An Actions rerun also skips publishing to avoid duplicates. If a
submission fails or times out, check CurseForge Authors before uploading the
artifact manually; do not delete and recreate a tag to retry.

