# Changelog

## [0.10.1]

- On a color screen, the marks of the board are in color, on every board style: the last move, the piece picked and where it can go, a king in check, arrows and circles, the stars of Learn chess, and the inaccuracies, mistakes and blunders of a review and its chart. By @Kile in #8, tested on a Kindle Colorsoft.
- On a color screen, the time at the bottom and the clocks of a game no longer leave their old digits under the new ones, and a page closed over the board leaves less of itself behind. Also by @Kile in #8.

## [0.10.0]

- Zen mode in games, a new option of the board, off by default: only the board, with the last move marked, and the clocks. A tap outside the board shows the rest, and another one, or your next move, hides it, without redrawing the board. A draw or a takeback offered, a move to confirm, a lost connection and check still show, and the end of the game brings everything back. In games on Lichess, correspondence and offline games. Asked for by @dejalavidavolar in #1.
- In a live game with a clock, the plates keep the last move, whose turn it is and a draw or takeback offered. They were lost at each update of the clock, up to 10 seconds after they showed.
- Mark the last move in games, a new option of the board, off by default: the square the piece left gets its corners and the one it reached a frame, as in the review, in games on Lichess, correspondence and offline games. Asked for by @laurolima in #5.
- The frame of the last move goes under the piece. With the piece sets as large as the square, such as Cburnett and Merida, it cut the edges of the larger pieces, in the review, commented chapters and broadcasts. Also from @laurolima in #5.

## [0.9.0]

- Chinese, in traditional characters as used in Taiwan, for every text of the plugin, Learn chess and the names of the practice lessons, by Masaki (@masaki12214) in #7. Any Chinese setting of KOReader uses it. The texts of the practice chapters stay in English.
- A game against Stockfish, continued later, comes back against Stockfish at its level. Before, it came back against the small engine, at level 1 from level 5 up. Found by Lauro de Lima (@laurolima) in #6.
- On a Kindle, a live game or a running clock left without a touch for longer than KOReader's auto suspend time (15 minutes unless changed) no longer makes its auto suspend spin in a loop that could freeze the e-reader when it went to sleep. The loop is a bug in KOReader, already fixed for its next version.

## [0.8.0]

- Boards in color on color e-ink screens: Wood, Green and Blue, with colors made lighter and of a stronger hue than on Lichess, since color e-ink washes them out. On a color screen, Wood is the board of whoever never chose a style; a style you chose stays, gray or not. On a black and white screen they show in the list in gray, as they would only repeat Plain there. If color is turned off in KOReader, a colored board is drawn plain until it is turned on again.

## [0.7.2]

- The analysis by the plugin's Stockfish marks far fewer good moves as mistakes. Each move is now judged against the best move of its own position, since the engine on the e-reader favors the side to move, and comparing the position before a move with the one after it made almost every move look like a loss, opening moves included. On 6 games compared with the analysis of Lichess, the moves marked by mistake went from 66 to 15.
- The same game always gets the same marks: every position is searched to the same depth, in place of a fixed time for each.
- Analysis depth: Quick, Normal or Deep, each with about how long a game takes, chosen in the settings, in the offline menu and where the analysis is offered at the end of a game. A deeper analysis makes fewer mistakes and takes longer.
- Beside each player, the pieces that side has more than the other and "+n" for the side ahead, as on Lichess: in games on Lichess, correspondence, offline games, the review and broadcasts. With the same material nothing shows.
- Computer's time, in the offline menu: Normal, Long (5 s) or Very long (15 s) for each move of the strongest level, which plays better with more time. While it thinks for long, its plate says so and the buttons that do nothing meanwhile are drawn in gray. A move with no other choice is played at once.

## [0.7.1]

- Position analysis: when Lichess has no evaluation of the position, a button analyzes it with the plugin's Stockfish for a few seconds, and shows the evaluation and the best line marked as the plugin's engine. In the offline part, the editor has the analysis too, with only the plugin's engine, where it runs.

## [0.7.0]

- New look for every screen: black bands for the titles, white cards on a light gray ground, buttons in pills, Yes/No switches, a piece in a circle on the rows, and icons on the buttons of the board. The settings show the board style and the piece set chosen.
- The board sits in a black frame with the coordinates, always shown in the review, practice, studies and the editor. The players are plates with the side's piece, their clock in a pill and what is going on: the opponent's last move, a draw offered, the opponent gone, reconnecting, check, a hint. The line of text under the board is gone, so the board is larger.
- While playing, only the piece picked is marked, with the same dot on every square it can go to; the last move is marked only where a game is read (the review, commented chapters, broadcasts), with corners where it came from and a frame where it went. Arrows and circles have a white edge.
- Questions are cards over the screen, the choice of the promotion rises from the foot, and short notices are a black pill. A question of the game, such as confirming a move or a draw offered, takes the bar as two pills.
- The bar of a game on Lichess stays the same while you play: Back, Draw (Abort before the second move), Resign and More.
- The review shows the players and the result in a band, a bar of the evaluation beside the board, and a card for each move: which move it is and who analyzed it, the move with its judgment, the better move and the evaluation. In a broadcast the card has the clocks.
- Cards over the board when a game ends (with the king of the winner and, in a rated game, how much the rating moved), when a puzzle is solved (with the puzzles solved at the first try in a row) and when a chapter is solved.
- The texts of practice and studies have a heading with the study and the chapter, and a tap reads them whole, in place of the Read button. Commented games have Previous, Next, Comment and Chapter.
- The profile opens under a band with the player, the ratings in cards with their recent progress, Challenge and Follow side by side. The rating chart has periods: 1 month, 3 months, 1 year and all.
- The chess clock is two cards, black for the side to move, with pill buttons. The editor has its palette of pieces under the board.
- Studies has Search studies, with the keyboard of KOReader, and Popular studies: each lists studies with their author and likes, More studies brings the next ones, and any of them opens and can be kept like the others. Names lose the emoji the e-reader cannot draw.
- While the plugin is open, the sleep screen shows the game on the screen, or the one waiting for your turn, under a band that says the e-reader is resting.
- A game on Lichess no longer stops getting the opponent's moves when the connection dies without a word, as when the Wi-Fi of the e-reader dozes: Lichess keeps a game alive with an empty line every 7 seconds, and after 20 seconds of nothing the plugin connects again, showing Reconnecting. Before, the moves only came back after leaving the game and opening it again. The list of games and challenges does the same.
- After a full refresh, the next update waits for it to end, so a tap right after a flash no longer leaves part of the screen white on a Kindle.
- The chess clock marks the time control used last with "Last used" instead of a check mark.
- The offline menu opens at once the first time: the check that Stockfish runs on the device starts in the background when the plugin opens.
- In an offline game the bar of buttons stays the same while you play, so a move does not redraw it; a hint while the computer thinks, or undo with nothing to take back, does nothing.
- The offline opponent is Stockfish, with 8 levels like the computer of Lichess, from a beginner to the full engine. Where it does not run, the small engine plays with its 4 levels as before, and if Stockfish stops in the middle of a game the small engine goes on at the closest level, saying so. A game in progress keeps the engine it started with.
- Hints come from Stockfish too, in the offline game and in practice, much stronger than the small engine's.
- Practice has its last 8 chapters, long endgames of rook or queen to hold the draw or equalize for 7 to 30 moves, judged move by move by Stockfish on the device as the Lichess app judges them. They show only where Stockfish runs.

## [0.6.0]

- The plugin checks once, the first time it needs Stockfish, that it runs on the device (about half a second on a Kindle), and keeps the small engine where it does not, as on e-readers where the binary cannot run. An engine that stops in the middle of an analysis is noticed at once.
- Review at the end of a Lichess game: a game that ends with its board open shows a card with the result and Review the game first, and the bar of a finished game has Review. A game the site analyzed opens on its summary; one it did not offers the plugin's engine, with how long it takes, and an option to always analyze at the end of the game, which goes off again from More of the review. The analysis shows its progress as a bar, and every move it judged carries the tag "plugin's engine".
- The review tells about each move in a panel under the board: the move with the sign of Lichess (??, ?, ?!) and its judgment, the better move with an arrow on the board, and the evaluation in words ("white mates in 2", "black +1.5"). Games analyzed by Lichess get the arrow too.
- Moves are written with the pieces as symbols, the same in every language: in the review, the list of moves, the most played moves and under every board.
- The board of a review always shows the coordinates, since its moves and the better ones name squares.
- After the analysis of an offline game by Stockfish, its summary opens first, as at the end of a Lichess game, with your side marked.
- A change of the whole board (a game arriving right after its board opened, the card at the end, the board turned) now refreshes with a flash. Without it, on the Kindle the bar of buttons could stay blank until the next flash.
- The summary of an analysis has a chart of the evaluation, a tap away from each move, says whose analysis it is, marks your side, and has My first mistake, which goes to your first mistake or blunder. The accuracy of each phase moved to the rows of the phases.
- Stockfish on the device: the plugin carries Stockfish 11 built for the Kindle, at the lowest priority so the screen keeps answering. The analysis of a game played without internet uses it, judging every move as Lichess does (inaccuracies, mistakes and blunders, average loss and accuracy, in a summary under More); and a Lichess game the site did not analyze can be analyzed by it from More, the review saying it is the plugin's analysis, not Lichess's.
- The summary of an offline game analyzed by the small engine no longer offers a summary page it did not have, which closed the review with an error.
- Studies, in the online part: your studies (private ones too with the optional permission `study:read`, which the link for creating a token now marks, since it only reads), another player's, also from their profile, or one by its address or code. A study is kept on the device, downloaded in the background, to read without internet: a chapter as a commented game, with its comments and arrows, and an interactive chapter as a guided one, with the author's comments on wrong moves. Navigating the variations comes later.

## [0.5.0]

- Broadcasts, in the online part: the over-the-board tournaments Lichess relays, live, coming and finished, with search; each tournament with its rounds and standings; a round with its games, kept up to date; and a game with the clocks of both players that follows the moves while it is played. A tournament can be kept on the device, downloaded in the background, to see with no network; a download cut short resumes with what is missing.
- Every request to Lichess names the plugin and the address of its repository in its User-Agent.
- The plugin presents itself as chess on e-ink, offline and on Lichess, instead of a Lichess client: in its description, the line under its name on the first screen, the About page, the README, the banner, the social preview and the sleep screen cover, which now show the first screen beside a game.
- Analysis of a game played without internet, against the engine or between two people: once it is over, Analyze goes through the moves with the engine of the plugin, showing its progress and with a way to cancel, and opens the review with the clear mistakes and blunders marked, the better move named and the evaluation of each move, as in the review of a Lichess game. Against the engine only your moves are looked at. The engine is small, so only clear mistakes are marked.
- Puzzles by opening, in the puzzles menu: the openings Lichess has puzzles of, most puzzles first, each family with its variations, and the last ones you opened on top. Like a theme, each keeps its puzzles on the device to solve without internet.
- Chess960: without internet, in the offline menu, from a position drawn or typed by its number, against the engine or between two people; and on Lichess, with Play Chess960 beside the rated option, for finding an opponent, challenges and the computer, accepting challenges, correspondence games kept offline and reviewing past games, with its rating in the profile. Castling is tapped on the rook.
- Four more piece sets, chosen for e-ink: Chessnut, MPChess, Kiwen Suwi and Shapes.
- Always promote to a queen, an option beside the look of the board, for games; lessons, practice and puzzles still ask.
- Bring preferences from Lichess, in Settings: promoting to a queen, coordinates, confirming moves and the piece set, copied from the site with the optional permission `preference:read`, which the link for creating a token now marks, since it only reads.
- Block a player from their profile, after a confirmation, and unblock them there too.
- Profiles have the recent activity by day, your private notes about the player (read and written on the device), the FIDE player when the account is linked to one, and the Puzzle Storm records. The players menu has the rankings: the top 10 of each rating.
- The analysis of a position, in the review and in the editor, also offers the most played moves in games of masters and in your own games, with the color you played.
- In the review of a game the site analyzed, More has a summary: the accuracy of each player, their inaccuracies, mistakes and blunders and the average centipawn loss, with the moves where the middlegame and the endgame begin, which the review and the list of moves also mark.
- Puzzle history, in the puzzles menu: the puzzles you tried, the last first, with their rating, when and whether you solved them, and earlier ones a tap away. Any of them opens to be solved again.
- Practice, in the offline menu: the practice lessons of Lichess, 308 of the 316 chapters in all 32 studies of checkmates, tactics and pawn and rook endgames. 165 are played against the engine until you mate, mate in so many moves or promote; 103 ask for an advantage or an equal position in so many moves, judged as the Lichess app judges them, with moves worked out with Stockfish beforehand, so no internet and no strong engine are needed; 3 ask you to hold the draw in king and pawn against king, judged exactly; 36 are guided, with the author's moves to find, comments, hints and the solution; and one is a commented game. The texts are in the three languages, translated from the English of Lichess, and the progress is kept.

## [0.4.0]

- The list of moves starts with the name of the opening, from the list Lichess publishes, kept in the plugin so it works without internet: in the game against the engine, between two people and in the review. In a Lichess game it shows once the game is over, since Lichess does not show it to the players while they play.
- Correspondence games without internet: the games you have on Lichess stay on the device each time the list of games comes, and the offline menu shows them, your turn first. On your turn you can make a move with the Wi-Fi off, and take it back until it is sent. It goes to Lichess the next time you play online, or at once if the online part is open, only if the game is still in the position where you made it; if not, you are told it was not sent.
- 5000 puzzles come with the plugin, from the open Lichess puzzle database, for playing with no account and no internet: in the offline menu, at five levels of difficulty and with the color to play, going on from where you stopped. Their results do not go to Lichess. The release also has packages with 20000 and 50000 puzzles.
- A position editor, in the offline menu: put and take away pieces from a palette, choose the side to move and the castling, start from the usual position or an empty board, or paste a FEN. Done checks that the position can be played, says why when it cannot, and offers to play from it against the engine or between two people, with or without a clock, or to ask Lichess about it when the online part is open. The position is kept for the next time, and a game from it is continued later like any other.
- Learn chess, in the offline menu: the 18 stages of the official Lichess app for beginners, from how each piece moves to castling, en passant, stalemate and piece value, 110 levels with stars to collect, the opponent's moves and the same scores and stars as the site, with the texts of the app in the three languages and the progress kept.
- An optional clock in the game between two people, from 3+2 to 30+20: it starts with black's time after white's first move, adds the increment after each move, can be paused, keeps its time when the game is continued later and ends the game on time, a draw if the other side cannot give mate.
- A chess clock for a game on a real board, in the offline menu: the screen in two halves, the top one turned round for the player across, the side to move shown inverted, with the moves counted, pause and restart. It keeps the device awake while it runs and pauses when the device sleeps.
- Coordinate training, in the offline menu: tap the square named, or name the square marked, in 30 seconds or with no limit, from either side, with your best score kept. The board has no coordinates while training, and the clock waits while the device sleeps.
- Puzzles have a difficulty, from easiest to hardest compared with your puzzle rating, and a color to play, both in the puzzles menu. The puzzles kept for offline stay until a new batch chosen that way arrives, so a change made without internet still leaves puzzles to solve.

## [0.3.0]

- In a game without internet: choose your color, undo your last move and ask for a hint, which marks the best move found and plays it with a tap.
- A list of the moves of the game, two to a row, in the offline game, in the online game and in the review, where a tap on a move goes to it.
- The challenges you sent and nobody answered yet, rematches included, beside the ones you received, and each one can be canceled.
- A player who is not signed in on Lichess is called anonymous instead of a question mark.
- A game between two people on the same device, taking turns, with undo, the list of moves and a button to turn the board.
- Review mistakes: the puzzles you missed in the last 30 days, on the plugin or on the site, kept to solve without internet too.
- Challenges answered while the device slept no longer stay in the list after it wakes up.
- On the bar of a game, a white player without a name no longer shows the name of black.
- The Ink Knight cover on the sleep screen while the plugin is open.
- The token page in Portuguese no longer names the Kindle, like the other languages, since the plugin runs on other e-readers too.
- The screen with the QR code for the token says the address can also be typed in any browser, and the buttons no longer assume a phone: **Paste from another device** and **Done: paste the token**.
- During a game with a clock, the power button puts the device to sleep again. Before, it did nothing until the game screen closed, and a crash in the middle of a game could leave the device unable to sleep.
- Nothing is drawn over the sleep screen: the clocks, notices, the network and the engine wait until the device wakes up.
- Every screen opens in portrait and ignores rotation, including the online part, the rating chart and the token screens, and the previous rotation comes back on closing, also when a screen fails to open.
- After a few changes without one, the pages flash once to clear what e-ink leaves behind, and the board and the plugin itself open with a flash.
- The Back key, on devices with keys, goes back one step, and in a game with a clock it asks first, as the back button does.
- The token page opens its port only for private networks, and a crash with the page open no longer leaves the port open. If the device sleeps, the page stops and says so.
- Requests to Lichess use TLS 1.2 or newer.
- An option, a game or a puzzle saved by an earlier version that no longer makes sense is left out instead of stopping the plugin from opening.
- A page or the board that cannot be drawn shows a short message, and the way back still works.
- Following a player whose profile came incomplete no longer closes KOReader.
- In Spanish, the rating range option fits on larger screens.

## [0.2.0]

- Board styles: plain, newspaper (hatched dark squares like printed diagrams), crosshatch, dotted and contrast.
- Piece sets: classic, Cburnett and Merida.
- Optional coordinates on the edges of the board.
- These are in the settings and in the offline menu, and each choice shows a sample before its name.

## [0.1.1]

- When Lichess refuses the token, the online part is blocked except for one row that goes to connecting an account, and tapping it removes the token.

## [0.1.0]

First version.

- A first page where you choose to play online, play offline or exit. Lichess is only contacted after you choose to play online.
- The time and the battery at the bottom of every screen.
- Play on Lichess: find an opponent in rapid and classical, by correspondence, challenge friends and play the Lichess computer, with or without a time limit, picking your color in a challenge, and with an optional rating range when searching.
- A list of your games, with the ones waiting for you on top, refreshed at the interval you choose.
- Draw offers and draws by repetition, takebacks, giving time, resigning, canceling, claiming when the opponent leaves and playing again, with the game resuming by itself after a dropped connection.
- Puzzles, saved to solve without internet, with results sent when the Wi-Fi comes back, plus puzzles by theme, your results and the daily puzzle.
- Your past games and favorites move by move, with what Lichess knows about each position.
- Players: search, who is online, profiles, a rating chart with statistics, and your record against someone.
- Chess against a small engine with no internet, saved after each move.
- Connect your account by pasting the token from your phone, in English, Portuguese or Spanish.
