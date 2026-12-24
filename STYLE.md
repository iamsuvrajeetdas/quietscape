# The family style

Every wallpaper has its own scene, colors and mood. There are two styles:

| Style | Colors | Looks like | Model |
|---|---|---|---|
| Minimal, 2 colors | One ground and one ink | Dots on a dark screen | Amazon Canopy Rain |
| Minimal, 3 colors | The same, plus one color for the character | Dots, with someone in the scene | First Snow |
| Vivid | 24 to 96 colors | A painted scene in square pixels | Amazon After Rain |

Choose one before you design. Within a style, all wallpapers are built the same way, so they look like one set.

In both styles only one thing moves, and it moves gently. The top bar scene is the one exception. In the two minimal wallpapers the owl looks around and the river flows too. New ones move one thing only.

## The feeling

A quiet night, seen from far away. Very little moves, and it moves slowly. One small character is awake. The top bar tells one small joke.

## The minimal style

| Part | Rule |
|---|---|
| Dots | The whole scene is made of round dots, one per cell of an 8.5 point grid, always in the middle of the cell. |
| Sizes | Two sizes only: small (radius 0.82) and big (radius 1.4). Big marks an edge, a crest or something near. |
| Colors | One dark ground and one ink for all dots. Distance is the same ink, more faded. |
| Contrast | The ink is 2.6 to 4.2 times as bright as the ground. |
| Layout | The upper half is calm, with only a few dots. The weight sits at the bottom. At most 4% of the screen is lit. |
| Character, if there is one | An animal or a person made of 3 point blocks, in a few warm colors, standing on the scene 81% of the way across. It is the only thing in the scene with its own colors. |
| Motion | Things jump from cell to cell, up to ten steps a second. Near things move faster than far things. No fades, blurs or glows. |
| Top bar | A line drawing in chalk white, 1.5 points thick, with the raspberry accent and one more color in small places. It plays for 5 to 8 seconds out of every 30. |

The app measures the dots, their two sizes, the colors, the contrast and the layout of every wallpaper at four moments. `./install.sh` stops if one breaks these rules. The character, the motion and the top bar are checked by eye.

## The vivid style

A painted scene in square pixels, such as a coast, a forest or a village, at one time of day. Never copy a picture, a building or a layout from someone else's work.

| Part | Rule |
|---|---|
| Pixels | Square, 3 points wide on a MacBook. A display gets roughly 300 to 450 rows of them. No blur and no smooth edges. |
| Colors | Each material has its own list of 3 to 13 shades. Two neighbors are mixed in a fixed pattern of pixels, never blended. 24 to 96 colors in total. |
| Light | One light source, with a glowing sky. Shadows turn blue or violet, never gray. |
| Depth | Far things are pale and take the color of the sky. Near things are dark and rich. |
| Frame | Something dark and close at the edges, such as leaves, rock or a cave mouth. It shows where you are. |
| Landmark | One small thing to find, such as a hut with lit windows. |
| Motion | One material moves by color cycling: 1 to 25% of the picture, less than a third of that part at once, and one shade at a time. |
| Top bar | The same line drawing as in the minimal style. |

The app measures the pixels, the number of colors, the movement and the dark near edge. The rest is checked by eye.

### Color cycling

Old games moved water without redrawing it. Each pixel stores a number instead of a color, and the number points to a list of colors. Move the colors along the list, and the water seems to flow while every pixel stands still.

- **The order of the colors makes the movement.** Neighbors in the list must look alike. In a random order the picture flickers.
- **Each pixel starts at its own place in the cycle.** Waves come from where those places are, so they are part of the drawing. If all pixels start together, the whole surface blinks.
- **Mix only neighboring shades** in something that moves.
- It suits water, rain, snow, fire, smoke, fog and northern lights. It cannot move an object across the screen.

`Style/Vivid.swift` does this. It makes the ten steps once, only for the rectangle that moves. Measured on 24 Dec 2026 on a MacBook Air M4, with the same water in every test:

| Way to move the water | Energy of the app | Memory of the test program |
|---|---|---|
| Nothing moves | 0.2 mW | 20 MB |
| Ten ready steps, only the moving rows (used) | 0.25 mW | 24 MB |
| Ten ready steps of the whole picture | 0.2 to 0.3 mW | 36 MB |
| Recolor the pixels at every step | about 4 mW | 21 MB |
| Apple's pictures with a color list | about 13 mW | 24 MB |
| Color list on the graphics chip | 0.7 to 1.9 mW, on a busier Mac | 75 MB |

## Colors used so far

| Ground | Ink | Used in |
|---|---|---|
| Slate blue 20, 27, 40 | Blue gray 104, 118, 138 | First Snow |
| Canopy green 24, 48, 34 | Moss 94, 140, 97 | Amazon Canopy Rain |

## The layers

Every scene in both styles is stacked from back to front. Leave out what the scene does not need.

| Layer | What it does | Example |
|---|---|---|
| Ground | One flat dark color, or a glowing sky in the vivid style | Canopy green |
| Sky | A few dots, almost empty | Stars, falling rain |
| Far | Small and faded | Trees at the horizon |
| Middle | The main thing, large and moving | The river |
| Near | Big shapes at the edges that place the viewer | Leaves of your own tree |
| Character | Only if the scene needs one | An owl in the snow |
| Top bar | The joke | A cloud and an umbrella |

## What makes each one different

Fill in this card first. It is the whole design. For a vivid one, write down the shades of each material instead of the ink, and which material cycles instead of what the dots do.

| Question | First Snow | Amazon Canopy Rain |
|---|---|---|
| Mood, in one line | The first snow of the year, and an owl to count it | A rainstorm, watched from the tallest tree |
| Ground | Slate blue 20, 27, 40 | Deep canopy green 24, 48, 34 |
| Ink | Blue gray 104, 118, 138 | Moss 94, 140, 97 |
| What do the dots do? | Fall and pile up | Fall as slanted rain and slide along the river |
| What does the bottom look like? | A low bank with tall firs, a valley with a far tree line, and a round hill | A forest of tall and short trees around a wide river |
| What is the character doing? | An owl in a scarf looks left, looks right and blinks | No character: you are the one in the tree |
| What is the joke in the top bar? | Two stick figures have a snowball fight | A cloud stops raining only while the umbrella is open |

The cards of the vivid wallpapers:

| Question | Rice Terraces | Amazon After Rain | Blue Hour | Rajasthan Noon |
|---|---|---|---|---|
| Mood, in one line | The last light on flooded fields | The rain has just stopped, and the forest steams | Snow falls on a cabin, and there is mail | Hot sand drifts past a fort and three camels |
| Time of day | Just after sunset, with the glow behind the mountains | Daylight, with a pale gap in the sky over the river | Just after sundown, with stars above pale mountains | Noon, with a white sun in a hard blue sky |
| Shades | Sky and water 13, near grass 9, far fields 7, clouds 6, front frame 6, mountains 5 and 5, roofs 5, lamps 3 | Sky 11, river 10, clouds 6, leaves 8, 7, 6, 5 and 4 from near to far, wood 5, front frame 6, roof 4, lamps 3 | Sky 11, snow 8, flakes 8, front frame 5, mountains 5, needles 4, 3 and 3, snow on them 4, 3 and 3, wood 4, lamps 3, glow 3, red 2 | Sky 11, sand 10, stone 7, front frame 7, far dunes 6, camels 5, peacock 4, four cloths of 2 |
| Which material cycles? | The water, which mirrors the sky | The river | Nothing cycles through shades. Flakes pass still pixels, a few at each step | The sand on the nearest dune |
| What frames it? | Palm leaves above and on the right, dark grass below | The big leaves of your own tree in both corners | Spruce boughs in both upper corners, shaded snow below | The dark scalloped arch of a palace window |
| What is the small thing to find? | Four huts with lit windows | One house on stilts with its lamp on | A red mailbox with its flag up, and a letter | A peacock on the window sill |
| What is the character doing? | No character | No character | No character | No character |
| What is the joke in the top bar? | A frog misses a firefly, and the firefly sits on its head | A toucan steals a sloth's berry, and brings one back the next time | A snowman sneezes off his nose, and the next time his hat | A man pulls a stubborn camel and falls, and the next time it takes his turban |

## From an idea to a card

1. **Find the one thing that moves.** Rain, waves, leaves, traffic lights. If the idea has several, keep the one you would miss most.
2. **Take the ground from the place at night.** Pick its color, then darken it until its brightest channel is between 18 and 48.
3. **Take the ink from the material.** Water, sand, leaf, stone. Mute it until the contrast fits.
4. **Turn the place into one outline along the bottom.** Hills, rooftops, a shoreline. Fill it with small dots and draw its edge with big ones.
5. **Decide whether the scene needs a character.** If so, give it one job that belongs there.
6. **Write the joke as "someone does something, and it goes wrong".**

Steps 2 to 4 are for the minimal style. In the vivid style, choose the time of day first, because it decides the sky, and the sky decides every other color.

A simple request, such as "rain", gets the full card. Fill the gaps yourself.

A complex request, such as "a busy harbor city with ships, seagulls and fireworks", gets the same card and no extra rules. One thing moves. The rest becomes the outline, the character's job or the joke. Say which part of the idea went where, so nothing disappears without a word.
