# Quick board and loop testing

Launch from the repository:

```powershell
.\tools\Start-Mame.ps1
# Or start a game directly on board49 (loop3):
.\tools\Start-Mame.ps1 -Stage 49
```

Start a game normally, then:

| Key | Action |
| --- | --- |
| F1 | Skip the current board |
| Shift+F1 | Open/close the board selector |
| Left / Right | Choose previous/next board |
| Up / Down | Move selection24 boards forward/back |
| Enter | Queue selected board |
| Backspace or Shift+F1 | Cancel selector |

Boards are numbered1..256, including chance stages4,8,12,... . A route loop
contains24 boards, so25 starts loop2 and49 starts loop3. Requests wait until
the player is live in a regular or chance stage; no interruption of a death,
planet approach or results payout. The selector does not pause the game.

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
Nova caps rank at 17 across loop boundaries. Explicit jumps into boards
1-256 clear the rollover bit while preserving the player's streak. F1
advances normally. Neither operation changes the DIP.
`tools/test_developer_controls.py` checks the 256 numbered boards and
24 further stages after rollover, and exercises upper-loop,
chance/regular and wrap-boundary jumps. These are declared emulator developer
fixtures, not evidence of normal progression or hardware behavior.
