# Quick board and loop testing

Launch from the repository:

```powershell
.\tools\Start-Mame.ps1
# Or start a game directly on board49 (loop3):
.\tools\Start-Mame.ps1 -Stage 49
```

A direct jump to a bonus stage loads the destination loop's settings before
the first formation warning. Every jump makes all six source planets available again.

Start a game normally, then:

| Key | Action |
| --- | --- |
| F1 | Skip to the next board, stopping at 96 in Nova |
| Shift+F1 | Open/close the board selector |
| Left / Right | Choose previous/next board |
| Up / Down | Move selection24 boards forward/back |
| Enter | Queue selected board |
| Backspace or Shift+F1 | Cancel selector |

Nova has **96 boards** across four trips. The trips begin on boards 1, 25,
49 and 73. Up from 73 stops at 96. Right and Up stay there, and F1 leaves
the final Earth bonus and ending running. You can still choose an earlier
board. The launcher and direct jump requests reject boards outside 1?96.

Requests wait for live play in a regular or chance stage. A pending F1 skip
is discarded if play reaches board 96 first. The selector does not pause
the game. The original game keeps its existing 256-board developer range.

F1 during attract does nothing. `-Stage` queues the chosen board after starting
a game. Skips do not award unfinished-wave points. Existing scores, lives,
selected player, power-up and per-life orb counter are preserved. New regular
waves initialize their native orb request and actual enemy population.

`-NoDeveloperControls` launches without these shortcuts. F1 is available
through this project launcher, not by opening MAME independently. The normal
installed ROM remains standalone and contains no keyboard or Lua dependency.

The helper substitutes one RST10 table-word read for active states7/17 with
native0DBA, then leaves initialization/cleanup to the game. Other readers,
including integrity checks, receive native bytes. Explicit selection seeds
`9609/960B` and reconstructs the rank at `960A` from the chosen board.
Nova caps rank at 17 across loop boundaries. Explicit jumps clear the
rollover bit while preserving the player's streak and DIP settings.

`python tools/test_developer_controls.py` tests the selector, F1 and jump
requests through the last bonus. A separate RAM fixture tests the full
eight-bit counter and rollover independently of the selectable range.
