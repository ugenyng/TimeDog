# Changelog

## 1.1.0

First public version. Changes since the private 1.0:

### Added

- English interface next to the Russian one. TimeDog follows the system language.
- App icon and menu bar icon.
- You can change the project of a running session.
- Deleting a session or a project asks for a second click.
- A message in the footer when data cannot be read or saved.
- Unit tests for timing, start adjustment and storage.

### Fixed

- A damaged data file is kept under a new name. Before, the next save replaced it.
- Data is written atomically, so a crash during a save cannot damage the file.
- The start time can no longer move into the future, which gave sessions a negative length.
- A session that crosses midnight counts toward both days.
- The overview includes the running session, so the bars add up to the total.
- The timeline grows for work before 8:00 or after 23:00.
- Return in the "New project" field adds the project and no longer starts the timer.
- Text stays readable when macOS uses the light appearance.
- A long list of projects scrolls.
