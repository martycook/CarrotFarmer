# Carrot Farmer

<p align="center">
  <a href="https://martycook.github.io/CarrotFarmer/"><img src="assets/play-button.svg" alt="Play Carrot Farmer now" width="360"></a>
</p>

**Works in a web browser. Nothing to install.**

A farming game made with Godot. Plant carrots, water them, pull the weeds and chase off the rabbits. Play alone, or take turns with a robot and see who grows more.

![Rabbits heading for the carrots](screenshots/rabbits.png)

## Play it

Press **Play Now** or go to <https://martycook.github.io/CarrotFarmer/>. The first load downloads about 34 MB.

To run it from the source instead, install [Godot 4.8](https://godotengine.org/download), clone this repo, then in the Project Manager click **Import**, choose `project.godot` and press **F5**.

## Starting a game

1. Watch a demo first, if you like.
2. Choose your farmer.
3. Decide whether to compete with the robot.
4. Choose a game length, then press **Go!**

| Length | Rounds |
|---|---|
| Short | 3 |
| Medium | 5 |
| Long | 8 |

![Choosing a farmer](screenshots/choose-farmer.png)

## How to play

Each round has two parts:

1. **Get ready.** A clock runs while you hoe weeds, plant seeds, and water the carrots with water from the well.
2. **Rabbits.** Drive them all off before they eat your carrots.

A game ends after its last round, or early if you lose every carrot. Playing the robot, it also ends if you lose yours while the robot is already ahead.

## What you'll run into

- **Weeds.** A flowering weed has to be hoed before you can plant there, and weeds spread between rounds. A sprout can be planted over.
- **Thirsty carrots.** Dry carrots are eaten twice as fast and are worth less. Carrots dry out after every round.
- **Rabbits.** It takes two shouts to send one running, or you can stand against it. More of them arrive each round, and they get faster and hungrier.
- **Hurt carrots.** A nibbled carrot can be nursed back to health.
- **A bigger garden** from round 3, bigger again from round 5.
- **A bigger watering can** from round 5, which waters 8 carrots instead of 4.

## Scoring

| What | Effect |
|---|---|
| Carrot still standing at the end of a round | 1 point, or 2 if it is watered |
| Calling the rabbits early, once your seed is planted | 1 point for every 5 seconds left, rounded up, up to 5 |
| Chasing rabbits off before they finish a carrot | More seeds for the next round |
| Chasing off at least 80% early | 5 extra seconds to get ready |
| Chasing off less than half early | 5 seconds less |

## Playing the robot

You and the robot each have your own copy of the garden and take turns, a round each. After the robot plays a round, the game shows who did better at it. The most points wins.

![Round results](screenshots/results.png)

## Controls

| To do this | Mouse or touch | Keyboard |
|---|---|---|
| Move | Click or tap where to go | Arrow keys or WASD |
| Hoe, plant, water or nurse | Click or tap the spot | Hold **E** |
| Fill the can | Click or tap the well | Hold **E** beside the well |
| Shoo rabbits | Click or tap a rabbit | **Space** |
| Call the rabbits early | **Bring on the rabbits!** | **Enter** |
| Continue past a card | Its button | **Enter** |
| Fast-forward the robot's turn | **Fast >>** | Hold **F** |
| Start over | **Restart** | **R** |

Your best score is kept until you close the game.

## Files

| File | What it is |
|---|---|
| `main.tscn`, `project.godot` | The Godot project and its one scene |
| `scripts/` | The game code |
| `art/` | The artwork |
| `addons/godot_ai/` | The Godot AI editor plugin |
| `screenshots/`, `assets/` | The pictures and button in this README |
| `export_presets.cfg` | Settings for the web build |
| `LICENSE` | The MIT license |

## Publishing the web version

The web build lives on the `gh-pages` branch, which GitHub Pages serves. Pushing to `main` does not update it. After a change, export the **Web** preset (it writes to `build/web/`) and commit those files to `gh-pages`.

## Credits

Scenery art in `art/pack/` is from [Farm Isometric Assets](https://guilhermelaso.itch.io/farm-isometric-assets) by Guilherme Laso.

## License

Copyright © 2026 Martin Cook. Released under the [MIT License](LICENSE). The scenery art and the Godot AI plugin belong to their own authors and keep their own terms.
