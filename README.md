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
version declared in the TOC. Publishing to CurseForge is a separate manual step.
