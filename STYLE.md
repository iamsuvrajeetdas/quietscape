# The family style

Every wallpaper has its own scene, colors and mood. There are two styles:

| Style | Colors | Looks like | Model |
|---|---|---|---|
| Vanilla, 2 colors | One ground and one ink | Dots on a dark screen | Amazon Vanilla |
| Vanilla, 3 colors | The same, plus one color for the character | Dots, with someone in the scene | Snow Vanilla |
| Vivid | 24 to 96 colors | A painted scene in square pixels | Amazon Vivid |

Choose one before you design. Within a style, all wallpapers are built the same way, so they look like one set. A name is the place plus the style: Snow Vanilla, Snow Vivid.

In both styles only one thing moves, and it moves gently. The top bar scene is the one exception. In the two vanilla wallpapers the owl looks around and the river flows too. New ones move one thing only.

## The feeling

A quiet night, seen from far away. Very little moves, and it moves slowly. One small character is awake. The top bar tells one small joke.

## The view

You stand in a high place and look down, as from the tree in the Amazon. This is the first thing to decide.

- Choose a real spot to stand: a tree, a peak, the wall of a fort, the crest of a dune. Show its edge close to you.
- The horizon sits in the upper quarter of the picture, or above it when the ground is the subject.
- One long line leads down and away: a river, a row of terraces, a crest.
- Things get smaller with distance in true perspective. `Style/Land.swift` does this: give it a `Camera` and the height of the land.
- Evening or night suits the vivid style best. On average it should be less than half as bright as white.

### The angles in use

| Wallpaper | Where you stand | Looking down by | Turned | Horizon, from the bottom |
|---|---|---|---|---|
| Amazon Vanilla and Vivid | The top of a tall tree | Almost level, the river runs away from you | No | 53% |
| Snow Vanilla and Vivid | 290 m up, on the side of a peak | 15 degrees | 29 degrees to the right | 76% |
| Rooftops Vanilla | 62 m up, at an attic window | 12 degrees | 9 degrees to the right | 75% |
| Jodhpur Vivid | 112 m up, on the wall of the fort | 17 degrees | No | 80% |
| Desert Vivid | 245 m up, on the crest of a dune | 18 degrees | 17 degrees to the right | 84% |
| Rice Terraces Vivid | 210 m up, at the edge of the valley | 29 degrees | No | Above the picture |

Between 15 and 30 degrees is the range that worked. A slight turn makes the long line run across the picture instead of straight away from you.

## The vanilla style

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
| Top bar | The same line drawing as in the vanilla style. |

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
| Slate blue 20, 27, 40 | Blue gray 104, 118, 138 | Snow Vanilla |
| Canopy green 24, 48, 34 | Moss 94, 140, 97 | Amazon Vanilla |

## The layers

Every scene in both styles is stacked from back to front. Fill in this table before you draw anything. Leave out what the scene does not need, and say so.

| Layer | What it does | Example |
|---|---|---|
| View | Where you stand and how far you look down. Choose it first, it places all other layers | The side of a peak above the valley |
| Ground | One flat dark color, or a glowing sky in the vivid style | Canopy green |
| Sky | A few dots, almost empty | Stars, falling rain |
| Far | Small, pale and in the color of the sky | Snowy hills under the last light |
| Middle | The main thing, with the long line that leads away | The river, the terraces, the dunes |
| Moving part | One material that moves, and nothing else | Water, falling snow, blowing sand |
| Small find | One thing to discover, often with a warm light | A monastery, a camp with a fire |
| Near | The dark edge of the place you stand on | Leaves of your own tree, the wall of the fort |
| Character | Only if the scene needs one | An owl in the snow |
| Top bar | The joke | A cloud and an umbrella |

## What makes each one different

Fill in this card first. It is the whole design. For a vivid one, write down the shades of each material instead of the ink, and which material cycles instead of what the dots do.

| Question | Snow Vanilla | Amazon Vanilla | Rooftops Vanilla |
|---|---|---|---|
| Mood, in one line | A quiet evening above a snowy valley | A rainstorm, watched from the tallest tree | Soft rain on a sleeping town |
| Ground | Slate blue 20, 27, 40 | Deep canopy green 24, 48, 34 | Night blue 20, 25, 36 |
| Ink | Blue gray 104, 118, 138 | Moss 94, 140, 97 | Slate 92, 112, 136 |
| Where do you stand? | On the side of the peak above Bir, looking down into the valley | In the top of the tallest tree | At an attic window, looking down over the roofs |
| What do the dots do? | Fall in front of the valley, and disappear into the snow at your feet | Fall as slanted rain and slide along the river | Fall as straight rain and splash where they land |
| What does the bottom look like? | A snowy slope that rises to the right, with the valley below it | A forest of tall and short trees around a wide river | Your own roof tiles and chimney, with the houses behind them |
| What is the character doing? | An owl in a scarf looks left, looks right and blinks | No character: you are the one in the tree | No character: you are the one awake in the attic |
| What is the joke in the top bar? | Two stick figures have a snowball fight | A cloud stops raining only while the umbrella is open | A roof leaks into a bucket, until the leak moves over someone's head |

The cards of the vivid wallpapers:

| Question | Snow Vivid | Amazon Vivid | Rice Terraces Vivid | Jodhpur Vivid | Desert Vivid |
|---|---|---|---|---|---|
| Mood, in one line | Evening snow over Bir, seen from Billing | The rain has just stopped, and the forest steams | Evening light on a valley of flooded fields | Lamps come on in the blue city below the fort | Wind over the great dunes at eight in the evening |
| Where do you stand? | On the side of the peak above the valley | In the top of a tall tree | At the top edge of the valley, looking steeply down | On the wall of the fort, next to an old cannon | On the crest of a high dune |
| Time of day | Evening, with a thin warm strip behind the hills | Daylight, with a pale gap in the sky over the river | Evening after rain, almost without sky | Just after sunset | Eight in the evening, with stars, a young moon and the last glow |
| Shades | Sky 11, snow 9, 7 and 5 from near to far, flakes 8, needles 4, 3 and 3, walls 4, glow 4, water 3, red 3, gold 3, lamps 3, five flag colors | Sky 11, river 10, clouds 6, leaves 8, 7, 6, 5 and 4 from near to far, wood 5, front frame 6, roof 4, lamps 3 | Sky 11, water 10, grass 8, 6 and 5 from near to far, front frame 6, ripe rice 5, roofs 5, lamps 3 | Sky 11, blue walls 7, far walls 5, stone 7, water 7, front frame 6, white walls 5, far palace 5, lamps 3 | Sky 10, sand 10, blown sand 8, far dunes 5, tents and camels 4, lamps 3, stars 3 |
| Which material moves? | The snow. Flakes pass still pixels, a few at each step | The river | The water in the fields | The lake | The blown sand. Wisps pass still pixels, always to the right |
| What frames it? | Firs on both sides, a dark slope below | The big leaves of your own tree in both corners | Banana leaves in the corners, dark grass below | The dark wall of the fort | The dark crest at your feet |
| What is the small thing to find? | A monastery with a golden roof | One house on stilts with its lamp on | A village on a round hill, with its lamps on | A clock tower, and a palace on the far hill | Two tents, a fire and three camels |
| What is the character doing? | No character | No character | No character | No character | No character |
| What is the joke in the top bar? | A snowman sneezes off his nose, and the next time his hat | A toucan steals a sloth's berry, and brings one back the next time | A frog misses a firefly, and the firefly sits on its head | A gust lifts a kite flyer off the roof, and the next time a crow sits down on the string | A man pulls a stubborn camel and falls, and the next time it takes his turban |

## From an idea to a card

1. **Find the one thing that moves.** Rain, waves, leaves, traffic lights. If the idea has several, keep the one you would miss most.
2. **Take the ground from the place at night.** Pick its color, then darken it until its brightest channel is between 18 and 48.
3. **Take the ink from the material.** Water, sand, leaf, stone. Mute it until the contrast fits.
4. **Turn the place into one outline along the bottom.** Hills, rooftops, a shoreline. Fill it with small dots and draw its edge with big ones.
5. **Decide whether the scene needs a character.** If so, give it one job that belongs there.
6. **Write the joke as "someone does something, and it goes wrong".**

Steps 2 to 4 are for the vanilla style. In the vivid style, choose the time of day first, because it decides the sky, and the sky decides every other color.

A simple request, such as "rain", gets the full card. Fill the gaps yourself.

A complex request, such as "a busy harbor city with ships, seagulls and fireworks", gets the same card and no extra rules. One thing moves. The rest becomes the outline, the character's job or the joke. Say which part of the idea went where, so nothing disappears without a word.
